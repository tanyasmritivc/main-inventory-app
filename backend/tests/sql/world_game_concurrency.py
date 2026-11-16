"""Concurrency probes exclusively for the restored, disposable World database.

Run on the QA host with FINDEZ_DISPOSABLE_SQL_TESTS=1 and the rules JSON path.
The caller recreates world_game_qa after this probe; no production connection exists.
"""
import json
import os
from pathlib import Path
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from uuid import uuid4


def sql(statement, check=True):
    result = subprocess.run([
        'docker', 'exec', '-i', 'findez-org-spaces-qa-20261115', 'psql',
        '-U', 'supabase_admin', '-d', 'world_game_qa', '-X', '-Atq',
        '-v', 'ON_ERROR_STOP=1', '-v', 'VERBOSITY=verbose',
    ], input=statement, capture_output=True, text=True, timeout=30)
    if check and result.returncode:
        raise RuntimeError(result.stderr)
    return result


def main():
    if os.environ.get('FINDEZ_DISPOSABLE_SQL_TESTS') != '1':
        raise SystemExit('Only run against the explicitly prepared disposable World database.')
    assert sql('SELECT current_database()').stdout.strip() == 'world_game_qa'
    cfg = json.dumps(json.loads(Path(sys.argv[1]).read_text())).replace("'", "''")
    actor, org, item, piece, share = (str(uuid4()) for _ in range(5))
    sql(f"""BEGIN;
    INSERT INTO auth.users(id,email,email_confirmed_at) VALUES('{actor}','{actor}@example.invalid',now());
    INSERT INTO app_organizations VALUES('{org}','World concurrency fixture','{actor}',now());
    INSERT INTO app_organization_members VALUES('{org}','{actor}','owner'); COMMIT;""")
    space = json.loads(sql(f"SELECT findez_create_organization_space('{actor}','{org}','World race lab',jsonb_build_object('{actor}',NULL))").stdout)
    sid, inv = space['id'], space['inventory_id']
    sql(f"""BEGIN; SELECT set_config('request.headers','{{"x-findez-actor":"{actor}"}}',true);
    INSERT INTO items(item_id,user_id,inventory_id,space_id,name,category,quantity,location)
    VALUES('{item}','{actor}','{inv}','{sid}','Race item','Other',7,'World race lab'); COMMIT;""")

    def together(statements):
        with ThreadPoolExecutor(max_workers=8) as pool:
            return list(pool.map(lambda s: sql(s, False), statements))

    scan = f"SELECT findez_world_award('{actor}','scan','{item}','{{}}','{cfg}')"
    results = together([scan] * 8)
    assert all(r.returncode == 0 for r in results), [r.stderr for r in results]
    assert sum(json.loads(r.stdout)['gained'] for r in results) == 10
    games = [f"SELECT findez_world_award('{actor}','game','{uuid4()}','{{\"game\":\"count\",\"right\":5}}','{cfg}')" for _ in range(12)]
    results = together(games)
    assert all(r.returncode == 0 for r in results), [r.stderr for r in results]
    assert sum(json.loads(r.stdout)['gained'] for r in results) == 300
    layout = json.dumps({'v': 2, 'floor': 0, 'pieces': [{'id': piece, 't': 'table', 'x': 0, 'z': 0}], 'places': {}})
    results = together([f"SELECT findez_world_save_layout('{actor}','{sid}',0,'{layout}','{cfg}')"] * 4)
    assert sum(r.returncode == 0 for r in results) == 1
    assert all(r.returncode == 0 or '40001' in r.stderr for r in results)
    results = together([f"SELECT findez_world_share('{actor}','{share}','{sid}','{uuid4().hex}',NULL)"] * 6)
    assert all(r.returncode == 0 for r in results), [r.stderr for r in results]
    assert len({json.loads(r.stdout)['token'] for r in results}) == 1
    count = sql(f"SELECT count(*) FROM items WHERE item_id='{item}' AND quantity=7 AND location='World race lab' AND space_id='{sid}'").stdout.strip()
    assert count == '1'
    editor = str(uuid4())
    sql(f"""INSERT INTO auth.users(id,email,email_confirmed_at) VALUES('{editor}','{editor}@example.invalid',now());
    INSERT INTO app_organization_members VALUES('{org}','{editor}','member');
    INSERT INTO app_inventory_members(inventory_id,user_id,role) VALUES('{inv}','{editor}','editor');""")
    attempts = [
        f"SELECT findez_world_save_layout('{editor}','{sid}',1,'{layout}','{cfg}')",
        f"SELECT findez_world_place('{editor}','{item}',NULL,NULL,NULL,NULL)",
        f"SELECT findez_world_area('{editor}','{sid}','{{\"id\":\"{uuid4()}\",\"name\":\"Denied area\",\"kind\":\"drawer\"}}')",
        f"SELECT findez_world_share('{editor}','{share}',NULL,NULL,'{{\"show_counts\":true}}')",
    ]
    for attempt in attempts:
        sql(f"UPDATE app_inventory_members SET role='editor' WHERE inventory_id='{inv}' AND user_id='{editor}'")
        label = 'world-revoke-' + uuid4().hex
        with ThreadPoolExecutor(max_workers=1) as pool:
            revocation = pool.submit(sql, f"""BEGIN; SET LOCAL application_name='{label}';
            SELECT 1 FROM app_organizations WHERE organization_id='{org}' FOR UPDATE;
            UPDATE app_inventory_members SET role='viewer' WHERE inventory_id='{inv}' AND user_id='{editor}';
            SELECT pg_sleep(1); COMMIT;""")
            for _ in range(100):
                if sql(f"SELECT count(*) FROM pg_stat_activity WHERE application_name='{label}' AND wait_event='PgSleep'").stdout.strip() == '1':
                    break
                time.sleep(.02)
            else:
                raise AssertionError('Revocation lock barrier not reached')
            result = sql(attempt, False)
            revocation.result()
        assert result.returncode != 0 and '42501' in result.stderr, result.stderr
    print(json.dumps({'passed': True, 'duplicate_scan_awards': 1,
                      'concurrent_game_xp': 300, 'layout_winners': 1, 'share_tokens': 1,
                      'concurrent_permission_revocations': len(attempts)}))


if __name__ == '__main__':
    main()
