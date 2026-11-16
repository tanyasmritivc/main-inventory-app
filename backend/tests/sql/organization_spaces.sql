\set ON_ERROR_STOP on
-- Run only against an isolated restored database. The migration commits;
-- all fixture changes after the migration are rolled back.
CREATE TEMP TABLE enrollment_org AS SELECT * FROM app_organization_members;
CREATE TEMP TABLE enrollment_team AS SELECT * FROM team_memberships;
CREATE TEMP TABLE enrollment_inventory AS SELECT * FROM app_inventory_members;
CREATE TEMP TABLE saved_items AS SELECT * FROM items;
CREATE TEMP TABLE saved_spaces AS SELECT * FROM spaces;
CREATE TEMP TABLE saved_roles AS SELECT i.inventory_id,u.id actor,findez_inventory_role(i.inventory_id,u.id) role
 FROM app_inventories i CROSS JOIN auth.users u;
\i /tmp/087.sql
BEGIN;
DO $$ DECLARE owner_id uuid; member_id uuid; outsider uuid; org uuid:=gen_random_uuid(); inv uuid; result jsonb; denied boolean; cid uuid:=gen_random_uuid(); aid uuid:=gen_random_uuid(); setup_id uuid:=gen_random_uuid(); first_receipt jsonb;
BEGIN
 IF EXISTS(SELECT * FROM enrollment_org EXCEPT SELECT * FROM app_organization_members)
 OR EXISTS(SELECT * FROM enrollment_team EXCEPT SELECT * FROM team_memberships)
 OR EXISTS(SELECT * FROM enrollment_inventory EXCEPT SELECT * FROM app_inventory_members)
 THEN RAISE EXCEPTION 'Existing enrollment changed'; END IF;
 IF EXISTS((SELECT * FROM saved_items EXCEPT SELECT * FROM items) UNION ALL (SELECT * FROM items EXCEPT SELECT * FROM saved_items))
 OR EXISTS((SELECT * FROM saved_spaces EXCEPT SELECT * FROM spaces) UNION ALL (SELECT * FROM spaces EXCEPT SELECT * FROM saved_spaces))
 THEN RAISE EXCEPTION 'Item or Space data changed'; END IF;
 IF EXISTS(SELECT 1 FROM saved_roles WHERE role IS NOT NULL AND role IS DISTINCT FROM findez_inventory_role(inventory_id,actor))
 THEN RAISE EXCEPTION 'Existing permission lost or changed'; END IF;
 IF EXISTS(SELECT 1 FROM app_inventories i JOIN app_organization_members m USING(organization_id)
  WHERE findez_actor_active(m.user_id) AND findez_inventory_role(i.inventory_id,m.user_id) IS NULL)
 THEN RAISE EXCEPTION 'Organization member cannot view a Space'; END IF;
 SELECT id INTO owner_id FROM auth.users WHERE findez_actor_active(id) ORDER BY id LIMIT 1;
 SELECT id INTO member_id FROM auth.users WHERE findez_actor_active(id) ORDER BY id LIMIT 1 OFFSET 1;
 SELECT id INTO outsider FROM auth.users WHERE findez_actor_active(id) ORDER BY id LIMIT 1 OFFSET 2;
 INSERT INTO app_organizations VALUES(org,'QA organization spaces',owner_id,now());
 INSERT INTO app_organization_members VALUES(org,owner_id,'owner'),(org,member_id,'member');
 result:=findez_create_organization_space(owner_id,org,'QA Space',jsonb_build_object(owner_id,NULL));
 inv:=(result->>'inventory_id')::uuid;
 IF findez_inventory_role(inv,owner_id)<>'owner' OR findez_inventory_role(inv,member_id)<>'viewer'
 OR findez_inventory_role(inv,outsider) IS NOT NULL THEN RAISE EXCEPTION 'Role or organization boundary failed'; END IF;
 IF NOT findez_world_inventory_matches(member_id,org::text,inv)
 OR findez_world_inventory_matches(outsider,org::text,inv)
 OR findez_world_inventory_matches(member_id,'personal',inv) THEN RAISE EXCEPTION 'World isolation failed'; END IF;
 denied:=false;
 BEGIN PERFORM findez_create_organization_space(member_id,org,'No write',jsonb_build_object(owner_id,NULL));
 EXCEPTION WHEN insufficient_privilege THEN denied:=true; END;
 IF NOT denied THEN RAISE EXCEPTION 'Read-only member created a Space'; END IF;
 denied:=false;
 BEGIN PERFORM findez_create_organization_space(owner_id,org,'QA Space',jsonb_build_object(owner_id,NULL));
 EXCEPTION WHEN unique_violation THEN denied:=true; END;
 IF NOT denied THEN RAISE EXCEPTION 'Duplicate Space created'; END IF;
 denied:=false;
 BEGIN PERFORM findez_create_organization_space(owner_id,org,'Over quota',jsonb_build_object(owner_id,0));
 EXCEPTION WHEN check_violation THEN denied:=true; END;
 IF NOT denied THEN RAISE EXCEPTION 'Space quota bypassed'; END IF;

 -- A forged direct write is denied independently of UI visibility.
 PERFORM set_config('request.jwt.claims','{"role":"service_role"}',true);
 PERFORM set_config('request.headers',jsonb_build_object('x-findez-actor',member_id)::text,true);
 denied:=false;
 BEGIN UPDATE spaces SET name='Unauthorized' WHERE id=(result->>'id')::uuid;
 EXCEPTION WHEN insufficient_privilege THEN denied:=true; END;
 IF NOT denied THEN RAISE EXCEPTION 'Viewer bypassed database write guard'; END IF;
 PERFORM set_config('request.headers','{}',true);
 -- A single reviewed AI request creates a Space and its items atomically.
 INSERT INTO conversations(id,user_id,title,world_key) VALUES(cid,owner_id,'QA org spaces',org::text);
 INSERT INTO messages(id,conversation_id,role,content,answer_context) VALUES(gen_random_uuid(),cid,'assistant','Review',
  jsonb_build_object('world_actions',jsonb_build_array(jsonb_build_object('id',aid,'world',org::text,'version',2,'status','pending','expires_at',now()+interval '30 minutes',
   'plan',jsonb_build_object('hierarchy','organization_spaces','inventories',jsonb_build_array(jsonb_build_object('name','AI Space','spaces',jsonb_build_array('AI Space'),
   'items',jsonb_build_array(jsonb_build_object('name','QA Bolt','quantity',3,'location','AI Space','category','Other','notes','')),'moves','[]'::jsonb)))))));
 first_receipt:=findez_world_task_action(owner_id,org::text,aid,'confirm',jsonb_build_object(owner_id,NULL),jsonb_build_object(owner_id,NULL));
 IF first_receipt->>'status'<>'confirmed' OR NOT EXISTS(SELECT 1 FROM items WHERE inventory_id=inv AND name='QA Bolt' AND quantity=3) THEN RAISE EXCEPTION 'Composite Space/item creation failed'; END IF;
 IF findez_world_task_action(owner_id,org::text,aid,'confirm',jsonb_build_object(owner_id,NULL),jsonb_build_object(owner_id,NULL)) IS DISTINCT FROM first_receipt THEN RAISE EXCEPTION 'AI retry changed receipt'; END IF;
 IF (SELECT count(*) FROM items WHERE inventory_id=inv AND name='QA Bolt')<>1 THEN RAISE EXCEPTION 'AI retry duplicated item'; END IF;
 -- First-run setup also replays exactly once.
 first_receipt:=findez_setup_organization(owner_id,setup_id,'QA setup org','First Space',false,jsonb_build_object(owner_id,NULL));
 IF findez_setup_organization(owner_id,setup_id,'QA setup org','First Space',false,jsonb_build_object(owner_id,NULL)) IS DISTINCT FROM first_receipt THEN RAISE EXCEPTION 'Setup retry changed receipt'; END IF;
 DELETE FROM app_organization_members WHERE organization_id=org AND user_id=member_id;
 IF findez_inventory_role(inv,member_id) IS NOT NULL THEN RAISE EXCEPTION 'Revoked member retained access'; END IF;
 IF (findez_removal_preview(owner_id,'organization',org)->>'spaces')::int<>2 THEN RAISE EXCEPTION 'Organization removal missed direct Spaces'; END IF;
 IF (findez_removal_preview(owner_id,'organization',org)->>'can_move')::boolean THEN RAISE EXCEPTION 'Retired workspace detach offered'; END IF;
 -- Optional legacy connector records must still block unreviewed cascades.
 INSERT INTO commerce_connections(actor_id,inventory_id,provider,external_account,status)
 VALUES(owner_id,inv,'amazon_consumer','qa-organization-spaces','disconnected');
 denied:=false;
 BEGIN PERFORM findez_remove_resource(owner_id,'organization',org,'QA organization spaces','delete');
 EXCEPTION WHEN check_violation THEN
  IF SQLERRM<>'Unreviewed inventory dependency' THEN RAISE; END IF;
  denied:=true;
 END;
 IF NOT denied OR NOT EXISTS(SELECT 1 FROM spaces WHERE inventory_id=inv) OR NOT EXISTS(SELECT 1 FROM app_organizations WHERE organization_id=org)
 THEN RAISE EXCEPTION 'Dependency guard or atomic rollback failed'; END IF;
 DELETE FROM commerce_connections WHERE inventory_id=inv AND external_account='qa-organization-spaces';
 PERFORM findez_remove_resource(owner_id,'organization',org,'QA organization spaces','delete');
 IF EXISTS(SELECT 1 FROM app_inventories WHERE organization_id=org) OR EXISTS(SELECT 1 FROM spaces WHERE inventory_id=inv) THEN RAISE EXCEPTION 'Organization removal left orphan Spaces'; END IF;
 RAISE NOTICE 'PASS: all existing memberships, roles, items and Spaces preserved; organization view, cross-org isolation, write denial, duplicate protection, quota and revocation verified';
