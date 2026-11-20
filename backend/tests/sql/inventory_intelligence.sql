-- Run AFTER api_key_rls.sql in an empty disposable database only.
\set ON_ERROR_STOP on
\ir ../../supabase/migrations/086_inventory_intelligence.sql
\ir ../../supabase/migrations/20261120_enrichment_photo_approval.sql
CREATE OR REPLACE FUNCTION pg_temp.check(ok boolean,label text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF ok IS DISTINCT FROM true THEN RAISE EXCEPTION 'FAIL: %',label; END IF; RAISE NOTICE 'PASS: %',label; END $$;
BEGIN;
DO $$
DECLARE actor uuid:=gen_random_uuid(); stranger uuid:=gen_random_uuid(); inv uuid:=gen_random_uuid(); other_inv uuid:=gen_random_uuid();
 item uuid:=gen_random_uuid(); existing uuid:=gen_random_uuid(); classification uuid; photo uuid; other_job uuid; receipt jsonb;
BEGIN
 INSERT INTO auth.users(id,email) VALUES(actor,'enrichment-qa@example.invalid'),(stranger,'enrichment-other@example.invalid');
 INSERT INTO public.app_inventories(inventory_id,owner_user_id,name) VALUES(inv,actor,'Enrichment QA'),(other_inv,stranger,'Other QA');
 INSERT INTO public.items(item_id,user_id,inventory_id,name,category,quantity,location,import_data)
 VALUES(item,actor,inv,'iPhone','Electronics',1,'Shelf','{"filename":"test.csv","sheet":"Items","fields":[]}');
 INSERT INTO public.items(item_id,user_id,inventory_id,name,category,quantity,location,image_url,import_data)
 VALUES(existing,actor,inv,'Existing photo','Other',1,'Shelf','https://existing.invalid/photo.jpg','{"filename":"test.csv","sheet":"Items","fields":[]}');
 PERFORM pg_temp.check((SELECT count(*)=2 FROM app_item_enrichment WHERE item_id=item),'import queues role and photo');
 PERFORM pg_temp.check(NOT EXISTS(SELECT 1 FROM app_item_enrichment WHERE item_id=existing AND kind='image'),'existing photo is never queued');
 PERFORM pg_temp.check((SELECT due_at>now() AND due_at<now()+interval '26 hours' FROM app_item_enrichment WHERE item_id=item AND kind='image'),'photo is scheduled for next overnight run');
 SELECT id INTO classification FROM app_item_enrichment WHERE item_id=item AND kind='classification';
 SELECT id INTO photo FROM app_item_enrichment WHERE item_id=item AND kind='image';
 UPDATE app_item_enrichment SET status='ready',result='{"role":"personal_asset","confidence":"low","reason":"Phone"}' WHERE id=classification;
 BEGIN
  PERFORM findez_enrichment_decide(stranger,inv,ARRAY[classification],'approve');
  RAISE EXCEPTION 'foreign actor accepted';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN
  PERFORM findez_enrichment_decide(actor,inv,ARRAY[classification,gen_random_uuid()],'approve');
  RAISE EXCEPTION 'partial batch accepted';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 PERFORM pg_temp.check((SELECT inventory_role='unclassified' FROM items WHERE item_id=item),'invalid batch performs no partial write');
 receipt:=findez_enrichment_decide(actor,inv,ARRAY[classification],'approve');
 PERFORM pg_temp.check((SELECT inventory_role='personal_asset' AND NOT reorder_enabled AND reorder_threshold IS NULL FROM items WHERE item_id=item),'classification preserves disabled stock alerts');
 receipt:=findez_enrichment_decide(actor,inv,ARRAY[classification],'approve');
 PERFORM pg_temp.check(receipt->'results'->0->>'status'='approved','approval replay is idempotent');
 -- Match the claims present on the worker API's service-role database call.
 PERFORM set_config('request.jwt.claims','{"role":"service_role"}',true);
 UPDATE app_item_enrichment SET status='ready',result=jsonb_build_object(
   'image_url','/storage/v1/object/public/item-images/'||actor||'/'||repeat('a',32)||'-product-review.jpg',
   'storage_path',actor||'/'||repeat('a',32)||'-product-review.jpg','real_product_photo',true) WHERE id=photo;
 receipt:=findez_enrichment_decide(actor,inv,ARRAY[photo],'approve');
 PERFORM pg_temp.check(receipt->'results'->0->>'status'='approved' AND
   (SELECT findez_item_image_path(image_url)=actor||'/'||repeat('a',32)||'-product-review.jpg' FROM items WHERE item_id=item),'approved worker image attaches under normal private-image guards');
 PERFORM pg_temp.check(NOT EXISTS(SELECT 1 FROM app_image_previews WHERE actor_id=actor),'temporary approval grant consumed');
 PERFORM set_config('request.jwt.claims','{}',true);
 UPDATE app_item_enrichment SET status='ready',result=jsonb_build_object('image_url','https://new.invalid/photo.jpg','storage_path',actor||'/suggestion.jpg','real_product_photo',true) WHERE id=photo;
 UPDATE items SET image_url='https://user.invalid/photo.jpg' WHERE item_id=item;
 receipt:=findez_enrichment_decide(actor,inv,ARRAY[photo],'approve');
 PERFORM pg_temp.check(receipt->'results'->0->>'status'='skipped','later uploaded photo defeats stale approval');
 PERFORM pg_temp.check((SELECT image_url='https://user.invalid/photo.jpg' FROM items WHERE item_id=item),'user photo preserved');
 PERFORM pg_temp.check(EXISTS(SELECT 1 FROM app_enrichment_image_cleanup WHERE path=actor||'/suggestion.jpg'),'skipped preview has durable cleanup receipt');
 UPDATE items SET name='New identity' WHERE item_id=existing;
 PERFORM pg_temp.check(NOT EXISTS(SELECT 1 FROM app_item_enrichment WHERE item_id=existing AND identity->>'name'='Existing photo' AND status='ready'),'identity edits cannot keep an old ready suggestion');
 receipt:=findez_intelligence_config(actor,inv,'role',jsonb_build_object('item_id',item,'role','retail_stock'));
 PERFORM pg_temp.check((SELECT inventory_role='retail_stock' AND NOT reorder_enabled FROM items WHERE item_id=item),'manual role never enables alerts');
 receipt:=findez_intelligence_config(actor,inv,'settings','{"timezone":"America/Los_Angeles","images_enabled":false}');
 PERFORM pg_temp.check(NOT (receipt->>'images_enabled')::boolean,'overnight photo scheduling can be disabled');
 receipt:=findez_delete_inventory_contents(actor,inv,'Enrichment QA');
 PERFORM pg_temp.check(NOT EXISTS(SELECT 1 FROM app_item_enrichment WHERE inventory_id=inv),'inventory deletion includes enrichment data');
 PERFORM pg_temp.check(EXISTS(SELECT 1 FROM app_inventories WHERE inventory_id=other_inv),'neighbor inventory survives deletion');
END $$;
ROLLBACK;
