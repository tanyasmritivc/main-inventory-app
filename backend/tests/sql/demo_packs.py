"""Emit a rollback-only smoke test to pipe into psql on a FindEZ schema."""
import json
from pathlib import Path

root = Path(__file__).resolve().parents[2]
packs = json.loads((root / "app/services/demo_packs.json").read_text())
migration = (root / "supabase/migrations/20261204_demo_packs.sql").read_text()
# Test a candidate function (including privileges) without committing the migration.
print(r"\set ON_ERROR_STOP on")
print(migration.replace("CREATE FUNCTION public.findez_install_demo_pack",
                        "CREATE OR REPLACE FUNCTION public.findez_install_demo_pack").rsplit("COMMIT;", 1)[0])
lifecycle = (root / "supabase/migrations/20261204_demo_sample_lifecycle.sql").read_text()
print(lifecycle.removeprefix("BEGIN;").rsplit("COMMIT;", 1)[0])
print(r"""
SELECT count(*) AS legacy_spaces, coalesce(sum(cardinality(ids)),0) AS legacy_items FROM demo_backfill;
SELECT gen_random_uuid() a, gen_random_uuid() b \gset
INSERT INTO auth.users(id,email,aud,role,created_at,updated_at,email_confirmed_at)
 SELECT id,id::text||'@example.invalid','authenticated','authenticated',now(),now(),now()
 FROM unnest(ARRAY[:'a'::uuid,:'b'::uuid]) id;
SET LOCAL ROLE authenticated;
""")
for actor, pack, created in [("a", "bearings", 7), ("a", "bearings", 0),
                             ("a", "gears", 10), ("b", "bearings", 7)]:
    rows = json.dumps(packs[pack], separators=(",", ":"))
    print(rf"""
SELECT set_config('request.jwt.claims',jsonb_build_object('sub',:'{actor}','role','authenticated')::text,true) IS NOT NULL;
SELECT public.findez_install_demo_pack('{pack}',$rows${rows}$rows$) receipt \gset
SELECT 1 / (( (:'receipt'::jsonb->>'created')::int={created}
  AND (:'receipt'::jsonb->>'already_installed')::boolean={str(created == 0).lower()}
  AND (SELECT count(*) FROM public.items WHERE space_id=(:'receipt'::jsonb->>'space_id')::uuid
    AND user_id=:'{actor}' AND inventory_id=(:'receipt'::jsonb->>'inventory_id')::uuid)={len(packs[pack])}
  AND (SELECT count(*) FROM public.items WHERE space_id=(:'receipt'::jsonb->>'space_id')::uuid
    AND reorder_enabled AND reorder_threshold=2)=2
  )::int) AS valid_install;
""")
# Exercise the real write path immediately after the demo. Force the second pack
# past the free item allowance to check that even its new Space is rolled back.
gears = json.dumps(packs["gears"], separators=(",", ":"))
print(rf"""
RESET ROLE;
SELECT (:'receipt'::jsonb->>'inventory_id')::uuid AS inv, (:'receipt'::jsonb->>'space_id')::uuid AS sp \gset
SET LOCAL ROLE authenticated;
INSERT INTO public.items(user_id,inventory_id,space_id,location,name,category,quantity)
SELECT :'b',:'inv',:'sp','Bearings demo','QA personal part '||n,'Parts',1 FROM generate_series(1,16) n;
DO $guard$
BEGIN
  BEGIN
    PERFORM public.findez_install_demo_pack('gears',$rows${gears}$rows$);
    RAISE EXCEPTION 'Expected item quota to reject this install';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  IF EXISTS(SELECT 1 FROM public.spaces WHERE name='Gears demo' AND user_id=auth.uid())
    THEN RAISE EXCEPTION 'Failed installation left an empty Space'; END IF;
END $guard$;
""")
bearings = json.dumps(packs["bearings"], separators=(",", ":"))
print(rf"""
-- Use an account that already has a populated sample Space. Add the
-- user's own part in a separate Space, including a real reorder threshold.
RESET ROLE;
SELECT (:'receipt'::jsonb->>'space_id')::uuid AS first_sp \gset
SELECT organization_id org FROM public.app_inventories WHERE inventory_id=:'inv' \gset
SELECT public.findez_create_organization_space(:'b',:'org','My shelf',jsonb_build_object(:'b',3)) own \gset
SET LOCAL ROLE authenticated;
INSERT INTO public.items(user_id,inventory_id,space_id,location,name,category,quantity,reorder_enabled,reorder_threshold,reorder_quantity)
VALUES (:'b',:'inv',(:'own'::jsonb->>'id')::uuid,'My shelf','QA real caliper','Tools',5,true,2,1) RETURNING item_id real_id \gset
SELECT 1 / ((EXISTS(SELECT FROM public.items WHERE space_id=:'first_sp' AND name ILIKE '%30205%')
  AND EXISTS(SELECT FROM public.items WHERE space_id=(:'own'::jsonb->>'id')::uuid AND name ILIKE '%real caliper%')
  AND NOT EXISTS(SELECT FROM public.items WHERE space_id=(:'own'::jsonb->>'id')::uuid AND source_system='findez_demo_pack'))::int)
  AS both_spaces_searchable;
UPDATE public.items SET quantity=5 WHERE space_id=:'first_sp' AND source_system='findez_demo_pack';
UPDATE public.items SET quantity=0 WHERE space_id=:'first_sp' AND source_system='findez_demo_pack';
UPDATE public.items SET quantity=1 WHERE item_id=:'real_id';
RESET ROLE;
SELECT 1 / ((EXISTS(SELECT FROM public.app_reorder_requests WHERE item_id=:'real_id')
  AND NOT EXISTS(SELECT FROM public.app_reorder_requests r JOIN public.items i USING(item_id)
    WHERE i.space_id=:'first_sp' AND i.source_system='findez_demo_pack')
  AND NOT EXISTS(SELECT FROM public.personalization_notifications n JOIN public.items i ON n.entity_id=i.item_id
    WHERE i.space_id=:'first_sp' AND i.source_system='findez_demo_pack' AND n.category='low_stock')
  AND NOT EXISTS(SELECT FROM public.items i WHERE i.space_id=:'first_sp' AND i.source_system='findez_demo_pack'
    AND public.findez_notification_item_condition(:'b',to_jsonb(i)))
  AND EXISTS(SELECT FROM public.items i WHERE i.item_id=:'real_id' AND public.findez_notification_item_condition(:'b',to_jsonb(i)))
  AND EXISTS(SELECT FROM public.app_item_enrichment q JOIN public.items i USING(item_id)
    WHERE i.space_id=:'first_sp' AND i.source_system='findez_demo_pack'))::int) AS real_stock_and_sample_stock;
SELECT public.findez_remove_resource(:'b','space',:'first_sp','Bearings demo','delete',NULL)->>'deleted' removed \gset
SELECT 1 / ((:'removed'::boolean AND NOT EXISTS (SELECT FROM public.items WHERE space_id=:'first_sp'))::int) AS removed;
-- A personal Space can use the old demo name without being adopted or deleted.
SELECT public.findez_create_organization_space(:'b',:'org','Bearings demo',jsonb_build_object(:'b',3)) namesake \gset
SET LOCAL ROLE authenticated;
SELECT public.findez_install_demo_pack('bearings',$rows${bearings}$rows$) reopened \gset
SELECT 1 / (((:'reopened'::jsonb->>'created')::int=7 AND :'reopened'::jsonb->>'space'='Bearings demo 2'
  AND (:'reopened'::jsonb->>'space_id')::uuid<>:'first_sp'
  AND EXISTS(SELECT FROM public.items WHERE item_id=:'real_id' AND quantity=1 AND space_id=(:'own'::jsonb->>'id')::uuid)
  AND NOT EXISTS(SELECT FROM public.items WHERE space_id=(:'namesake'::jsonb->>'id')::uuid))::int) AS reopened_with_real_items_intact;
""")
print("""
SELECT 1 / ((NOT EXISTS(SELECT 1 FROM public.items WHERE user_id=:'a'))::int) AS isolated;
RESET ROLE;
SELECT 1 / ((NOT has_function_privilege('anon','public.findez_install_demo_pack(text,text)','execute'))::int) AS signed_in_only;
ROLLBACK;
""")