END $$;
DO $$ DECLARE a uuid:=gen_random_uuid(); b uuid:=gen_random_uuid(); personal uuid; org uuid; saved jsonb; sid uuid; inv uuid; denied boolean;
BEGIN
 PERFORM set_config('request.headers','{}',true);
 PERFORM set_config('request.jwt.claims','{"role":"service_role"}',true);
 INSERT INTO auth.users(id,email,email_confirmed_at) VALUES(a,a||'@example.invalid',now()),(b,b||'@example.invalid',now());
 personal:=findez_ensure_personal_organization(a);
 PERFORM findez_create_organization_space(a,personal,'Private Space',jsonb_build_object(a,NULL));
 IF findez_prepare_account_deletion(a)->>'ready'<>'true' THEN RAISE EXCEPTION 'Personal organization blocked account deletion'; END IF;
 INSERT INTO app_organization_members VALUES(personal,b,'member');
 IF findez_prepare_account_deletion(a)->>'code'<>'OWNERSHIP_REQUIRED' THEN RAISE EXCEPTION 'Shared Personal organization lost ownership protection'; END IF;
 denied:=false;
 BEGIN PERFORM findez_transfer_resource_owner(a,'organization',personal,b,'Personal');
 EXCEPTION WHEN check_violation THEN denied:=true; END;
 IF NOT denied THEN RAISE EXCEPTION 'Private history transferred to another account'; END IF;
 DELETE FROM app_organization_members WHERE organization_id=personal AND user_id=b;
 saved:=findez_manage_collaboration(a,'organization_create','{"name":"QA ownership continuity"}');
 org:=(saved->>'organization_id')::uuid;
 INSERT INTO app_organization_members VALUES(org,b,'member');
 saved:=findez_create_organization_space(a,org,'Shared Space',jsonb_build_object(a,NULL));
 sid:=(saved->>'id')::uuid; inv:=(saved->>'inventory_id')::uuid;
 IF NOT EXISTS(SELECT 1 FROM app_inventories WHERE inventory_id=inv AND team_id IS NOT NULL) THEN RAISE EXCEPTION 'Shared custody compatibility missing'; END IF;
 INSERT INTO items(user_id,inventory_id,space_id,name,category,quantity,location) VALUES(a,inv,sid,'Preserved shared item','Other',1,'Shared Space');
 PERFORM findez_transfer_resource_owner(a,'organization',org,b,'QA ownership continuity');
 -- Leaving/removing an organisation must not require hidden workspace controls.
 PERFORM findez_leave_organization(a,org,'QA ownership continuity');
 IF findez_inventory_role(inv,a) IS NOT NULL THEN RAISE EXCEPTION 'Former owner retained access after leaving'; END IF;
 INSERT INTO app_organization_members VALUES(org,a,'member');
 INSERT INTO team_memberships(team_id,user_id,role) SELECT team_id,a,'member' FROM app_inventories WHERE inventory_id=inv;
 PERFORM findez_manage_collaboration(b,'organization_member',jsonb_build_object('organization_id',org,'user_id',a,'role','none'));
 IF EXISTS(SELECT 1 FROM team_memberships m JOIN teams t USING(team_id) WHERE t.organization_id=org AND m.user_id=a)
 OR findez_inventory_role(inv,a) IS NOT NULL THEN RAISE EXCEPTION 'Organization removal retained hidden assignments'; END IF;
 IF findez_prepare_account_deletion(a)->>'ready'<>'true' THEN RAISE EXCEPTION 'Former owner cannot delete account'; END IF;
 DELETE FROM auth.users WHERE id=a;
 IF EXISTS(SELECT 1 FROM app_organizations WHERE organization_id=personal) OR EXISTS(SELECT 1 FROM app_personal_organizations WHERE user_id=a)
 THEN RAISE EXCEPTION 'Private organization left after identity deletion'; END IF;
 IF NOT EXISTS(SELECT 1 FROM spaces WHERE id=sid AND user_id=b)
 OR NOT EXISTS(SELECT 1 FROM items WHERE inventory_id=inv AND name='Preserved shared item')
 OR NOT EXISTS(SELECT 1 FROM app_inventories WHERE inventory_id=inv AND owner_user_id=b)
 THEN RAISE EXCEPTION 'Owner account deletion erased shared Space or items'; END IF;
 RAISE NOTICE 'PASS: private account deletion, shared ownership handoff and stable Space/item custody';
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
