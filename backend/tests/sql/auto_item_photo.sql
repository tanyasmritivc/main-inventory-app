-- Run on a restored development database. All fixture writes roll back.
BEGIN;
DO $$
DECLARE
    ref public.items;
    target uuid;
    job_id uuid;
    token uuid;
    path text;
    url text;
    picture jsonb;
    result jsonb;
    scenario text;
    expected text;
    actual text;
BEGIN
    ASSERT NOT has_function_privilege('authenticated','public.findez_finish_product_photo(uuid,uuid,jsonb)','execute');
    ASSERT NOT has_function_privilege('anon','public.findez_finish_product_photo(uuid,uuid,jsonb)','execute');
    ASSERT has_function_privilege('service_role','public.findez_finish_product_photo(uuid,uuid,jsonb)','execute');
    SELECT * INTO STRICT ref FROM public.items WHERE inventory_id IS NOT NULL AND user_id IS NOT NULL LIMIT 1;
    INSERT INTO public.app_inventory_intelligence_settings(inventory_id,images_enabled) VALUES(ref.inventory_id,true)
        ON CONFLICT(inventory_id) DO UPDATE SET images_enabled=true;
    FOREACH scenario IN ARRAY ARRAY['barcode','spreadsheet','generic','changed','new_photo','gallery','disabled','no_match','replay','stale_lease','duplicate','bad_path'] LOOP
        token:=gen_random_uuid();
        INSERT INTO public.items(name,category,quantity,location,user_id,inventory_id,barcode,import_data)
            VALUES('Photo fixture '||scenario,'Test',1,ref.location,ref.user_id,ref.inventory_id,
                CASE WHEN scenario<>'spreadsheet' THEN '123456789012' END,
                CASE WHEN scenario='spreadsheet' THEN '{"fields":[{"name":"Manufacturer","value":"Fixture"},{"name":"MPN","value":"WX-1"}]}'::jsonb END)
            RETURNING item_id INTO target;
        UPDATE public.app_item_enrichment SET status='processing',lease_token=token WHERE item_id=target AND kind='image'
            RETURNING id INTO STRICT job_id;
        path:=ref.user_id::text||'/'||replace(token::text,'-','')||'-product-review.jpg';
        url:='/storage/v1/object/public/item-images/'||path;
        picture:=jsonb_build_object('real_product_photo',true,'identity',jsonb_build_object('barcode','123456789012'),
            'match_basis','barcode','storage_path',path,'image_url',url,'image_sha256',md5(scenario));
        expected:='approved';
        CASE scenario
            WHEN 'spreadsheet' THEN picture:=picture||'{"match_basis":"brand_and_model","identity":{"brand":"Fixture","part_number":"WX-1"}}';
            WHEN 'generic' THEN picture:=picture||'{"match_basis":"possible_product_title"}'; expected:='ready';
            WHEN 'changed' THEN UPDATE public.items SET name='replacement identity' WHERE item_id=target; expected:=NULL;
            WHEN 'new_photo' THEN UPDATE public.items SET image_url='https://example.test/my-own.jpg' WHERE item_id=target; expected:='skipped';
            WHEN 'gallery' THEN INSERT INTO public.item_events(item_id,user_id,event_type,image_url) VALUES(target,ref.user_id,'photo','https://example.test/scan.jpg'); expected:='skipped';
            WHEN 'disabled' THEN UPDATE public.app_inventory_intelligence_settings SET images_enabled=false WHERE inventory_id=ref.inventory_id; expected:='skipped';
            WHEN 'no_match' THEN expected:='no_match';
            WHEN 'stale_lease' THEN token:=gen_random_uuid(); expected:=NULL;
            WHEN 'duplicate' THEN picture:=picture||jsonb_build_object('identity',jsonb_build_object('barcode','223456789012'),'image_sha256',md5('barcode')); expected:='no_match';
            WHEN 'bad_path' THEN picture:=picture||jsonb_build_object('storage_path',gen_random_uuid()::text||'/foreign.jpg');
            ELSE NULL;
        END CASE;
        IF scenario='no_match' THEN
            result:=public.findez_enrichment_finish(job_id,token,'no_match','{}');
        ELSIF scenario='bad_path' THEN
            BEGIN
                PERFORM public.findez_finish_product_photo(job_id,token,picture);
                RAISE EXCEPTION 'foreign object accepted';
            EXCEPTION WHEN check_violation THEN NULL;
            END;
            ASSERT (SELECT image_url IS NULL FROM public.items WHERE item_id=target);
            CONTINUE;
        ELSE
            result:=public.findez_finish_product_photo(job_id,token,picture);
        END IF;
        ASSERT (result->>'status') IS NOT DISTINCT FROM expected, scenario||' got '||result;
        IF scenario='replay' THEN ASSERT result=public.findez_finish_product_photo(job_id,token,picture); END IF;
        SELECT image_url INTO actual FROM public.items WHERE item_id=target;
        IF expected='approved' THEN
            ASSERT actual=url;
            ASSERT (SELECT decided_by IS NULL AND result_record.result->>'applied_by'='overnight_product_lookup' FROM public.app_item_enrichment result_record WHERE id=job_id);
        ELSIF scenario='new_photo' THEN ASSERT actual='https://example.test/my-own.jpg';
        ELSE ASSERT actual IS NULL;
        END IF;
        IF scenario='disabled' THEN UPDATE public.app_inventory_intelligence_settings SET images_enabled=true WHERE inventory_id=ref.inventory_id; END IF;
    END LOOP;
END $$;
ROLLBACK;
