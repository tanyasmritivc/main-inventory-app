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
print(r"""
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
print("""
SELECT 1 / ((NOT EXISTS(SELECT 1 FROM public.items WHERE user_id=:'a'))::int) AS isolated;
RESET ROLE;
SELECT 1 / ((NOT has_function_privilege('anon','public.findez_install_demo_pack(text,text)','execute'))::int) AS signed_in_only;
ROLLBACK;
""")
