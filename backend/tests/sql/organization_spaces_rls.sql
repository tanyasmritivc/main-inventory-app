\set ON_ERROR_STOP on
-- Isolated restored database only. No customer records are changed.
BEGIN;
CREATE TEMP TABLE org_space_rls_fixture(owner_id uuid,member_id uuid,outsider_id uuid,org uuid,space uuid,inventory uuid);
INSERT INTO org_space_rls_fixture(owner_id,member_id,outsider_id,org) VALUES(gen_random_uuid(),gen_random_uuid(),gen_random_uuid(),gen_random_uuid());
GRANT SELECT ON org_space_rls_fixture TO authenticated;
DO $$ DECLARE f record; saved jsonb; BEGIN
 SELECT * INTO f FROM org_space_rls_fixture;
 INSERT INTO auth.users(id,email,email_confirmed_at) SELECT uid,uid||'@example.invalid',now() FROM unnest(ARRAY[f.owner_id,f.member_id,f.outsider_id]) uid;
 INSERT INTO app_organizations VALUES(f.org,'QA direct member reads',f.owner_id,now());
 INSERT INTO app_organization_members VALUES(f.org,f.owner_id,'owner'),(f.org,f.member_id,'member');
 saved:=findez_create_organization_space(f.owner_id,f.org,'Direct read Space',jsonb_build_object(f.owner_id,NULL));
 UPDATE org_space_rls_fixture SET space=(saved->>'id')::uuid,inventory=(saved->>'inventory_id')::uuid;
 INSERT INTO items(user_id,inventory_id,space_id,name,category,quantity,location) VALUES(f.owner_id,(saved->>'inventory_id')::uuid,(saved->>'id')::uuid,'Direct read item','Other',1,'Direct read Space');
 PERFORM set_config('request.jwt.claims',jsonb_build_object('role','authenticated','sub',f.member_id)::text,true);
 PERFORM set_config('request.headers','{}',true);
END $$;
SET LOCAL ROLE authenticated;
DO $$ BEGIN
 IF (SELECT count(*) FROM spaces WHERE id=(SELECT space FROM org_space_rls_fixture))<>1 THEN RAISE EXCEPTION 'Member cannot read Space through RLS'; END IF;
 IF (SELECT count(*) FROM items WHERE space_id=(SELECT space FROM org_space_rls_fixture))<>1 THEN RAISE EXCEPTION 'Member cannot read Space items through RLS'; END IF;
END $$;
RESET ROLE;
DO $$ BEGIN PERFORM set_config('request.jwt.claims',jsonb_build_object('role','authenticated','sub',(SELECT outsider_id FROM org_space_rls_fixture))::text,true); END $$;
SET LOCAL ROLE authenticated;
DO $$ BEGIN
 IF EXISTS(SELECT 1 FROM spaces WHERE id=(SELECT space FROM org_space_rls_fixture)) OR EXISTS(SELECT 1 FROM items WHERE space_id=(SELECT space FROM org_space_rls_fixture)) THEN RAISE EXCEPTION 'Outsider bypassed RLS'; END IF;
 RAISE NOTICE 'PASS: real authenticated-role Space/item reads; outsider denied';
END $$;
RESET ROLE;
ROLLBACK;
