-- Reviewed suggestions only. Apply after existing inventory authority migrations.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '60s';
ALTER TABLE public.items ADD COLUMN IF NOT EXISTS inventory_role text NOT NULL DEFAULT 'unclassified';
ALTER TABLE public.items ADD CONSTRAINT item_inventory_role_valid CHECK (inventory_role IN
 ('personal_asset','consumable','replenishable_supply','equipment','retail_stock','raw_material','unclassified'));
CREATE TABLE public.app_inventory_intelligence_settings (
 inventory_id uuid PRIMARY KEY REFERENCES public.app_inventories(inventory_id) ON DELETE CASCADE,
 timezone text NOT NULL DEFAULT 'UTC', images_enabled boolean NOT NULL DEFAULT true
);
CREATE TABLE public.app_item_enrichment (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 item_id uuid NOT NULL REFERENCES public.items(item_id) ON DELETE CASCADE,
 inventory_id uuid NOT NULL REFERENCES public.app_inventories(inventory_id) ON DELETE CASCADE,
 kind text NOT NULL CHECK(kind IN ('classification','image')),
 identity jsonb NOT NULL,
 identity_key text NOT NULL,
 status text NOT NULL DEFAULT 'queued' CHECK(status IN ('queued','processing','ready','no_match','failed','approved','rejected','stale','skipped')),
 due_at timestamptz NOT NULL, lease_until timestamptz, lease_token uuid,
 attempts integer NOT NULL DEFAULT 0, result jsonb NOT NULL DEFAULT '{}',
 created_at timestamptz NOT NULL DEFAULT now(), decided_at timestamptz,
 decided_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
 UNIQUE(item_id,inventory_id,kind,identity_key)
);
CREATE INDEX item_enrichment_ready ON public.app_item_enrichment(inventory_id,status,created_at,id);
CREATE INDEX item_enrichment_due ON public.app_item_enrichment(due_at) WHERE status IN ('queued','processing');
ALTER TABLE public.app_inventory_intelligence_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_item_enrichment ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.app_inventory_intelligence_settings,public.app_item_enrichment FROM PUBLIC,anon,authenticated;
GRANT ALL ON public.app_inventory_intelligence_settings,public.app_item_enrichment TO service_role;

CREATE FUNCTION public.findez_enrichment_identity(p_item jsonb) RETURNS jsonb
LANGUAGE sql IMMUTABLE SET search_path=public AS $$
 SELECT jsonb_build_object('name',p_item->'name','category',p_item->'category',
  'subcategory',p_item->'subcategory','brand',p_item->'brand','barcode',p_item->'barcode',
  'part_number',p_item->'part_number','notes',p_item->'notes','import_data',p_item->'import_data');
$$;
CREATE FUNCTION public.findez_enrichment_enqueue() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE identity jsonb; key text; zone text; enabled boolean; due timestamptz;
BEGIN
 IF NEW.inventory_id IS NULL THEN RETURN NEW; END IF;
 identity:=public.findez_enrichment_identity(to_jsonb(NEW)); key:=md5(identity::text);
 UPDATE public.app_item_enrichment SET status='stale',lease_token=NULL,lease_until=NULL
 WHERE item_id=NEW.item_id AND (identity_key<>key OR inventory_id<>NEW.inventory_id)
 AND status IN ('queued','processing','ready','failed','no_match');
 IF NEW.inventory_role='unclassified' THEN
  INSERT INTO public.app_item_enrichment(item_id,inventory_id,kind,identity,identity_key,due_at)
  VALUES(NEW.item_id,NEW.inventory_id,'classification',identity,key,now()) ON CONFLICT(item_id,inventory_id,kind,identity_key) DO UPDATE SET status='queued',due_at=now(),attempts=0,result='{}' WHERE app_item_enrichment.status='stale';
 END IF;
 SELECT timezone,images_enabled INTO zone,enabled FROM public.app_inventory_intelligence_settings WHERE inventory_id=NEW.inventory_id;
 IF NEW.import_data IS NOT NULL AND nullif(btrim(NEW.image_url),'') IS NULL AND coalesce(enabled,true) THEN
  zone:=coalesce(zone,'UTC');
  due:=((now() AT TIME ZONE zone)::date+time '02:00') AT TIME ZONE zone;
  IF due<=now() THEN due:=(((now() AT TIME ZONE zone)::date+1)+time '02:00') AT TIME ZONE zone; END IF;
  INSERT INTO public.app_item_enrichment(item_id,inventory_id,kind,identity,identity_key,due_at)
  VALUES(NEW.item_id,NEW.inventory_id,'image',identity,key,due) ON CONFLICT(item_id,inventory_id,kind,identity_key) DO UPDATE SET status='queued',due_at=EXCLUDED.due_at,attempts=0,result='{}' WHERE app_item_enrichment.status='stale';
 END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER item_intelligence_insert AFTER INSERT ON public.items FOR EACH ROW EXECUTE FUNCTION public.findez_enrichment_enqueue();
