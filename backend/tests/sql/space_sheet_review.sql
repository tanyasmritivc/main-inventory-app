\set ON_ERROR_STOP on
BEGIN;
DO $$
DECLARE actor uuid:=gen_random_uuid(); inv uuid; sp uuid:=gen_random_uuid(); sid uuid:=gen_random_uuid();
 saved uuid:=gen_random_uuid(); rows jsonb; witness jsonb; result jsonb; source jsonb;
BEGIN
 INSERT INTO auth.users(id,email) VALUES(actor,actor||'@connector.test');
 inv:=(public.findez_create_inventory(actor,NULL,'Sheet QA','workspace')->>'inventory_id')::uuid;
 INSERT INTO public.spaces(id,user_id,inventory_id,name) VALUES(sp,actor,inv,'Shelf');
 INSERT INTO public.items(item_id,user_id,inventory_id,space_id,name,category,quantity,location,notes)
 VALUES(saved,actor,inv,sp,'Bolt','Supplies',8,'Shelf','Hand counted');
 source:=jsonb_build_array(jsonb_build_object('index',0,'errors','[]'::jsonb,'item','{}'::jsonb),
   jsonb_build_object('index',1,'errors','[]'::jsonb,'item',jsonb_build_object('name','Nut','category','Parts','quantity',5,'space_id',sp,'location','Shelf')));
 INSERT INTO public.connector_import_sessions(id,actor_id,owner_id,inventory_id,location,filename,source_hash,kind,tables,revision,status,review,mapping)
 VALUES(sid,actor,actor,inv,'Shelf','count.csv','synthetic','inventory','[]',1,'review',source,jsonb_build_object('intent','update','space_id',sp));
 rows:=jsonb_build_array(jsonb_build_object('index',0,'status','update','item_id',saved,'before',jsonb_build_object('quantity',8),
    'patch',jsonb_build_object('quantity',0)),jsonb_build_object('index',1,'status','new'));
 witness:=jsonb_build_object(saved::text,jsonb_build_array(NULL,NULL,'Bolt'));
 BEGIN
  PERFORM public.findez_apply_space_sheet(gen_random_uuid(),sid,'a',rows,witness,NULL,'{}');
  RAISE EXCEPTION 'wrong actor accepted';
 EXCEPTION WHEN insufficient_privilege THEN NULL; END;
 BEGIN
  PERFORM public.findez_apply_space_sheet(actor,sid,'a',jsonb_set(rows,'{0,before,quantity}','9'),witness,NULL,'{}');
  RAISE EXCEPTION 'stale count accepted';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'PREVIEW_CHANGED' THEN RAISE; END IF; END;
 BEGIN
  PERFORM public.findez_apply_space_sheet(actor,sid,'a',rows,witness,1,'{}');
  RAISE EXCEPTION 'item limit ignored';
 EXCEPTION WHEN raise_exception THEN IF SQLERRM<>'CREATE_FAILED' THEN RAISE; END IF; END;
 IF (SELECT quantity FROM public.items WHERE item_id=saved)<>8 THEN RAISE EXCEPTION 'partial save'; END IF;
 result:=public.findez_apply_space_sheet(actor,sid,'a',rows,witness,NULL,'{}');
 IF result<> '{"added":1,"updated":1,"skipped":0,"unchanged":0,"digest":"a"}'::jsonb THEN RAISE EXCEPTION 'invalid receipt %',result; END IF;
 IF NOT EXISTS(SELECT FROM public.items WHERE item_id=saved AND quantity=0 AND notes='Hand counted') THEN RAISE EXCEPTION 'update failed'; END IF;
 UPDATE public.items SET quantity=6 WHERE item_id=saved;
 IF public.findez_apply_space_sheet(actor,sid,'a',rows,witness,NULL,'{}')<>result OR (SELECT count(*) FROM public.items WHERE inventory_id=inv)<>2 THEN RAISE EXCEPTION 'retry failed'; END IF;
 IF (SELECT quantity FROM public.items WHERE item_id=saved)<>6 THEN RAISE EXCEPTION 'retry overwrote edit'; END IF;
END $$;
ROLLBACK;
