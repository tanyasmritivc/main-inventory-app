BEGIN;
-- The server derives the plan from the retained sheet. Only the service role
-- can supply it. Stock changes, creation receipts and quota commit together.
CREATE OR REPLACE FUNCTION public.findez_apply_space_sheet(
 p_actor uuid, p_session uuid, p_digest text, p_rows jsonb, p_witness jsonb,
 p_item_limit integer, p_quota jsonb
) RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE s public.connector_import_sessions; space public.spaces; line jsonb; delta jsonb;
 current_item public.items; updated public.items; choices jsonb := '{}'; result jsonb;
 added integer:=0; changed integer:=0; skipped integer:=0; same integer:=0;
 used integer; quota integer:=(p_quota->>'limit')::integer; actual jsonb;
 month_key text:=to_char(now() AT TIME ZONE 'UTC','YYYY-MM');
BEGIN
 SELECT * INTO s FROM public.connector_import_sessions WHERE id=p_session AND actor_id=p_actor FOR UPDATE;
 IF NOT FOUND OR NOT coalesce(public.findez_connector_authorized(p_session,p_actor),false) THEN RAISE insufficient_privilege; END IF;
 PERFORM public.findez_lock_inventory_authority(s.inventory_id,p_actor);
 PERFORM 1 FROM public.app_inventories WHERE inventory_id=s.inventory_id FOR UPDATE;
 IF NOT coalesce(public.findez_connector_authorized(p_session,p_actor),false) THEN RAISE insufficient_privilege; END IF;
 IF s.mapping->>'intent' IS NULL OR s.kind<>'inventory' THEN RAISE check_violation; END IF;
 IF s.mapping ? 'sheet_receipt' THEN
  IF s.mapping->'sheet_receipt'->>'digest'=p_digest THEN RETURN s.mapping->'sheet_receipt'; END IF;
  RAISE EXCEPTION 'PREVIEW_CHANGED';
 END IF;
 IF s.status<>'review' OR s.expires_at<now() OR jsonb_array_length(p_rows)<>jsonb_array_length(s.review) THEN RAISE EXCEPTION 'PREVIEW_CHANGED'; END IF;
 SELECT * INTO space FROM public.spaces WHERE id=(s.mapping->>'space_id')::uuid AND inventory_id=s.inventory_id AND name=s.location FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'PREVIEW_CHANGED'; END IF;
 PERFORM set_config('request.headers',(coalesce(nullif(current_setting('request.headers',true),'')::jsonb,'{}')||jsonb_build_object('x-findez-actor',p_actor))::text,true);
 -- Hold all matching identities still until the reviewed decisions commit.
 SELECT coalesce(jsonb_object_agg(i.item_id::text,jsonb_build_array(i.part_number,i.barcode,i.name)),'{}')
 INTO actual FROM (SELECT item_id,part_number,barcode,name FROM public.items
  WHERE inventory_id=s.inventory_id AND (space_id=space.id OR (space_id IS NULL AND lower(btrim(location))=lower(btrim(space.name))))
  ORDER BY item_id FOR UPDATE) i;
 IF actual IS DISTINCT FROM p_witness THEN RAISE EXCEPTION 'PREVIEW_CHANGED'; END IF;
 FOR line IN SELECT value FROM jsonb_array_elements(p_rows) LOOP
  choices:=choices||jsonb_build_object(line->>'index',CASE WHEN line->>'status'='new' THEN 'create_duplicate' ELSE 'skip' END);
  CASE line->>'status'
   WHEN 'new' THEN added:=added+1;
   WHEN 'same' THEN same:=same+1;
   WHEN 'skip' THEN skipped:=skipped+1;
   WHEN 'update' THEN
    SELECT * INTO current_item FROM public.items WHERE item_id=(line->>'item_id')::uuid AND inventory_id=s.inventory_id
     AND (space_id=space.id OR (space_id IS NULL AND lower(btrim(location))=lower(btrim(space.name))));
    IF NOT FOUND OR EXISTS (SELECT FROM jsonb_each(line->'before') f WHERE to_jsonb(current_item)->f.key IS DISTINCT FROM f.value) THEN RAISE EXCEPTION 'PREVIEW_CHANGED'; END IF;
    delta:=line->'patch';
    IF (delta - ARRAY['name','brand','category','subcategory','part_number','barcode','purchase_source','quantity','notes','import_data','catalog_id']) <> '{}'::jsonb THEN RAISE check_violation; END IF;
    updated:=jsonb_populate_record(current_item,delta);
    UPDATE public.items SET name=updated.name,brand=updated.brand,category=updated.category,subcategory=updated.subcategory,
      part_number=updated.part_number,barcode=updated.barcode,purchase_source=updated.purchase_source,
      quantity=updated.quantity,notes=updated.notes,import_data=updated.import_data,catalog_id=updated.catalog_id
      WHERE item_id=current_item.item_id AND inventory_id=s.inventory_id;
    changed:=changed+1;
   ELSE RAISE check_violation;
  END CASE;
 END LOOP;
 IF added=0 AND changed>0 AND quota IS NOT NULL THEN
  IF p_quota->>'team_id' IS NOT NULL THEN
   SELECT imports_used INTO used FROM public.increment_team_import_usage((p_quota->>'team_id')::uuid,month_key);
  ELSE used:=public.increment_usage_count(p_actor,'spreadsheet_import',month_key); END IF;
  IF used>quota THEN RAISE EXCEPTION 'CONNECTOR_IMPORT_LIMIT'; END IF;
 END IF;
 LOOP
  result:=public.findez_commit_connector_import(p_actor,p_session,s.revision,choices,p_item_limit,false,p_quota);
  EXIT WHEN result->>'status'='complete';
 END LOOP;
 IF EXISTS(SELECT FROM jsonb_each(result->'receipts') r WHERE r.value->>'status'='failed') THEN RAISE EXCEPTION 'CREATE_FAILED'; END IF;
 result:=jsonb_build_object('digest',p_digest,'updated',changed,'added',added,'skipped',skipped,'unchanged',same);
 UPDATE public.connector_import_sessions SET mapping=mapping||jsonb_build_object('sheet_receipt',result) WHERE id=p_session;
 RETURN result;
END $$;
REVOKE ALL ON FUNCTION public.findez_apply_space_sheet(uuid,uuid,text,jsonb,jsonb,integer,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_apply_space_sheet(uuid,uuid,text,jsonb,jsonb,integer,jsonb) TO service_role;
NOTIFY pgrst,'reload schema';
COMMIT;
