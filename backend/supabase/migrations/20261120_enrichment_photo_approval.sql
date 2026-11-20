-- Preserve the existing service-only function grants.
CREATE OR REPLACE FUNCTION public.findez_enrichment_decide(p_actor uuid,p_inventory uuid,p_ids uuid[],p_decision text) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE job public.app_item_enrichment; target public.items; receipts jsonb:='[]'; new_status text; headers jsonb;
BEGIN
 IF p_decision NOT IN ('approve','reject','retry') OR cardinality(p_ids) NOT BETWEEN 1 AND 50 THEN RAISE check_violation; END IF;
 PERFORM public.findez_lock_inventory_authority(p_inventory,p_actor);
 IF NOT coalesce(public.findez_inventory_role(p_inventory,p_actor) IN ('owner','admin','editor'),false) THEN RAISE insufficient_privilege; END IF;
 -- Preflight the entire selection before any write. Foreign/missing IDs abort.
 IF (SELECT count(DISTINCT id) FROM public.app_item_enrichment WHERE inventory_id=p_inventory AND id=ANY(p_ids))
 <> (SELECT count(DISTINCT id) FROM unnest(p_ids) AS ids(id)) THEN RAISE insufficient_privilege; END IF;
 headers:=coalesce(nullif(current_setting('request.headers',true),'')::jsonb,'{}');
 PERFORM set_config('request.headers',(headers||jsonb_build_object('x-findez-actor',p_actor))::text,true);
 FOR job IN SELECT * FROM public.app_item_enrichment WHERE inventory_id=p_inventory AND id=ANY(p_ids) ORDER BY item_id,id LOOP
  SELECT * INTO target FROM public.items WHERE item_id=job.item_id FOR UPDATE;
  SELECT * INTO job FROM public.app_item_enrichment WHERE id=job.id FOR UPDATE;
  new_status:=job.status;
  IF target.inventory_id IS DISTINCT FROM p_inventory OR public.findez_enrichment_identity(to_jsonb(target)) IS DISTINCT FROM job.identity THEN new_status:='stale';
  ELSIF p_decision='retry' AND job.status IN ('failed','no_match') THEN
   new_status:='queued';
  ELSIF job.status='ready' THEN
   IF p_decision='reject' THEN new_status:='rejected';
   ELSIF p_decision='approve' THEN
    IF job.kind='classification' THEN
     IF target.inventory_role<>'unclassified' THEN new_status:='skipped';
     ELSE UPDATE public.items SET inventory_role=job.result->>'role' WHERE item_id=target.item_id; new_status:='approved'; END IF;
    ELSIF nullif(btrim(target.image_url),'') IS NOT NULL THEN new_status:='skipped';
    ELSE
     IF job.result->>'image_url' IS NULL OR job.result->>'storage_path' IS NULL OR job.result->>'real_product_photo' IS DISTINCT FROM 'true' THEN RAISE check_violation; END IF;
     -- Grant the approving editor the exact worker photo within this transaction.
     -- The normal item trigger consumes this preview as soon as the item is updated.
     IF public.findez_item_image_path(job.result->>'image_url') IS DISTINCT FROM (job.result->>'storage_path')
        OR target.user_id IS NULL
        OR (job.result->>'storage_path') !~ ('^'||target.user_id::text||'/[0-9a-f]{32}-product-review[.]jpg$')
     THEN RAISE check_violation; END IF;
     PERFORM public.findez_register_image_preview(p_actor,p_inventory,job.result->>'storage_path');
     UPDATE public.items SET image_url=job.result->>'image_url' WHERE item_id=target.item_id;
     new_status:='approved';
    END IF;
   END IF;
  END IF;
  UPDATE public.app_item_enrichment SET status=new_status,
   due_at=CASE WHEN new_status='queued' THEN now() ELSE due_at END,
   attempts=CASE WHEN new_status='queued' THEN 0 ELSE attempts END,
   decided_at=CASE WHEN new_status IN ('approved','rejected','skipped','stale') THEN now() ELSE decided_at END,
   decided_by=CASE WHEN new_status IN ('approved','rejected') THEN p_actor ELSE decided_by END WHERE id=job.id;
  receipts:=receipts||jsonb_build_array(jsonb_build_object('id',job.id,'item_id',job.item_id,'status',new_status));
 END LOOP;
 RETURN jsonb_build_object('results',receipts);
END $$;
