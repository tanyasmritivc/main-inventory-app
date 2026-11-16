-- Organisations -> Spaces. Compatibility containers and all existing members stay.
BEGIN;
SET LOCAL lock_timeout = '10s';

CREATE TEMP TABLE before_org_members ON COMMIT DROP AS SELECT * FROM public.app_organization_members;
CREATE TEMP TABLE before_team_members ON COMMIT DROP AS SELECT * FROM public.team_memberships;
CREATE TEMP TABLE before_inventory_members ON COMMIT DROP AS SELECT * FROM public.app_inventory_members;

ALTER TABLE public.app_inventories ADD COLUMN IF NOT EXISTS organization_id uuid REFERENCES public.app_organizations;
CREATE INDEX IF NOT EXISTS app_inventories_organization ON public.app_inventories(organization_id);
CREATE TABLE IF NOT EXISTS public.app_personal_organizations (
 user_id uuid PRIMARY KEY REFERENCES auth.users ON DELETE CASCADE,
 organization_id uuid NOT NULL UNIQUE REFERENCES public.app_organizations ON DELETE CASCADE
);
ALTER TABLE public.app_personal_organizations ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.app_personal_organizations FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.app_personal_organizations TO service_role;

CREATE OR REPLACE FUNCTION public.findez_ensure_personal_organization(p_actor uuid) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE org uuid;
BEGIN
 IF NOT public.findez_actor_active(p_actor) THEN RAISE insufficient_privilege; END IF;
 PERFORM 1 FROM auth.users WHERE id=p_actor FOR UPDATE;
 SELECT organization_id INTO org FROM public.app_personal_organizations WHERE user_id=p_actor;
 IF org IS NULL THEN
  INSERT INTO public.app_organizations(name,owner_user_id) VALUES('Personal',p_actor) RETURNING organization_id INTO org;
  INSERT INTO public.app_organization_members VALUES(org,p_actor,'owner');
  INSERT INTO public.app_personal_organizations VALUES(p_actor,org);
 END IF;
 -- Also recover pre-existing personal content when a previously inactive
 -- account becomes active after the migration.
 UPDATE public.app_inventories SET organization_id=org
  WHERE owner_user_id=p_actor AND team_id IS NULL AND organization_id IS NULL;
 RETURN org;
