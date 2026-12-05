BEGIN;
CREATE FUNCTION public.findez_install_demo_pack(p_pack text, p_catalog text)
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
    WHERE i.organization_id=org AND lower(btrim(s.name))=lower(label)
      AND i.owner_user_id=actor AND s.user_id=actor AND i.team_id IS NULL
      AND public.findez_inventory_policy(i.inventory_id,true) ORDER BY s.created_at,s.id LIMIT 1 FOR SHARE OF s;
  IF NOT FOUND THEN
    -- The release owner can enable the deployment's pilot allowance.
    -- Clients cannot supply this setting through headers or request arguments.
    SELECT coalesce(obj_description('public.findez_install_demo_pack(text,text)'::regprocedure,'pg_proc') = 'FindEZ demo pilot enabled',false) OR EXISTS (SELECT 1 FROM public.profiles WHERE id=actor AND
        (tier IN ('pro','team_member') OR (coalesce(tier,'') NOT IN ('free','pro','team_member') AND is_pro)))
      OR EXISTS (SELECT 1 FROM public.team_memberships m JOIN public.teams t USING(team_id)
        WHERE m.user_id=actor AND t.plan IS NOT NULL AND t.plan_expires_at>now()) INTO paid;
    saved := public.findez_create_organization_space(actor,org,label,
      jsonb_build_object(actor,CASE WHEN paid THEN NULL::integer ELSE 3 END));
    SELECT * INTO STRICT target FROM public.spaces WHERE id=(saved->>'id')::uuid AND user_id=actor AND inventory_id=inv;
    PERFORM pg_advisory_xact_lock(hashtextextended('findez:item-limit:'||actor::text,0));
    IF NOT paid AND (SELECT count(*) FROM public.items WHERE user_id=actor)+jsonb_array_length(entries)>30
       THEN RAISE check_violation; END IF;
    INSERT INTO public.items(user_id,inventory_id,space_id,location,name,category,quantity,notes,
      reorder_enabled,reorder_threshold,reorder_quantity)
    SELECT actor,inv,target.id,target.name,r.name,'Mechanical parts',r.quantity,r.notes,
      r.minimum IS NOT NULL,r.minimum,CASE WHEN r.minimum IS NOT NULL THEN 1 END
      FROM jsonb_to_recordset(entries) AS r(name text,quantity integer,notes text,minimum integer);
    GET DIAGNOSTICS inserted=ROW_COUNT;
    IF inserted<>jsonb_array_length(entries) THEN RAISE data_exception; END IF;
  END IF;
  RETURN jsonb_build_object('space',target.name,'space_id',target.id,'inventory_id',target.inventory_id,
    'created',inserted,'already_installed',inserted=0);
END $$;
COMMENT ON FUNCTION public.findez_install_demo_pack(text,text) IS 'FindEZ demo standard limits';
REVOKE ALL ON FUNCTION public.findez_install_demo_pack(text,text) FROM PUBLIC,anon,service_role;
GRANT EXECUTE ON FUNCTION public.findez_install_demo_pack(text,text) TO authenticated;
NOTIFY pgrst, 'reload schema';
COMMIT;
