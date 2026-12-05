BEGIN;
CREATE OR REPLACE FUNCTION public.findez_install_demo_pack(p_pack text, p_catalog text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = '' AS $$
DECLARE
  actor uuid := auth.uid();
  org uuid;
  inv uuid;
  target public.spaces;
  label text;
  checksum text;
  entries jsonb;
  inserted integer := 0;
  paid boolean;
  saved jsonb;
  candidate text;
  suffix integer := 1;
BEGIN
  IF actor IS NULL OR auth.role() IS DISTINCT FROM 'authenticated'
     OR NOT public.findez_actor_active(actor) THEN RAISE insufficient_privilege; END IF;

  -- Only release-reviewed fixtures may pass through this authenticated RPC.
  -- Hash the exact API wire text before parsing it or taking locks.
  CASE p_pack
    WHEN 'bearings' THEN label := 'Bearings demo'; checksum := '3ca15e8d99d9f627e4fff9c90dc0bf78dfe020ad9fa1b1729fb63560ed4c89db';
    WHEN 'gears' THEN label := 'Gears demo'; checksum := '469cff8ef0e80a75cefa3a9b52ba4d4c7fa1e9da2ea5a12370d80abc49ff28a8';
    ELSE RAISE invalid_parameter_value;
  END CASE;
  IF octet_length(p_catalog) > 8192 OR
     encode(sha256(convert_to(p_catalog,'UTF8')), 'hex') IS DISTINCT FROM checksum
     THEN RAISE invalid_parameter_value; END IF;
  entries := p_catalog::jsonb;
  PERFORM set_config('request.headers','{}',true);
  org := public.findez_ensure_personal_organization(actor);
  inv := public.findez_default_inventory(actor,NULL);
  PERFORM 1 FROM public.app_organizations WHERE organization_id=org AND owner_user_id=actor FOR UPDATE;
  IF NOT FOUND OR NOT EXISTS (
    SELECT 1 FROM public.app_inventories WHERE inventory_id=inv AND organization_id=org
      AND owner_user_id=actor AND team_id IS NULL AND is_default
  ) OR public.findez_inventory_role(inv,actor) IS DISTINCT FROM 'owner'
    OR public.findez_inventory_policy(inv,true) IS DISTINCT FROM true THEN RAISE insufficient_privilege; END IF;

  SELECT s.* INTO target FROM public.spaces s JOIN public.app_inventories i USING(inventory_id)
    JOIN public.app_access_audit a ON a.target_id=s.id AND a.action='demo_pack_installed'
      AND a.actor_id=actor AND a.inventory_id=i.inventory_id AND a.changes->>'pack'=p_pack
    WHERE i.organization_id=org
      AND i.owner_user_id=actor AND s.user_id=actor AND i.team_id IS NULL
      AND public.findez_inventory_policy(i.inventory_id,true) ORDER BY s.created_at,s.id LIMIT 1 FOR SHARE OF s;
  IF NOT FOUND THEN
    -- The release owner can enable the deployment's pilot allowance.
    -- Clients cannot supply this setting through headers or request arguments.
    SELECT coalesce(obj_description('public.findez_install_demo_pack(text,text)'::regprocedure,'pg_proc') = 'FindEZ demo pilot enabled',false) OR EXISTS (SELECT 1 FROM public.profiles WHERE id=actor AND
        (tier IN ('pro','team_member') OR (coalesce(tier,'') NOT IN ('free','pro','team_member') AND is_pro)))
      OR EXISTS (SELECT 1 FROM public.team_memberships m JOIN public.teams t USING(team_id)
        WHERE m.user_id=actor AND t.plan IS NOT NULL AND t.plan_expires_at>now()) INTO paid;
    candidate := label;
    WHILE EXISTS (SELECT 1 FROM public.spaces s JOIN public.app_inventories i USING(inventory_id)
      WHERE i.organization_id=org AND lower(btrim(s.name))=lower(candidate)) LOOP
      suffix := suffix + 1;
      candidate := label || ' ' || suffix;
    END LOOP;
    saved := public.findez_create_organization_space(actor,org,candidate,
      jsonb_build_object(actor,CASE WHEN paid THEN NULL::integer ELSE 3 END));
    SELECT * INTO STRICT target FROM public.spaces WHERE id=(saved->>'id')::uuid AND user_id=actor AND inventory_id=inv;
    PERFORM pg_advisory_xact_lock(hashtextextended('findez:item-limit:'||actor::text,0));
    IF NOT paid AND (SELECT count(*) FROM public.items WHERE user_id=actor)+jsonb_array_length(entries)>30
       THEN RAISE check_violation; END IF;
    INSERT INTO public.items(user_id,inventory_id,space_id,location,name,category,quantity,notes,source_system,
      reorder_enabled,reorder_threshold,reorder_quantity)
    SELECT actor,inv,target.id,target.name,r.name,'Mechanical parts',r.quantity,r.notes,'findez_demo_pack',
      r.minimum IS NOT NULL,r.minimum,CASE WHEN r.minimum IS NOT NULL THEN 1 END
      FROM jsonb_to_recordset(entries) AS r(name text,quantity integer,notes text,minimum integer);
    GET DIAGNOSTICS inserted=ROW_COUNT;
    IF inserted<>jsonb_array_length(entries) THEN RAISE data_exception; END IF;
    INSERT INTO public.app_access_audit(actor_id,organization_id,inventory_id,action,target_id,changes)
    VALUES(actor,org,inv,'demo_pack_installed',target.id,jsonb_build_object('pack',p_pack));
  END IF;
  RETURN jsonb_build_object('space',target.name,'space_id',target.id,'inventory_id',target.inventory_id,
    'created',inserted,'already_installed',inserted=0);
END $$;

-- Keep the deployment-owned pilot setting and the existing grants.
-- Only the notification and reorder decisions exclude sample rows. Search,
-- classification, audit and Space Ask still see them as ordinary records.
CREATE FUNCTION pg_temp.patch_demo_guard(signature regprocedure, old_fragment text, new_fragment text)
RETURNS void LANGUAGE plpgsql AS $$
DECLARE body text := pg_get_functiondef(signature);
BEGIN
  IF strpos(body,new_fragment)>0 THEN RETURN; END IF;
  IF strpos(body,old_fragment)=0 THEN RAISE EXCEPTION 'Unexpected definition: %',signature; END IF;
  EXECUTE replace(body,old_fragment,new_fragment);
END $$;

CREATE OR REPLACE FUNCTION public.findez_notification_item_condition(p_actor uuid,r jsonb)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
  SELECT r->>'source_system' IS DISTINCT FROM 'findez_demo_pack' AND
    (public.findez_notification_condition(r) OR coalesce((r->>'quantity')::numeric>=0 AND
      (r->>'quantity')::numeric <= (SELECT threshold FROM public.notification_stock_rules
        WHERE user_id=p_actor AND item_id=(r->>'item_id')::uuid),false))
$$;
SELECT pg_temp.patch_demo_guard('public.findez_reorder_after_stock()',
  'IF NOT NEW.reorder_enabled OR', $f$IF NEW.source_system='findez_demo_pack' OR NOT NEW.reorder_enabled OR$f$);
SELECT pg_temp.patch_demo_guard('public.findez_choose_daily_focus(uuid,date,uuid)',
  'WHERE i.user_id=p_user', $f$WHERE i.user_id=p_user AND i.source_system IS DISTINCT FROM 'findez_demo_pack'$f$);
SELECT pg_temp.patch_demo_guard('public.findez_daily_focus_view(public.personalization_notifications,public.notification_preferences,boolean)',
  'AND item_id=target;', $f$AND item_id=target AND source_system IS DISTINCT FROM 'findez_demo_pack';$f$);
SELECT pg_temp.patch_demo_guard('public.findez_daily_focus_view(public.personalization_notifications,public.notification_preferences,boolean)',
  'AND (created_at AT TIME ZONE p.timezone)', $f$AND source_system IS DISTINCT FROM 'findez_demo_pack' AND (created_at AT TIME ZONE p.timezone)$f$);

-- Recognize installations made by the previous release. Require the entire
-- original catalog, a shared creation transaction timestamp and matching
-- owner and inventory. A similarly named Space or individually added item
-- cannot qualify on its name alone.
CREATE TEMP TABLE demo_backfill ON COMMIT DROP AS
WITH catalog(pack,label,count_items,digest) AS (VALUES
  ('bearings','Bearings demo',7,'51338f757ee21e643cf10c1f431f4b1f41c407287d235e391ecbd5369ba7769c'),
  ('gears','Gears demo',10,'4898ee6c1c246299c632c3f82c02fd632abde81500efcaf4c83e440299842932')
)
SELECT c.pack,s.id AS space_id,s.user_id,s.inventory_id,inv.organization_id,array_agg(i.item_id) ids
FROM catalog c JOIN public.spaces s ON true
JOIN public.app_inventories inv ON inv.inventory_id=s.inventory_id AND inv.owner_user_id=s.user_id AND inv.team_id IS NULL
JOIN public.items i ON i.space_id=s.id AND i.created_at=s.created_at AND i.user_id=s.user_id
  AND i.inventory_id=s.inventory_id AND i.source_system IS NULL
JOIN public.app_access_audit a ON a.inventory_id=s.inventory_id AND a.action='item_insert'
  AND a.target_id=i.item_id AND a.created_at=s.created_at AND a.changes->'after'->>'location'=c.label
GROUP BY c.pack,c.count_items,c.digest,s.id,s.user_id,s.inventory_id,inv.organization_id
HAVING count(*)=c.count_items AND encode(sha256(convert_to(string_agg(i.name||'|'||coalesce(i.notes,''),E'\n' ORDER BY i.name COLLATE "C"),'UTF8')),'hex')=c.digest;

INSERT INTO public.app_access_audit(actor_id,organization_id,inventory_id,action,target_id,changes)
SELECT user_id,organization_id,inventory_id,'demo_pack_installed',space_id,jsonb_build_object('pack',pack) FROM demo_backfill;
UPDATE public.items i SET source_system='findez_demo_pack'
FROM demo_backfill b WHERE i.item_id=ANY(b.ids);
UPDATE public.personalization_notifications n SET state='resolved',suppression_reason='resolved'
FROM demo_backfill b WHERE n.state NOT IN ('resolved','dismissed') AND
  ((n.category='low_stock' AND n.entity_id=ANY(b.ids)) OR
   (n.category='daily_inventory' AND n.daily_focus->>'id' IN (SELECT id::text FROM unnest(b.ids) id)));
UPDATE public.app_reorder_requests r SET status='dismissed'
FROM demo_backfill b WHERE r.status='pending' AND r.item_id=ANY(b.ids);
NOTIFY pgrst, 'reload schema';
COMMIT;