END $$;
REVOKE ALL ON FUNCTION public.findez_ensure_personal_organization(uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_ensure_personal_organization(uuid) TO service_role;

-- A standalone team becomes its own organisation, retaining every enrolled person.
-- The stable team UUID is also its organisation UUID; no teams are merged.
INSERT INTO public.app_organizations(organization_id,name,owner_user_id,created_at)
 SELECT team_id,name,owner_user_id,created_at FROM public.teams WHERE organization_id IS NULL AND EXISTS(SELECT 1 FROM auth.users u WHERE u.id=teams.owner_user_id)
 ON CONFLICT(organization_id) DO NOTHING;
INSERT INTO public.app_organization_members(organization_id,user_id,role)
 SELECT t.team_id,m.user_id,CASE m.role WHEN 'owner' THEN 'owner' WHEN 'mentor' THEN 'admin' ELSE 'member' END
 FROM public.teams t JOIN public.team_memberships m USING(team_id) WHERE t.organization_id IS NULL AND EXISTS(SELECT 1 FROM public.app_organizations o WHERE o.organization_id=t.team_id) AND EXISTS(SELECT 1 FROM auth.users u WHERE u.id=m.user_id)
 ON CONFLICT(organization_id,user_id) DO NOTHING;
INSERT INTO public.app_organization_members(organization_id,user_id,role)
 SELECT team_id,owner_user_id,'owner' FROM public.teams WHERE organization_id IS NULL AND EXISTS(SELECT 1 FROM auth.users u WHERE u.id=teams.owner_user_id)
 ON CONFLICT(organization_id,user_id) DO NOTHING;
UPDATE public.teams SET organization_id=team_id WHERE organization_id IS NULL AND EXISTS(SELECT 1 FROM public.app_organizations o WHERE o.organization_id=teams.team_id);
DO $$ DECLARE actor uuid; BEGIN
 FOR actor IN SELECT id FROM auth.users WHERE public.findez_actor_active(id) LOOP
  PERFORM public.findez_ensure_personal_organization(actor);
 END LOOP;
END $$;
UPDATE public.app_inventories i SET organization_id=t.organization_id FROM public.teams t
 WHERE i.team_id=t.team_id AND i.organization_id IS DISTINCT FROM t.organization_id;
UPDATE public.app_inventories i SET organization_id=p.organization_id FROM public.app_personal_organizations p
 WHERE i.team_id IS NULL AND i.owner_user_id=p.user_id AND i.organization_id IS NULL;

CREATE OR REPLACE FUNCTION public.findez_bind_inventory_organization() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE org uuid;
BEGIN
 IF NEW.team_id IS NOT NULL THEN
  SELECT organization_id INTO org FROM public.teams WHERE team_id=NEW.team_id;
  IF NEW.organization_id IS NOT NULL AND NEW.organization_id IS DISTINCT FROM org THEN RAISE check_violation; END IF;
  NEW.organization_id:=org;
 ELSIF NEW.organization_id IS NULL THEN
  NEW.organization_id:=public.findez_ensure_personal_organization(NEW.owner_user_id);
 END IF;
 IF TG_OP='UPDATE' AND NEW.organization_id IS DISTINCT FROM OLD.organization_id
  AND public.findez_request_actor() IS NOT NULL THEN RAISE insufficient_privilege; END IF;
 RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION public.findez_bind_inventory_organization() FROM PUBLIC,anon,authenticated;
DROP TRIGGER IF EXISTS organization_inventory_parent ON public.app_inventories;
CREATE TRIGGER organization_inventory_parent BEFORE INSERT OR UPDATE ON public.app_inventories
 FOR EACH ROW EXECUTE FUNCTION public.findez_bind_inventory_organization();

-- Serialize direct Space writes with organisation membership changes as well.
CREATE OR REPLACE FUNCTION public.findez_lock_inventory_authority(p_inventory uuid,p_actor uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE inv public.app_inventories; checked public.app_inventories;
BEGIN
 SELECT * INTO inv FROM public.app_inventories WHERE inventory_id=p_inventory;
 IF NOT FOUND THEN RAISE no_data_found; END IF;
 IF inv.organization_id IS NOT NULL THEN
  PERFORM 1 FROM public.app_organizations WHERE organization_id=inv.organization_id FOR UPDATE;
  IF NOT FOUND THEN RAISE no_data_found; END IF;
 END IF;
 IF inv.team_id IS NOT NULL THEN
  PERFORM 1 FROM public.teams WHERE team_id=inv.team_id FOR UPDATE;
  IF NOT FOUND THEN RAISE no_data_found; END IF;
 END IF;
 SELECT * INTO checked FROM public.app_inventories WHERE inventory_id=p_inventory FOR UPDATE;
 IF NOT FOUND OR checked.team_id IS DISTINCT FROM inv.team_id OR checked.organization_id IS DISTINCT FROM inv.organization_id THEN RAISE serialization_failure; END IF;
END $$;

-- Save the deployed permission implementation once, keeping the original OID
-- for every existing RLS policy and image authorization dependency.
DO $$ DECLARE source text; BEGIN
 IF to_regprocedure('public.findez_inventory_role_before_087(uuid,uuid)') IS NULL THEN
  source:=pg_get_functiondef('public.findez_inventory_role(uuid,uuid)'::regprocedure);
  source:=replace(source,'FUNCTION public.findez_inventory_role(', 'FUNCTION public.findez_inventory_role_before_087(');
  EXECUTE source;
 END IF;
END $$;
REVOKE ALL ON FUNCTION public.findez_inventory_role_before_087(uuid,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_inventory_role_before_087(uuid,uuid) TO service_role;
CREATE OR REPLACE FUNCTION public.findez_inventory_role(p_inventory uuid,p_actor uuid) RETURNS text
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT CASE WHEN NOT public.findez_actor_active(p_actor) THEN NULL
  WHEN i.organization_id IS NOT NULL AND om.user_id IS NULL THEN NULL
  ELSE coalesce(public.findez_inventory_role_before_087(p_inventory,p_actor),
    CASE WHEN i.team_id IS NULL AND om.role IN ('owner','admin') THEN om.role
         WHEN om.user_id IS NOT NULL THEN 'viewer' END) END
 FROM public.app_inventories i LEFT JOIN public.app_organization_members om
  ON om.organization_id=i.organization_id AND om.user_id=p_actor
 WHERE i.inventory_id=p_inventory
$$;

-- Personal sharing has row-level grants. Keep those grants, but never let the
-- legacy personal-inventory bypass give an organization Viewer write access.
DO $$ DECLARE source text; BEGIN
 IF to_regprocedure('public.findez_inventory_policy_before_087(uuid,boolean)') IS NULL THEN
  source:=pg_get_functiondef('public.findez_inventory_policy(uuid,boolean)'::regprocedure);
  EXECUTE replace(source,'FUNCTION public.findez_inventory_policy(', 'FUNCTION public.findez_inventory_policy_before_087(');
 END IF;
END $$;
REVOKE ALL ON FUNCTION public.findez_inventory_policy_before_087(uuid,boolean) FROM PUBLIC,anon,authenticated;
CREATE OR REPLACE FUNCTION public.findez_inventory_policy(p_inventory uuid,p_write boolean) RETURNS boolean
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path=public AS $$
DECLARE inv public.app_inventories; role_name text; actor uuid:=public.findez_request_actor(); claims jsonb;
BEGIN
 SELECT * INTO inv FROM public.app_inventories WHERE inventory_id=p_inventory;
 claims:=nullif(current_setting('request.jwt.claims',true),'')::jsonb;
 IF claims ? 'api_key_id' OR inv.organization_id IS NULL THEN
  RETURN public.findez_inventory_policy_before_087(p_inventory,p_write);
 END IF;
 role_name:=public.findez_inventory_role(p_inventory,actor);
 IF role_name IS NOT NULL THEN RETURN NOT p_write OR role_name IN ('owner','admin','editor'); END IF;
 IF EXISTS(SELECT 1 FROM public.app_personal_organizations WHERE organization_id=inv.organization_id)
 THEN RETURN public.findez_inventory_policy_before_087(p_inventory,p_write); END IF;
 RETURN false;
END $$;
CREATE OR REPLACE FUNCTION public.findez_inventory_fences(p_actor uuid) RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('inventory_id',i.inventory_id,'team_id',i.team_id,
  'role',public.findez_inventory_role(i.inventory_id,p_actor))),'[]'::jsonb)
 FROM public.app_inventories i WHERE i.team_id IS NOT NULL OR i.access_mode='restricted'
 OR EXISTS(SELECT 1 FROM public.app_inventory_members m WHERE m.inventory_id=i.inventory_id)
 OR (i.organization_id IS NOT NULL AND (
  EXISTS(SELECT 1 FROM public.app_organization_members m WHERE m.organization_id=i.organization_id AND m.user_id=p_actor)
  OR NOT EXISTS(SELECT 1 FROM public.app_personal_organizations p WHERE p.organization_id=i.organization_id)))
$$;

CREATE OR REPLACE FUNCTION public.findez_create_organization_space(p_actor uuid,p_organization uuid,p_name text,p_space_limits jsonb DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE org public.app_organizations; inv public.app_inventories; saved public.spaces; space_limit integer; compatibility_team uuid; prior_headers text; prior_claims text;
BEGIN
 IF NOT public.findez_actor_active(p_actor) OR p_name IS NULL OR length(btrim(p_name)) NOT BETWEEN 1 AND 100 THEN RAISE insufficient_privilege; END IF;
 SELECT * INTO org FROM public.app_organizations WHERE organization_id=p_organization FOR UPDATE;
 IF NOT FOUND OR NOT EXISTS(SELECT 1 FROM public.app_organization_members WHERE organization_id=p_organization AND user_id=p_actor) THEN RAISE insufficient_privilege; END IF;
 IF EXISTS(SELECT 1 FROM public.spaces s JOIN public.app_inventories i USING(inventory_id)
   WHERE i.organization_id=p_organization AND lower(btrim(s.name))=lower(btrim(p_name))) THEN
  RAISE unique_violation USING message='A Space with this name already exists in this organisation.';
 END IF;
 SELECT * INTO inv FROM public.app_inventories i WHERE organization_id=p_organization
  AND public.findez_inventory_role(i.inventory_id,p_actor) IN ('owner','admin','editor')
  ORDER BY is_default DESC,created_at,inventory_id LIMIT 1;
 IF NOT FOUND THEN
  IF NOT EXISTS(SELECT 1 FROM public.app_organization_members WHERE organization_id=p_organization
    AND user_id=p_actor AND role IN ('owner','admin')) THEN RAISE insufficient_privilege; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.app_personal_organizations WHERE organization_id=p_organization) THEN
   -- Keep shared ownership/account-deletion custody on its established internal
   -- team path. This container never appears as another level in the product.
   prior_headers:=current_setting('request.headers',true); prior_claims:=current_setting('request.jwt.claims',true);
   PERFORM set_config('request.headers','{}',true);
   PERFORM set_config('request.jwt.claims','{"role":"service_role"}',true);
   INSERT INTO public.teams(name,owner_user_id,program,custom_category,join_code,organization_id)
    VALUES('Organisation '||p_organization::text,org.owner_user_id,'custom','Project',public.findez_workspace_join_code(),p_organization)
    RETURNING team_id INTO compatibility_team;
   INSERT INTO public.team_memberships(team_id,user_id,role) VALUES(compatibility_team,org.owner_user_id,'owner');
   SELECT * INTO inv FROM public.app_inventories WHERE team_id=compatibility_team ORDER BY is_default DESC,inventory_id LIMIT 1;
   PERFORM set_config('request.headers',coalesce(prior_headers,''),true);
   PERFORM set_config('request.jwt.claims',coalesce(prior_claims,''),true);
  END IF;
  IF inv.inventory_id IS NULL THEN
   INSERT INTO public.app_inventories(owner_user_id,created_by_user_id,name,organization_id,team_id,access_mode)
    VALUES(org.owner_user_id,p_actor,'Organisation '||p_organization::text,p_organization,compatibility_team,'workspace') RETURNING * INTO inv;
  END IF;
 END IF;
 IF p_space_limits IS NULL OR NOT (p_space_limits ? inv.owner_user_id::text) THEN RAISE check_violation; END IF;
 space_limit:=(p_space_limits->>inv.owner_user_id::text)::integer;
 PERFORM pg_advisory_xact_lock(hashtextextended('findez:space-limit:'||inv.owner_user_id::text,0));
 IF space_limit IS NOT NULL AND (SELECT count(*) FROM public.spaces WHERE user_id=inv.owner_user_id AND lower(btrim(name))<>'unsorted')>=space_limit THEN
  RAISE check_violation USING message='Space limit reached.';
 END IF;
 INSERT INTO public.spaces(user_id,name,inventory_id) VALUES(inv.owner_user_id,btrim(p_name),inv.inventory_id) RETURNING * INTO saved;
 RETURN to_jsonb(saved)||jsonb_build_object('organization_id',p_organization);
END $$;
REVOKE ALL ON FUNCTION public.findez_create_organization_space(uuid,uuid,text,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_create_organization_space(uuid,uuid,text,jsonb) TO service_role;


-- Use the canonical organisation parent for every AI/item authorization check.
CREATE OR REPLACE FUNCTION public.findez_world_inventory_matches(p_actor uuid,p_world text,p_inventory uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT public.findez_actor_active(p_actor) AND public.findez_inventory_role(p_inventory,p_actor) IS NOT NULL
 AND EXISTS(SELECT 1 FROM public.app_inventories i WHERE i.inventory_id=p_inventory AND
  (i.organization_id::text=p_world OR (p_world='personal' AND EXISTS(
   SELECT 1 FROM public.app_personal_organizations p WHERE p.user_id=p_actor AND p.organization_id=i.organization_id))))
$$;

-- Keep old pending reviews valid. New reviews create only Spaces, using the
-- existing durable receipt and composite item transaction for retries/rollback.
DO $$ DECLARE source text; BEGIN
 IF to_regprocedure('public.findez_world_structure_before_087(uuid,text,uuid,text,jsonb)') IS NULL THEN
  source:=pg_get_functiondef('public.findez_world_structure_action(uuid,text,uuid,text,jsonb)'::regprocedure);
  EXECUTE replace(source,'FUNCTION public.findez_world_structure_action(', 'FUNCTION public.findez_world_structure_before_087(');
 END IF;
END $$;
REVOKE ALL ON FUNCTION public.findez_world_structure_before_087(uuid,text,uuid,text,jsonb) FROM PUBLIC,anon,authenticated;
CREATE OR REPLACE FUNCTION public.findez_world_structure_action(p_actor uuid,p_world text,p_action uuid,p_decision text,p_space_limits jsonb DEFAULT NULL)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE mid uuid; context jsonb; action jsonb; entry jsonb; saved jsonb; org uuid;
 space_name text; inv uuid; owner_id uuid; output jsonb:='[]'; matches integer;
BEGIN
 IF NOT coalesce(public.findez_actor_active(p_actor),false) OR NOT coalesce(p_decision IN ('confirm','cancel'),false) THEN RAISE insufficient_privilege; END IF;
 IF p_world='personal' THEN SELECT organization_id INTO org FROM public.app_personal_organizations WHERE user_id=p_actor;
 ELSE org:=p_world::uuid; END IF;
 PERFORM 1 FROM public.app_organizations WHERE organization_id=org FOR UPDATE;
 IF NOT EXISTS(SELECT 1 FROM public.app_organization_members WHERE organization_id=org AND user_id=p_actor) THEN RAISE insufficient_privilege; END IF;
 PERFORM pg_advisory_xact_lock(hashtextextended('findez:world:'||p_actor::text||':'||p_world,0));
 SELECT m.id,m.answer_context,a.value INTO STRICT mid,context,action
 FROM public.messages m JOIN public.conversations c ON c.id=m.conversation_id
 CROSS JOIN LATERAL jsonb_array_elements(coalesce(m.answer_context->'world_actions','[]')) a(value)
 WHERE c.user_id=p_actor AND c.world_key=p_world AND m.role='assistant'
 AND a.value->>'id'=p_action::text FOR UPDATE OF m;
 IF action->'plan'->>'hierarchy' IS DISTINCT FROM 'organization_spaces' THEN
  RETURN public.findez_world_structure_before_087(p_actor,p_world,p_action,p_decision,p_space_limits);
 END IF;
 IF action->>'world' IS DISTINCT FROM p_world OR NOT coalesce(action->>'status' IN ('pending','confirmed','cancelled'),false) THEN RAISE check_violation; END IF;
 IF action->>'status'<>'pending' THEN RETURN action; END IF;
 IF p_decision='cancel' THEN action:=action||'{"status":"cancelled"}'::jsonb;
 ELSE
  IF action->>'expires_at' IS NULL OR (action->>'expires_at')::timestamptz<=now() THEN RAISE check_violation; END IF;
  IF action->'version'='2'::jsonb AND current_setting('findez.world_task_action',true) IS DISTINCT FROM p_action::text THEN RAISE check_violation; END IF;
  IF jsonb_typeof(action->'plan'->'inventories') IS DISTINCT FROM 'array' OR jsonb_array_length(action->'plan'->'inventories') NOT BETWEEN 1 AND 30 THEN RAISE check_violation; END IF;
  FOR entry IN SELECT value FROM jsonb_array_elements(action->'plan'->'inventories') LOOP
   IF jsonb_typeof(entry->'spaces') IS DISTINCT FROM 'array' OR jsonb_array_length(entry->'spaces')<>1 THEN RAISE check_violation; END IF;
   space_name:=btrim(entry->'spaces'->>0);
   IF nullif(space_name,'') IS NULL OR length(space_name)>100 THEN RAISE check_violation; END IF;
   SELECT count(*) INTO matches FROM public.spaces s JOIN public.app_inventories i USING(inventory_id)
    WHERE i.organization_id=org AND lower(btrim(s.name))=lower(space_name);
   IF matches>1 THEN RAISE check_violation; END IF;
   IF matches=0 THEN
    saved:=public.findez_create_organization_space(p_actor,org,space_name,p_space_limits);
    inv:=(saved->>'inventory_id')::uuid;
   ELSE
    SELECT s.inventory_id,s.name INTO inv,space_name FROM public.spaces s JOIN public.app_inventories i USING(inventory_id)
     WHERE i.organization_id=org AND lower(btrim(s.name))=lower(space_name);
   END IF;
   PERFORM public.findez_lock_inventory_authority(inv,p_actor);
   IF NOT coalesce(public.findez_inventory_role(inv,p_actor) IN ('owner','admin','editor'),false) THEN RAISE insufficient_privilege; END IF;
   output:=output||jsonb_build_array(jsonb_build_object('inventory_id',inv,'name',entry->>'name','spaces',jsonb_build_array(space_name)));
  END LOOP;
  action:=action||jsonb_build_object('status','confirmed','receipt',jsonb_build_object('organization_id',org,'inventories',output,'confirmed_at',now()));
  INSERT INTO public.app_access_audit(actor_id,organization_id,action,target_id,changes)
   VALUES(p_actor,org,'chat_spaces_create',p_action,jsonb_build_object('spaces',output));
 END IF;
 UPDATE public.messages SET answer_context=jsonb_set(context,'{world_actions}',
  (SELECT jsonb_agg(CASE WHEN value->>'id'=p_action::text THEN action ELSE value END) FROM jsonb_array_elements(context->'world_actions'))) WHERE id=mid;
 RETURN action;
END $$;
NOTIFY pgrst,'reload schema';

-- Direct authenticated reads use the same organization membership floor.
-- Private conversations and personal notes retain their existing policies.
CREATE OR REPLACE FUNCTION public.findez_organization_space_read(p_inventory uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT public.findez_inventory_role(p_inventory,auth.uid()) IS NOT NULL
$$;
REVOKE ALL ON FUNCTION public.findez_organization_space_read(uuid) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.findez_organization_space_read(uuid) TO authenticated;
DO $$ DECLARE resource text; BEGIN
 FOREACH resource IN ARRAY ARRAY['spaces','items','bins'] LOOP
  EXECUTE format('DROP POLICY IF EXISTS organization_member_read ON public.%I',resource);
  EXECUTE format('CREATE POLICY organization_member_read ON public.%I FOR SELECT TO authenticated USING (public.findez_organization_space_read(inventory_id))',resource);
 END LOOP;
END $$;

-- First-run setup is one idempotent organization + Space transaction.
CREATE TABLE IF NOT EXISTS public.app_organization_setup_receipts (
 user_id uuid NOT NULL REFERENCES auth.users ON DELETE CASCADE,
 request_id uuid NOT NULL, input jsonb NOT NULL, receipt jsonb NOT NULL,
 PRIMARY KEY(user_id,request_id)
);
ALTER TABLE public.app_organization_setup_receipts ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.app_organization_setup_receipts FROM PUBLIC,anon,authenticated;
GRANT ALL ON public.app_organization_setup_receipts TO service_role;
CREATE OR REPLACE FUNCTION public.findez_setup_organization(p_actor uuid,p_request uuid,p_name text,p_space text,p_personal boolean,p_space_limits jsonb)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE org uuid; saved jsonb; requested jsonb; previous public.app_organization_setup_receipts;
BEGIN
 IF NOT public.findez_actor_active(p_actor) THEN RAISE insufficient_privilege; END IF;
 requested:=jsonb_build_object('name',p_name,'space',p_space,'personal',p_personal);
 PERFORM 1 FROM auth.users WHERE id=p_actor FOR UPDATE;
 SELECT * INTO previous FROM public.app_organization_setup_receipts WHERE user_id=p_actor AND request_id=p_request;
 IF FOUND THEN
  IF previous.input IS DISTINCT FROM requested THEN RAISE check_violation; END IF;
  IF NOT EXISTS(SELECT 1 FROM public.app_organization_members WHERE organization_id=(previous.receipt->>'organization_id')::uuid AND user_id=p_actor) THEN RAISE insufficient_privilege; END IF;
  RETURN previous.receipt;
 END IF;
 IF p_personal THEN org:=public.findez_ensure_personal_organization(p_actor);
 ELSE
  saved:=public.findez_manage_collaboration(p_actor,'organization_create',jsonb_build_object('name',p_name));
  org:=(saved->>'organization_id')::uuid;
 END IF;
 saved:=jsonb_build_object('organization_id',org,'space',public.findez_create_organization_space(p_actor,org,p_space,p_space_limits));
 INSERT INTO public.app_organization_setup_receipts VALUES(p_actor,p_request,requested,saved);
 RETURN saved;
END $$;
REVOKE ALL ON FUNCTION public.findez_setup_organization(uuid,uuid,text,text,boolean,jsonb) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_setup_organization(uuid,uuid,text,text,boolean,jsonb) TO service_role;

-- Explicit departure/removal now acts at the visible organisation boundary.
-- Retain shared storage under the organisation owner before removing a person's
-- compatibility assignments. This helper is never called by the data migration.
CREATE OR REPLACE FUNCTION public.findez_release_organization_assignments(p_org uuid,p_user uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE custodian uuid; prior_headers text; prior_claims text;
BEGIN
 SELECT owner_user_id INTO STRICT custodian FROM public.app_organizations WHERE organization_id=p_org FOR UPDATE;
 IF custodian=p_user THEN RAISE insufficient_privilege; END IF;
 prior_headers:=current_setting('request.headers',true); prior_claims:=current_setting('request.jwt.claims',true);
 PERFORM set_config('request.headers','{}',true);
 PERFORM set_config('request.jwt.claims','{"role":"service_role"}',true);
 PERFORM 1 FROM public.teams WHERE organization_id=p_org ORDER BY team_id FOR UPDATE;
 INSERT INTO public.team_memberships(team_id,user_id,role)
  SELECT team_id,custodian,'owner' FROM public.teams WHERE organization_id=p_org AND owner_user_id=p_user
  ON CONFLICT(team_id,user_id) DO UPDATE SET role='owner';
 UPDATE public.teams SET owner_user_id=custodian WHERE organization_id=p_org AND owner_user_id=p_user;
 DELETE FROM public.app_inventory_members m USING public.app_inventories i
  WHERE m.user_id=p_user AND m.inventory_id=i.inventory_id AND i.organization_id=p_org;
 DELETE FROM public.team_members m USING public.team_shares s,public.app_inventories i
  WHERE m.member_user_id=p_user AND m.share_id=s.share_id AND s.inventory_id=i.inventory_id AND i.organization_id=p_org;
 DELETE FROM public.team_memberships m USING public.teams t
  WHERE m.user_id=p_user AND m.team_id=t.team_id AND t.organization_id=p_org;
 PERFORM set_config('request.headers',coalesce(prior_headers,''),true);
 PERFORM set_config('request.jwt.claims',coalesce(prior_claims,''),true);
END $$;
REVOKE ALL ON FUNCTION public.findez_release_organization_assignments(uuid,uuid) FROM PUBLIC,anon,authenticated,service_role;
DO $$ DECLARE definition text; old_text text; BEGIN
 definition:=pg_get_functiondef('public.findez_manage_collaboration_legacy(uuid,text,jsonb)'::regprocedure);
 old_text:=$old$IF EXISTS(SELECT 1 FROM public.teams t JOIN public.team_memberships m USING(team_id) WHERE t.organization_id=org AND m.user_id=target) THEN
    RAISE check_violation USING message='Remove this person from organization workspaces first.';
   END IF;$old$;
 IF position(old_text IN definition)>0 THEN
  EXECUTE replace(definition,old_text,'PERFORM public.findez_release_organization_assignments(org,target);');
 ELSIF position('findez_release_organization_assignments(org,target)' IN definition)=0 THEN RAISE EXCEPTION 'Organization member removal source differs'; END IF;
 definition:=pg_get_functiondef('public.findez_leave_organization(uuid,uuid,text)'::regprocedure);
 old_text:='-- Same parent-first lock order as inventory writes and ownership transfers.';
 IF position('findez_release_organization_assignments(p_organization,p_actor)' IN definition)=0 THEN
  IF position(old_text IN definition)=0 THEN RAISE EXCEPTION 'Organization departure source differs'; END IF;
  EXECUTE replace(definition,old_text,'PERFORM public.findez_release_organization_assignments(p_organization,p_actor);');
 END IF;
END $$;

-- A private Personal organisation must not make every account undeletable.
-- Shared/attached organisations still require the existing ownership handoff.
CREATE OR REPLACE FUNCTION public.findez_private_personal_organization(p_org uuid,p_actor uuid) RETURNS boolean
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=public AS $$
 SELECT EXISTS(SELECT 1 FROM public.app_personal_organizations p JOIN public.app_organizations o USING(organization_id)
  WHERE p.organization_id=p_org AND p.user_id=p_actor AND o.owner_user_id=p_actor)
 AND NOT EXISTS(SELECT 1 FROM public.app_organization_members WHERE organization_id=p_org AND user_id<>p_actor)
 AND NOT EXISTS(SELECT 1 FROM public.teams WHERE organization_id=p_org)
 AND NOT EXISTS(SELECT 1 FROM public.app_inventories WHERE organization_id=p_org AND owner_user_id<>p_actor)
$$;
REVOKE ALL ON FUNCTION public.findez_private_personal_organization(uuid,uuid) FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.findez_private_personal_organization(uuid,uuid) TO service_role;
DO $$ DECLARE definition text; old_text text; BEGIN
 definition:=pg_get_functiondef('public.findez_prepare_account_deletion(uuid,jsonb)'::regprocedure);
 old_text:='IF EXISTS(SELECT 1 FROM public.app_organizations WHERE owner_user_id=p_actor) THEN';
 IF position(old_text IN definition)>0 THEN
  EXECUTE replace(definition,old_text,$replacement$PERFORM 1 FROM public.app_organizations WHERE owner_user_id=p_actor ORDER BY organization_id FOR UPDATE;
 IF EXISTS(SELECT 1 FROM public.app_organizations WHERE owner_user_id=p_actor AND NOT public.findez_private_personal_organization(organization_id,p_actor)) THEN$replacement$);
 ELSIF position('NOT public.findez_private_personal_organization(organization_id,p_actor)' IN definition)=0 THEN RAISE EXCEPTION 'Account preflight source differs'; END IF;
 definition:=pg_get_functiondef('public.findez_preserve_shared_account_content()'::regprocedure);
 old_text:='FOR ws IN SELECT * FROM public.teams WHERE owner_user_id=OLD.id ORDER BY team_id FOR UPDATE LOOP';
 IF position('Remove only the sole-member Personal organization' IN definition)=0 THEN
  IF position(old_text IN definition)=0 THEN RAISE EXCEPTION 'Account preservation source differs'; END IF;
  EXECUTE replace(definition,old_text,$replacement$-- Remove only the sole-member Personal organization inside Auth's deletion transaction.
 -- Preparation has already retained its file cleanup manifest. A later failure
 -- rolls back this cleanup and the entire identity deletion together.
 DELETE FROM public.app_inventories i USING public.app_personal_organizations p
  WHERE p.user_id=OLD.id AND i.organization_id=p.organization_id
   AND public.findez_private_personal_organization(p.organization_id,OLD.id);
 DELETE FROM public.app_organizations o USING public.app_personal_organizations p
  WHERE p.user_id=OLD.id AND o.organization_id=p.organization_id
   AND public.findez_private_personal_organization(p.organization_id,OLD.id);
 FOR ws IN SELECT * FROM public.teams WHERE owner_user_id=OLD.id ORDER BY team_id FOR UPDATE LOOP$replacement$);
 END IF;
 -- Personal maps to a particular person's history and private sharing. It is
 -- not an organisation whose ownership can be handed to another account.
 definition:=pg_get_functiondef('public.findez_transfer_resource_owner(uuid,text,uuid,uuid,text)'::regprocedure);
 old_text:='IF p_scope=''organization'' THEN';
 IF position('Personal organization ownership cannot be transferred.' IN definition)=0 THEN
  IF position(old_text IN definition)=0 THEN RAISE EXCEPTION 'Ownership transfer source differs'; END IF;
  EXECUTE replace(definition,old_text,$replacement$IF p_scope='organization' THEN
  IF EXISTS(SELECT 1 FROM public.app_personal_organizations WHERE organization_id=p_resource) THEN
   RAISE check_violation USING message='Personal organization ownership cannot be transferred.';
  END IF;$replacement$);
 END IF;
END $$;

-- Organization removal counts direct Spaces as well as compatibility storage.
-- The retired "detach workspaces" action is no longer a valid destination.
DO $$ DECLARE definition text; old_text text; BEGIN
 -- These deployed optional dependencies are absent from the legacy allowlist.
 -- Empty tables for this inventory cannot cascade anything. If either contains
 -- records, retain the existing fail-closed guard until its cleanup is reviewed.
 definition:=pg_get_functiondef('public.findez_delete_inventory_contents(uuid,uuid,text)'::regprocedure);
 old_text:='IF ref.table_name NOT IN';
 IF position('Empty optional organization dependencies' IN definition)=0 THEN
  IF position(old_text IN definition)=0 THEN RAISE EXCEPTION 'Inventory deletion guard source differs'; END IF;
  EXECUTE replace(definition,old_text,$replacement$-- Empty optional organization dependencies
  IF ref.table_name IN ('commerce_connections','recognition_observations') AND ref.confdeltype='c' THEN
   EXECUTE format('SELECT EXISTS(SELECT 1 FROM public.%I WHERE inventory_id=$1)',ref.table_name) INTO linked USING p_inventory;
   IF NOT linked THEN CONTINUE; END IF;
  END IF;
  IF ref.table_name NOT IN$replacement$);
 END IF;
 definition:=pg_get_functiondef('public.findez_removal_preview(uuid,text,uuid)'::regprocedure);
 old_text:='SELECT array_agg(inventory_id) INTO inv_ids FROM public.app_inventories WHERE team_id IN(SELECT team_id FROM public.teams WHERE organization_id=p_id);';
 IF position(old_text IN definition)>0 THEN
  EXECUTE replace(definition,old_text,'SELECT array_agg(inventory_id) INTO inv_ids FROM public.app_inventories WHERE organization_id=p_id; can_move:=false;');
 ELSIF position('WHERE organization_id=p_id; can_move:=false;' IN definition)=0 THEN RAISE EXCEPTION 'Removal preview source differs'; END IF;
 definition:=pg_get_functiondef('public.findez_remove_resource(uuid,text,uuid,text,text,uuid)'::regprocedure);
 old_text:='IF p_kind=''organization'' THEN DELETE FROM public.app_organizations WHERE organization_id=p_id; END IF;';
 IF position(old_text IN definition)>0 THEN
  EXECUTE replace(definition,old_text,$replacement$IF p_kind='organization' THEN
   FOR inv IN SELECT * FROM public.app_inventories WHERE organization_id=p_id ORDER BY inventory_id FOR UPDATE LOOP
    PERFORM public.findez_delete_inventory_contents(p_actor,inv.inventory_id,inv.name);
    cleanup:=array_append(cleanup,inv.inventory_id);
   END LOOP;
   DELETE FROM public.app_organizations WHERE organization_id=p_id;
  END IF;$replacement$);
 ELSIF position('FROM public.app_inventories WHERE organization_id=p_id ORDER BY inventory_id' IN definition)=0 THEN RAISE EXCEPTION 'Removal action source differs'; END IF;
END $$;

-- Existing SECURITY DEFINER routines may be owned by postgres while a release
-- is installed by supabase_admin. Keep their internal calls working without
-- exposing the helpers or Personal mapping to authenticated clients.
GRANT SELECT ON public.app_personal_organizations TO postgres;
DROP POLICY IF EXISTS personal_mapping_internal ON public.app_personal_organizations;
CREATE POLICY personal_mapping_internal ON public.app_personal_organizations FOR SELECT TO postgres USING(true);
GRANT EXECUTE ON FUNCTION public.findez_inventory_role_before_087(uuid,uuid),
 public.findez_inventory_policy_before_087(uuid,boolean),
 public.findez_world_structure_before_087(uuid,text,uuid,text,jsonb),
 public.findez_ensure_personal_organization(uuid),
 public.findez_create_organization_space(uuid,uuid,text,jsonb),
 public.findez_private_personal_organization(uuid,uuid),
 public.findez_release_organization_assignments(uuid,uuid) TO postgres;

-- Abort the transaction if any existing enrollment or role was changed.
DO $$ BEGIN
 IF EXISTS(SELECT * FROM before_org_members EXCEPT SELECT * FROM public.app_organization_members)
 OR EXISTS(SELECT * FROM before_team_members EXCEPT SELECT * FROM public.team_memberships)
 OR EXISTS(SELECT * FROM before_inventory_members EXCEPT SELECT * FROM public.app_inventory_members)
 THEN RAISE EXCEPTION 'Existing membership changed; organisation migration aborted'; END IF;
END $$;
COMMIT;
