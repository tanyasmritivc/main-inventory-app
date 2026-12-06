-- Run inside a disposable organization-Spaces database with the alert migration applied.
DO $test$
DECLARE
 actor uuid:=gen_random_uuid(); org uuid:=gen_random_uuid(); cid uuid:=gen_random_uuid();
 aid uuid:=gen_random_uuid(); cancelled uuid:=gen_random_uuid(); sid uuid; servo uuid;
 plan jsonb; card jsonb; receipt jsonb; limits jsonb:=jsonb_build_object(actor,NULL);
BEGIN
 PERFORM set_config('request.jwt.claims','{"role":"service_role"}',true);
 INSERT INTO auth.users(id,email,email_confirmed_at) VALUES(actor,actor||'@example.invalid',now());
 INSERT INTO app_organizations(organization_id,name,owner_user_id) VALUES(org,'Synthetic shelf QA',actor);
 INSERT INTO app_organization_members(organization_id,user_id,role) VALUES(org,actor,'owner');
 INSERT INTO conversations(id,user_id,title,world_key) VALUES(cid,actor,'Synthetic shelf QA',org::text);
 plan:='{"hierarchy":"organization_spaces","inventories":[{"name":"Shelf 4","spaces":["Shelf 4"],"moves":[],"items":[{"name":"jumper wires","quantity":10,"category":"Other","location":"Shelf 4"},{"name":"servos","quantity":4,"category":"Other","location":"Shelf 4","low_stock_below":2},{"name":"Arduino","quantity":1,"category":"Other","location":"Shelf 4"}]}]}';
 card:=jsonb_build_object('id',aid,'world',org::text,'version',2,'status','pending','expires_at',now()+interval '30 minutes','plan',plan);
 INSERT INTO messages(id,conversation_id,role,content,answer_context) VALUES(gen_random_uuid(),cid,'assistant','Review',jsonb_build_object('world_actions',jsonb_build_array(card,card||jsonb_build_object('id',cancelled))));
 PERFORM findez_world_task_action(actor,org::text,cancelled,'cancel',limits,limits);
 IF EXISTS(SELECT FROM notification_stock_rules WHERE user_id=actor) THEN RAISE EXCEPTION 'Cancel wrote a rule'; END IF;
 receipt:=findez_world_task_action(actor,org::text,aid,'confirm',limits,limits);
 SELECT s.id INTO STRICT sid FROM spaces s JOIN app_inventories v USING(inventory_id) WHERE v.organization_id=org AND s.name='Shelf 4';
 SELECT item_id INTO STRICT servo FROM items WHERE space_id=sid AND name='servos' AND quantity=4;
 IF (SELECT count(*) FROM items WHERE space_id=sid)<>3 OR NOT EXISTS(SELECT FROM items WHERE space_id=sid AND name='jumper wires' AND quantity=10)
 OR NOT EXISTS(SELECT FROM items WHERE space_id=sid AND name='Arduino' AND quantity=1)
 OR (SELECT count(*) FROM notification_stock_rules WHERE user_id=actor)<>1
 OR NOT EXISTS(SELECT FROM notification_stock_rules WHERE user_id=actor AND item_id=servo AND threshold=1)
 THEN RAISE EXCEPTION 'Shelf contents or exclusive servo threshold incorrect'; END IF;
 UPDATE notification_stock_rules SET threshold=0 WHERE user_id=actor AND item_id=servo;
 IF receipt IS DISTINCT FROM findez_world_task_action(actor,org::text,aid,'confirm',limits,limits)
 OR (SELECT count(*) FROM items WHERE space_id=sid)<>3
 OR NOT EXISTS(SELECT FROM notification_stock_rules WHERE user_id=actor AND item_id=servo AND threshold=0)
 THEN RAISE EXCEPTION 'Confirmation replay altered stock or restored an obsolete rule'; END IF;
END $test$;
