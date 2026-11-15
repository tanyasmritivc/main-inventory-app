"""Schema-only production rehearsal with synthetic records, never a live DB.

Run on the server with an explicitly isolated findez-intelligence-qa-* container.
Inputs are a schema-only dump, migration 086, and the feature-pause SQL.
Creates two new databases; refuses to overwrite any existing database.
"""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import time
import uuid
from concurrent.futures import ThreadPoolExecutor


def main():
    if os.environ.get('FINDEZ_DISPOSABLE_SQL_TESTS') != '1':
        raise SystemExit('Explicit disposable-test opt-in required')
    container, schema_file, migration_file, pause_file = sys.argv[1:]
    if not container.startswith('findez-intelligence-qa-'):
        raise SystemExit('Refusing a non-test container')
    info = json.loads(subprocess.check_output(['docker', 'inspect', container]))[0]
    assert info['HostConfig']['NetworkMode'] == 'none', 'Test container must have no network'
    stamp = uuid.uuid4().hex[:8]
    before, after = 'intelligence_before_' + stamp, 'intelligence_after_' + stamp
    checks = []
    print(json.dumps({'disposable_databases': [before, after]}), flush=True)

    def sql(statement, db=after, check=True):
        result = subprocess.run(['docker', 'exec', '-i', container, 'psql', '-X', '-Atq',
            '-U', 'postgres', '-d', db, '-v', 'ON_ERROR_STOP=1', '-v', 'VERBOSITY=verbose'],
            input=statement, text=True, capture_output=True, timeout=35)
        if check and result.returncode:
            raise AssertionError(result.stderr)
        return result

    def value(statement, db=after):
        return sql(statement, db).stdout.strip()

    def passed(label):
        checks.append(label)
        print('PASS: ' + label, flush=True)

    sql(f'CREATE DATABASE {before}', 'postgres')
    schema = Path(schema_file).read_text().replace('CREATE SCHEMA public;', '-- public already exists')
    schema = schema.replace('CREATE SCHEMA extensions;', 'CREATE SCHEMA extensions; '
        'CREATE EXTENSION pgcrypto WITH SCHEMA extensions; '
        'CREATE EXTENSION "uuid-ossp" WITH SCHEMA extensions;')
    sql(schema, before)
    owner, stranger, inv, other = [str(uuid.uuid4()) for _ in range(4)]
    first, second = [str(uuid.uuid4()) for _ in range(2)]
    sql(f"""
      INSERT INTO auth.users(id,email) VALUES('{owner}','rehearsal-owner@example.invalid'),
        ('{stranger}','rehearsal-other@example.invalid');
      INSERT INTO app_inventories(inventory_id,owner_user_id,name) VALUES
        ('{inv}','{owner}','Intelligence rehearsal'),('{other}','{stranger}','Other rehearsal');
      INSERT INTO items(item_id,user_id,inventory_id,name,category,quantity,location,image_url,
        import_data,reorder_enabled,reorder_threshold,reorder_quantity) VALUES
        ('{first}','{owner}','{inv}','Original asset','Electronics',1,'Shelf',
         'https://example.invalid/original.jpg','{{"fields":[]}}',false,NULL,NULL),
        ('{second}','{stranger}','{other}','Original supply','Supplies',3,'Bin',
         NULL,'{{"fields":[]}}',true,5,10);
    """, before)
    sql(f'CREATE DATABASE {after} TEMPLATE {before}', 'postgres')

    tables = json.loads(value("SELECT json_agg(n.nspname||'.'||c.relname ORDER BY 1) "
        "FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace "
        "WHERE n.nspname IN ('public','auth','storage') AND c.relkind='r'", before))

    def row_hashes(db):
        parts = [f"SELECT '{table}' AS name, md5(coalesce(string_agg(row::text,E'\\n' ORDER BY row::text),'')) AS hash "
            f"FROM (SELECT to_jsonb(t)-'inventory_role' AS row FROM {table} t) q" for table in tables]
        return json.loads(value("SELECT json_object_agg(name,hash) FROM (" + " UNION ALL ".join(parts) + ") hashes", db))

    funcs = """SELECT coalesce(json_object_agg(p.oid::regprocedure::text,
        json_build_object('definition',pg_get_functiondef(p.oid),'acl',p.proacl::text)), '{}')
        FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
        WHERE n.nspname IN ('public','auth','storage') AND p.prokind IN ('f','p')"""
    invariants = {
        'table_acl': "SELECT coalesce(json_object_agg(c.oid::regclass::text,json_build_array(c.relacl::text,c.relrowsecurity,c.relforcerowsecurity)),'{}') FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname IN ('public','auth','storage') AND c.relkind='r'",
        'policies': "SELECT coalesce(json_object_agg(schemaname||'.'||tablename||'.'||policyname,to_jsonb(p)),'{}') FROM pg_policies p WHERE schemaname IN ('public','auth','storage')",
        'triggers': "SELECT coalesce(json_object_agg(t.tgrelid::regclass::text||'.'||t.tgname,json_build_array(pg_get_triggerdef(t.oid),t.tgenabled)),'{}') FROM pg_trigger t JOIN pg_class c ON c.oid=t.tgrelid JOIN pg_namespace n ON n.oid=c.relnamespace WHERE NOT t.tgisinternal AND n.nspname IN ('public','auth','storage')",
        'constraints': "SELECT coalesce(json_object_agg(c.conrelid::regclass::text||'.'||c.conname,pg_get_constraintdef(c.oid)),'{}') FROM pg_constraint c JOIN pg_namespace n ON n.oid=c.connamespace WHERE c.conrelid<>0 AND n.nspname IN ('public','auth','storage')",
        'indexes': "SELECT coalesce(json_object_agg(schemaname||'.'||indexname,indexdef),'{}') FROM pg_indexes WHERE schemaname IN ('public','auth','storage')",
        'columns': "SELECT coalesce(json_object_agg(table_schema||'.'||table_name||'.'||column_name,to_jsonb(c)-'dtd_identifier'-'table_catalog'-'udt_catalog'-'domain_catalog'-'scope_catalog'-'collation_catalog'-'character_set_catalog'),'{}') FROM information_schema.columns c WHERE table_schema IN ('public','auth','storage')",
    }
    original_rows = row_hashes(before)
    original_funcs = json.loads(value(funcs, before))
    original_objects = {k: json.loads(value(q, before)) for k, q in invariants.items()}
    deletion = f"SELECT findez_delete_inventory_contents('{owner}','{inv}','Intelligence rehearsal')"
    baseline_delete = sql('BEGIN; ' + deletion + '; ROLLBACK;', before, check=False)
    assert baseline_delete.returncode and 'Unreviewed inventory dependency' in baseline_delete.stderr
    sql(Path(migration_file).read_text())
    passed('exact migration commits against fresh production schema with synthetic legacy rows')
    assert original_rows == row_hashes(after)
    assert value("SELECT bool_and(inventory_role='unclassified') FROM items") == 't'
    assert value('SELECT count(*) FROM app_item_enrichment') == '0'
    passed(f'all original row hashes unchanged across {len(tables)} tables; no historical backfill')
    new_funcs = json.loads(value(funcs))
    modified = [k for k in original_funcs if original_funcs[k] != new_funcs.get(k)]
    assert modified == ['findez_delete_inventory_contents(uuid,uuid,text)'], modified
    old = original_funcs[modified[0]]['definition']
    expected = old.replace("'personalization_notifications')", "'personalization_notifications','app_item_enrichment','app_inventory_intelligence_settings')")
    assert expected == new_funcs[modified[0]]['definition']
    assert original_funcs[modified[0]]['acl'] == new_funcs[modified[0]]['acl']
    for kind, query in invariants.items():
        actual = json.loads(value(query))
        assert all(actual.get(key) == val for key, val in original_objects[kind].items()), (kind, [key for key, val in original_objects[kind].items() if actual.get(key) != val])
    passed('all original columns, ACLs, RLS policies, constraints, indexes and triggers preserved')
    passed('only existing function change is two new deletion-allowlist entries; permissions preserved')
    current_delete = sql('BEGIN; ' + deletion + '; ROLLBACK;', check=False)
    assert current_delete.returncode and 'Unreviewed inventory dependency' in current_delete.stderr
    passed('pre-existing unknown-dependency deletion rejection remains fail-closed')

    for role in ('anon', 'authenticated'):
        assert value(f"SELECT has_table_privilege('{role}','app_item_enrichment','SELECT')") == 'f'
        assert value(f"SELECT has_function_privilege('{role}','findez_enrichment_decide(uuid,uuid,uuid[],text)','EXECUTE')") == 'f'
        assert value(f"SELECT has_function_privilege('{role}','findez_intelligence_config(uuid,uuid,text,jsonb)','EXECUTE')") == 'f'
    assert value("SELECT has_function_privilege('service_role','findez_enrichment_claim()','EXECUTE')") == 't'
    passed('new tables and mutation RPCs deny anon/authenticated; worker role has required access')

    def item_job():
        item = str(uuid.uuid4())
        sql(f"INSERT INTO items(item_id,user_id,inventory_id,name,category,quantity,location,import_data) "
            f"VALUES('{item}','{owner}','{inv}','Exact part {item}','Supplies',1,'Shelf','{{\"fields\":[]}}')")
        job = value(f"SELECT id FROM app_item_enrichment WHERE item_id='{item}' AND kind='image'")
        result = json.dumps({'image_url': 'https://example.invalid/proposed.jpg',
            'storage_path': owner + '/' + item + '.jpg', 'real_product_photo': True})
        sql(f"UPDATE app_item_enrichment SET status='ready',result='{result}' WHERE id='{job}'")
        return item, job

    def decide(job):
        return f"BEGIN; SET LOCAL ROLE service_role; SELECT findez_enrichment_decide('{owner}','{inv}',ARRAY['{job}'::uuid],'approve'); COMMIT;"

    item, job = item_job()
    with ThreadPoolExecutor(max_workers=2) as pool:
        replies = list(pool.map(lambda _: value(decide(job)), range(2)))
    assert all(json.loads(reply)['results'][0]['status'] == 'approved' for reply in replies)
    assert value(f"SELECT image_url FROM items WHERE item_id='{item}'") == 'https://example.invalid/proposed.jpg'
    passed('simultaneous approvals are idempotent')

    def race(mutation, operation):
        label = 'intelligence-race-' + uuid.uuid4().hex
        with ThreadPoolExecutor(max_workers=1) as pool:
            future = pool.submit(sql, f"BEGIN; SET LOCAL application_name='{label}'; {mutation}; SELECT pg_sleep(1); COMMIT;")
            for _ in range(70):
                if value(f"SELECT count(*) FROM pg_stat_activity WHERE application_name='{label}' AND wait_event='PgSleep'") == '1':
                    break
                time.sleep(.02)
            else:
                raise AssertionError('Race did not reach lock barrier')
            reply = sql(operation, check=False)
            future.result()
        return reply

    item, job = item_job()
    result = race(f"UPDATE items SET image_url='https://example.invalid/user.jpg' WHERE item_id='{item}'", decide(job))
    assert result.returncode == 0 and json.loads(result.stdout)['results'][0]['status'] == 'skipped'
    assert value(f"SELECT image_url FROM items WHERE item_id='{item}'") == 'https://example.invalid/user.jpg'
    passed('concurrent manual photo wins over queued approval')
    item, job = item_job()
    result = race(f"UPDATE items SET name='Changed identity' WHERE item_id='{item}'", decide(job))
    assert result.returncode == 0 and json.loads(result.stdout)['results'][0]['status'] == 'stale'
    assert value(f"SELECT image_url IS NULL FROM items WHERE item_id='{item}'") == 't'
    passed('concurrent identity edit invalidates stale approval')
    item, job = item_job()
    result = race(f"UPDATE items SET inventory_id='{other}' WHERE item_id='{item}'", decide(job))
    assert result.returncode == 0 and json.loads(result.stdout)['results'][0]['status'] == 'stale'
    assert value(f"SELECT image_url IS NULL FROM items WHERE item_id='{item}'") == 't'
    passed('concurrent inventory move cannot receive the old inventory suggestion')
    item, job = item_job()
    result = race(f"SELECT 1 FROM app_inventories WHERE inventory_id='{inv}' FOR UPDATE; "
        f"UPDATE app_inventories SET owner_user_id='{stranger}' WHERE inventory_id='{inv}'", decide(job))
    assert result.returncode and '42501' in result.stderr
    assert value(f"SELECT image_url IS NULL FROM items WHERE item_id='{item}'") == 't'
    sql(f"UPDATE app_inventories SET owner_user_id='{owner}' WHERE inventory_id='{inv}'")
    passed('concurrent authority loss denies approval after the authority lock')

    sql("UPDATE app_item_enrichment SET status='skipped' WHERE status IN ('queued','processing')")
    item_job(); item_job()
    with ThreadPoolExecutor(max_workers=2) as pool:
        claimed = list(pool.map(lambda _: json.loads(value('SELECT findez_enrichment_claim()')), range(2)))
    assert claimed[0]['id'] != claimed[1]['id']
    first_claim = claimed[0]
    sql(f"UPDATE app_item_enrichment SET lease_until=now()-interval '1 second' WHERE id='{first_claim['id']}'")
    new_claim = json.loads(value('SELECT findez_enrichment_claim()'))
    assert new_claim['id'] == first_claim['id'] and new_claim['lease_token'] != first_claim['lease_token']
    assert json.loads(value(f"SELECT findez_enrichment_finish('{first_claim['id']}','{first_claim['lease_token']}','ready','{{}}')"))['saved'] is False
    passed('workers claim distinct jobs; expired lease completion cannot overwrite a newer attempt')

    # Rollback deliberately retains suggestion/decision data and item changes.
    count = value('SELECT count(*) FROM app_item_enrichment')
    rows = value("SELECT md5(string_agg(to_jsonb(t)::text,E'\\n' ORDER BY item_id)) FROM items t")
    sql(Path(pause_file).read_text())
    sql(Path(pause_file).read_text())
    assert count == value('SELECT count(*) FROM app_item_enrichment')
    assert rows == value("SELECT md5(string_agg(to_jsonb(t)::text,E'\\n' ORDER BY item_id)) FROM items t")
    item = str(uuid.uuid4())
    sql(f"INSERT INTO items(item_id,user_id,inventory_id,name,category,quantity,location,import_data) "
        f"VALUES('{item}','{owner}','{inv}','After pause','Supplies',1,'Shelf','{{\"fields\":[]}}')")
    assert value(f"SELECT count(*) FROM app_item_enrichment WHERE item_id='{item}'") == '0'
    passed('repeatable pause rollback preserves all rows and prevents new enrichment jobs')
    report = {'passed': True, 'schema_sha256': hashlib.sha256(Path(schema_file).read_bytes()).hexdigest(),
        'migration_sha256': hashlib.sha256(Path(migration_file).read_bytes()).hexdigest(),
        'pause_sha256': hashlib.sha256(Path(pause_file).read_bytes()).hexdigest(),
        'databases': [before, after], 'checks': checks,
        'limitation': 'Schema-only production clone, synthetic records; no customer data or live providers.'}
    Path(migration_file).with_name('rehearsal-results.json').write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps(report), flush=True)


if __name__ == '__main__':
    main()
