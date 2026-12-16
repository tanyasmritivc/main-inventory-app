BEGIN;
-- The worker submits candidates after verifying the downloaded picture.
CREATE FUNCTION public.findez_finish_product_photo(p_id uuid, p_token uuid, p_result jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE
    job public.app_item_enrichment;
    item public.items;
    receipt jsonb;
    photo_path text := p_result->>'storage_path';
    basis text := p_result->>'match_basis';
    enabled boolean;
BEGIN
    SELECT * INTO job FROM public.app_item_enrichment WHERE id=p_id AND kind='image';
    IF NOT FOUND THEN RETURN jsonb_build_object('saved',false); END IF;
    -- Use the same lock order as item edits and review decisions.
    SELECT * INTO item FROM public.items WHERE item_id=job.item_id FOR UPDATE;
    SELECT * INTO job FROM public.app_item_enrichment WHERE id=p_id FOR UPDATE;
    IF job.status IN ('ready','approved') AND job.result->>'storage_path'=photo_path THEN
        RETURN jsonb_build_object('saved',true,'status',job.status);
    END IF;
    IF job.status IS DISTINCT FROM 'processing' OR job.lease_token IS DISTINCT FROM p_token OR p_token IS NULL THEN
        RETURN jsonb_build_object('saved',false);
    END IF;
    SELECT images_enabled INTO enabled FROM public.app_inventory_intelligence_settings
        WHERE inventory_id=job.inventory_id FOR SHARE;
    IF enabled IS FALSE OR EXISTS (
        SELECT 1 FROM public.item_events WHERE item_id=job.item_id AND event_type='photo'
        AND nullif(btrim(image_url),'') IS NOT NULL
    ) THEN
        RETURN public.findez_enrichment_finish(p_id,p_token,'skipped','{}');
    END IF;
    -- Reuse the existing identity, inventory, existing-photo and duplicate checks.
    receipt := public.findez_enrichment_finish(p_id,p_token,'ready',p_result);
    IF receipt->>'status' IS DISTINCT FROM 'ready' THEN RETURN receipt; END IF;
    IF NOT coalesce(
        (basis IN ('barcode','barcode_on_product_page','isbn_edition')
         AND (p_result#>>'{identity,barcode}') ~ '^([0-9]{8}|[0-9]{12,14})$')
        OR (basis IN ('brand_and_part_number','brand_and_model','vendor_and_part_number','model_on_product_page','manufacturer_product_page')
         AND nullif(btrim(p_result#>>'{identity,brand}'),'') IS NOT NULL
         AND nullif(btrim(p_result#>>'{identity,part_number}'),'') IS NOT NULL), false
    ) THEN RETURN receipt; END IF;
    IF p_result->>'real_product_photo' IS DISTINCT FROM 'true'
       OR item.user_id IS NULL OR photo_path IS NULL
       OR photo_path !~ ('^'||item.user_id::text||'/[0-9a-f]{32}-product-review[.]jpg$')
       OR public.findez_item_image_path(p_result->>'image_url') IS DISTINCT FROM photo_path THEN
        RAISE check_violation USING MESSAGE='Invalid stored product photo';
    END IF;
    UPDATE public.items SET image_url=p_result->>'image_url' WHERE item_id=item.item_id;
    UPDATE public.app_item_enrichment SET status='approved', decided_at=now(), decided_by=NULL,
        result=result||jsonb_build_object('applied_by','overnight_product_lookup')
        WHERE id=p_id;
    RETURN jsonb_build_object('saved',true,'status','approved');
END $$;
REVOKE ALL ON FUNCTION public.findez_finish_product_photo(uuid,uuid,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_finish_product_photo(uuid,uuid,jsonb) TO service_role;
NOTIFY pgrst, 'reload schema';
COMMIT;