CREATE TRIGGER item_intelligence_identity AFTER UPDATE OF name,category,subcategory,brand,barcode,part_number,notes,import_data,inventory_id
 ON public.items FOR EACH ROW EXECUTE FUNCTION public.findez_enrichment_enqueue();

CREATE FUNCTION public.findez_enrichment_claim() RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE job public.app_item_enrichment;
BEGIN
 UPDATE public.app_item_enrichment SET status='failed',result=jsonb_build_object('reason','Processing could not finish. Retry from review.'),lease_token=NULL
 WHERE status='processing' AND lease_until<now() AND attempts>=3;
 SELECT * INTO job FROM public.app_item_enrichment
 WHERE due_at<=now() AND attempts<3 AND (status='queued' OR (status='processing' AND lease_until<now()))
 ORDER BY CASE WHEN kind='image' THEN 0 ELSE 1 END,due_at,id LIMIT 1 FOR UPDATE SKIP LOCKED;
 IF NOT FOUND THEN RETURN NULL; END IF;
 UPDATE public.app_item_enrichment SET status='processing',attempts=attempts+1,
 lease_token=gen_random_uuid(),lease_until=now()+interval '5 minutes' WHERE id=job.id RETURNING * INTO job;
 RETURN to_jsonb(job);
END $$;
CREATE FUNCTION public.findez_enrichment_finish(p_id uuid,p_token uuid,p_status text,p_result jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE job public.app_item_enrichment; target public.items;
BEGIN
 IF p_status NOT IN ('ready','no_match','failed','skipped') OR octet_length(p_result::text)>20000 THEN RAISE check_violation; END IF;
 SELECT * INTO job FROM public.app_item_enrichment WHERE id=p_id AND status='processing' AND lease_token=p_token FOR UPDATE;
 IF NOT FOUND THEN RETURN jsonb_build_object('saved',false); END IF;
 SELECT * INTO target FROM public.items WHERE item_id=job.item_id;
 IF target.inventory_id IS DISTINCT FROM job.inventory_id OR public.findez_enrichment_identity(to_jsonb(target)) IS DISTINCT FROM job.identity THEN
  p_status:='stale'; p_result:='{}';
 ELSIF (job.kind='image' AND nullif(btrim(target.image_url),'') IS NOT NULL)
 OR (job.kind='classification' AND target.inventory_role<>'unclassified') THEN
  p_status:='skipped'; p_result:='{}';
 END IF;
 IF p_status='ready' AND job.kind='image' THEN
  PERFORM pg_advisory_xact_lock(hashtextextended(p_result->>'image_sha256',0));
  IF EXISTS(SELECT 1 FROM public.app_item_enrichment other WHERE other.id<>job.id AND other.inventory_id=job.inventory_id
   AND other.kind='image' AND other.status IN ('ready','approved')
   AND other.result->>'image_sha256'=p_result->>'image_sha256'
   AND other.result->'identity' IS DISTINCT FROM p_result->'identity') THEN
   p_status:='no_match'; p_result:=jsonb_build_object('reason','This photo also matched another part. Check the exact product identifier.');
  END IF;
 END IF;
 UPDATE public.app_item_enrichment SET status=p_status,result=p_result,lease_token=NULL,lease_until=NULL WHERE id=job.id;
 RETURN jsonb_build_object('saved',true,'status',p_status);
END $$;
CREATE FUNCTION public.findez_enrichment_decide(p_actor uuid,p_inventory uuid,p_ids uuid[],p_decision text) RETURNS jsonb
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
REVOKE ALL ON FUNCTION public.findez_enrichment_identity(jsonb),public.findez_enrichment_enqueue(),public.findez_enrichment_claim(),
 public.findez_enrichment_finish(uuid,uuid,text,jsonb),public.findez_enrichment_decide(uuid,uuid,uuid[],text) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_enrichment_claim(),public.findez_enrichment_finish(uuid,uuid,text,jsonb),
 public.findez_enrichment_decide(uuid,uuid,uuid[],text) TO service_role;

CREATE FUNCTION public.findez_intelligence_config(p_actor uuid,p_inventory uuid,p_operation text,p_value jsonb) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE target public.items; zone text; due timestamptz; headers jsonb;
BEGIN
 PERFORM public.findez_lock_inventory_authority(p_inventory,p_actor);
 IF NOT coalesce(public.findez_inventory_role(p_inventory,p_actor) IN ('owner','admin','editor'),false) THEN RAISE insufficient_privilege; END IF;
 headers:=coalesce(nullif(current_setting('request.headers',true),'')::jsonb,'{}');
 PERFORM set_config('request.headers',(headers||jsonb_build_object('x-findez-actor',p_actor))::text,true);
 IF p_operation='role' THEN
  SELECT * INTO STRICT target FROM public.items WHERE item_id=(p_value->>'item_id')::uuid AND inventory_id=p_inventory FOR UPDATE;
  UPDATE public.items SET inventory_role=p_value->>'role' WHERE item_id=target.item_id RETURNING * INTO target;
  UPDATE public.app_item_enrichment SET status='skipped',lease_token=NULL WHERE item_id=target.item_id AND kind='classification' AND status IN ('queued','processing','ready');
  RETURN jsonb_build_object('item_id',target.item_id,'inventory_role',target.inventory_role,'alerts_changed',false);
 ELSIF p_operation='settings' THEN
  zone:=p_value->>'timezone';
  IF NOT EXISTS(SELECT 1 FROM pg_timezone_names WHERE name=zone) OR jsonb_typeof(p_value->'images_enabled')<>'boolean' THEN RAISE check_violation; END IF;
  INSERT INTO public.app_inventory_intelligence_settings(inventory_id,timezone,images_enabled)
   VALUES(p_inventory,zone,(p_value->>'images_enabled')::boolean)
   ON CONFLICT(inventory_id) DO UPDATE SET timezone=EXCLUDED.timezone,images_enabled=EXCLUDED.images_enabled;
  due:=((now() AT TIME ZONE zone)::date+time '02:00') AT TIME ZONE zone;
  IF due<=now() THEN due:=(((now() AT TIME ZONE zone)::date+1)+time '02:00') AT TIME ZONE zone; END IF;
  UPDATE public.app_item_enrichment SET due_at=due WHERE inventory_id=p_inventory AND kind='image' AND status='queued';
  RETURN p_value;
 ELSE RAISE invalid_parameter_value;
 END IF;
END $$;
REVOKE ALL ON FUNCTION public.findez_intelligence_config(uuid,uuid,text,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_intelligence_config(uuid,uuid,text,jsonb) TO service_role;
-- Preserve inventory removal while continuing to reject unknown dependencies.
DO $$
DECLARE definition text; marker text := '''connector_import_sessions'')';
BEGIN
 definition:=pg_get_functiondef('public.findez_delete_inventory_contents(uuid,uuid,text)'::regprocedure);
 -- Production also includes the reviewed personalization dependencies. Preserve
 -- that expanded allowlist rather than replacing the function with older SQL.
 IF position(marker IN definition)=0 THEN marker:='''personalization_notifications'')'; END IF;
 IF position(marker IN definition)=0 OR position('Unreviewed inventory dependency' IN definition)=0
 THEN RAISE EXCEPTION 'Review inventory deletion guard before migration 086'; END IF;
 EXECUTE replace(definition,marker,left(marker,length(marker)-1)||',''app_item_enrichment'',''app_inventory_intelligence_settings'')');
END $$;
CREATE TABLE public.app_enrichment_image_cleanup (
 path text PRIMARY KEY, created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.app_enrichment_image_cleanup ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.app_enrichment_image_cleanup FROM PUBLIC,anon,authenticated;
GRANT ALL ON public.app_enrichment_image_cleanup TO service_role;
CREATE FUNCTION public.findez_enrichment_file_receipt() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
BEGIN
 IF nullif(OLD.result->>'storage_path','') IS NOT NULL THEN
  IF TG_OP='DELETE' THEN
   INSERT INTO public.app_enrichment_image_cleanup(path) VALUES(OLD.result->>'storage_path') ON CONFLICT DO NOTHING;
  ELSIF NEW.result->>'storage_path' IS DISTINCT FROM OLD.result->>'storage_path'
    OR NEW.status IN ('rejected','stale','skipped','failed','no_match') THEN
   INSERT INTO public.app_enrichment_image_cleanup(path) VALUES(OLD.result->>'storage_path') ON CONFLICT DO NOTHING;
  END IF;
 END IF;
 RETURN NULL;
END $$;
CREATE TRIGGER enrichment_file_receipt AFTER DELETE OR UPDATE ON public.app_item_enrichment
 FOR EACH ROW EXECUTE FUNCTION public.findez_enrichment_file_receipt();
REVOKE ALL ON FUNCTION public.findez_enrichment_file_receipt() FROM PUBLIC,anon,authenticated;
NOTIFY pgrst,'reload schema';
COMMIT;
