"""Guarded self-hosted activation of the explicitly approved migration/release.

Run on the existing server as root. No environment credentials are read/copied.
Worker installation/start is separate, after read-only public acceptance.
"""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time
import urllib.request
import urllib.error

ROOT = Path('/home/ubuntu/findez-intelligence-release-20261115')
APP = Path('/home/ubuntu/findez/backend')
MIGRATION = 'f882faa02a353ff5c2bc95ccb8561f58709df7feb4f564ae534014b5ed8be3bc'
PAUSE = '144d6901786012205ce8d79adb745d0cf6fca9ecc589316576895d03dcb7c16e'
SUFFIX = 'z' * 40 + '-inventory-intelligence.conf'
API_OVERRIDE = Path('/etc/systemd/system/findez.service.d') / SUFFIX
WEB_OVERRIDE = Path('/etc/systemd/system/findez-web.service.d') / SUFFIX
manifest = json.loads((ROOT / 'inventory-enrichment-source-manifest.json').read_text())
API_TEXT = '[Service]\nEnvironment=FINDEZ_INVENTORY_INTELLIGENCE_ENABLED=true\n'
WEB_TEXT = '[Service]\nWorkingDirectory=' + manifest['candidate_web_root'] + '\n'
receipt = {'migration_sha256': MIGRATION, 'status': 'preflight', 'worker_started': False,
    'rollback_directory': str(ROOT / 'rollback'),
    'overrides': [str(API_OVERRIDE), str(WEB_OVERRIDE)]}


def run(args, **kwargs):
    return subprocess.run(args, check=True, capture_output=True, **kwargs)


def save():
    (ROOT / 'activation-receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None


def effective(service, prop):
    return run(['systemctl', 'show', service, '-p', prop, '--value']).stdout.decode().strip()


def database_file(path, log):
    result = subprocess.run(['docker', 'exec', '-i', 'supabase-db', 'psql', '-X', '-U',
        'postgres', '-d', 'postgres', '-v', 'ON_ERROR_STOP=1'], input=path.read_bytes(), capture_output=True)
    (ROOT / log).write_bytes(result.stdout + result.stderr)
    if result.returncode:
        raise RuntimeError('Database command failed; see ' + log)


def health():
    for path in ('/health', '/health/db'):
        for attempt in range(20):
            try:
                with urllib.request.urlopen('http://127.0.0.1:8000' + path, timeout=5) as r:
                    assert r.status == 200 and json.load(r)['status'] == 'ok'
                break
            except Exception:
                if attempt == 19:
                    raise
                time.sleep(1)


def web_health():
    for url in ('http://127.0.0.1:3000/', 'https://www.findez.ai/'):
        for attempt in range(20):
            try:
                with urllib.request.urlopen(url, timeout=8) as r:
                    assert r.status == 200 and b'FindEZ' in r.read()
                break
            except Exception:
                if attempt == 19:
                    raise
                time.sleep(1)


def atomic_copy(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    temp = target.with_name(target.name + '.intelligence-tmp')
    shutil.copyfile(source, temp)
    os.chmod(temp, 0o644)
    owner = APP.stat()
    os.chown(temp, owner.st_uid, owner.st_gid)
    os.replace(temp, target)


def rollback():
    receipt['status'] = 'rolling_back'
    save()
    for path, expected in ((API_OVERRIDE, API_TEXT), (WEB_OVERRIDE, WEB_TEXT)):
        if path.exists():
            assert path.read_text() == expected, 'Override changed; manual review required'
            path.unlink()
    for row in manifest['files']:
        if not row['path'].startswith('backend/'):
            continue
        target = APP / row['path'].removeprefix('backend/')
        current = digest(target)
        if current == row['original_sha256']:
            continue
        assert current == row['candidate_sha256'], 'Backend changed; refusing overwrite: ' + row['path']
        if row['original_sha256'] is None:
            target.unlink()
        else:
            original = ROOT / 'rollback' / row['path']
            assert digest(original) == row['original_sha256']
            atomic_copy(original, target)
    if receipt.get('migration_applied'):
        database_file(ROOT / 'pause_inventory_intelligence.sql', 'rollback-database.log')
    run(['systemctl', 'daemon-reload'])
    run(['systemctl', 'restart', 'findez', 'findez-web'])
    health()
    web_health()
    receipt['status'] = 'rolled_back'
    save()


def main():
    assert sys.argv[1:] == ['--apply-approved-' + MIGRATION]
    assert os.geteuid() == 0
    resume = (ROOT / 'activation-receipt.json').exists()
    if resume:
        prior = json.loads((ROOT / 'activation-receipt.json').read_text())
        assert prior['status'] == 'rolled_back' and prior['migration_sha256'] == MIGRATION and prior['migration_applied']
        assert not (ROOT / 'activation-first-attempt.json').exists()
        shutil.copyfile(ROOT / 'activation-receipt.json', ROOT / 'activation-first-attempt.json')
        receipt['migration_applied'] = True
    assert digest(ROOT / '086_inventory_intelligence.sql') == MIGRATION
    assert digest(ROOT / 'pause_inventory_intelligence.sql') == PAUSE
    assert digest(ROOT / 'findez-intelligence-rollback-source.tgz') == 'c801e5a70093585ec312477ad79774524c44d61535dfdbd3c47c948d60742737'
    assert effective('findez', 'WorkingDirectory') == str(APP)
    assert effective('findez-web', 'WorkingDirectory') == manifest['previous_web_root']
    for override in (API_OVERRIDE, WEB_OVERRIDE):
        assert not override.exists()
        assert all(p.name < override.name for p in override.parent.glob('*.conf'))
    assert (Path(manifest['candidate_web_root']) / '.next/BUILD_ID').read_text().strip() == 'KeBLTtH7OHg1GD_bbZSQ-'
    assert shutil.disk_usage(ROOT).free > 300 * 1024 * 1024, 'Insufficient release headroom'
    probe = json.loads((ROOT / 'provider-probe.json').read_text())
    assert probe['provider_calls_succeeded'] and probe['classification']['suggestion_only']
    receipt['provider_probe'] = probe
    health()
    web_health()
    guard = run(['python3', str(ROOT / 'verify_inventory_intelligence_release.py'),
                 str(ROOT / 'inventory-enrichment-source-manifest.json')])
    receipt['source_preflight'] = json.loads(guard.stdout)
    dumped = run(['docker', 'exec', 'supabase-db', 'pg_dump', '-U', 'postgres', '-d', 'postgres',
        '--schema-only', '--no-owner', '--schema=public', '--schema=auth', '--schema=storage', '--schema=extensions']).stdout
    normalize = lambda b: re.sub(rb'^\\(?:un)?restrict .*$', b'', b, flags=re.M)
    if resume:
        query = (ROOT / 'schema-fingerprint.sql').read_bytes()
        expected = run(['docker','exec','-i','findez-intelligence-qa-20261115','psql','-X','-Atq','-U','postgres','-d','intelligence_after_dd91ec92','-v','ON_ERROR_STOP=1'],input=query).stdout
        actual = run(['docker','exec','-i','supabase-db','psql','-X','-Atq','-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1'],input=query).stdout
        assert json.loads(actual) == json.loads(expected), 'Retained migration differs from rehearsed paused schema'
        receipt['retained_migration_schema_verified'] = True
    else:
        assert normalize(dumped) == normalize((ROOT / 'production-schema-review.sql').read_bytes()), 'Production schema drift; rehearse again'
    schema_backup = ROOT / ('production-schema-at-resume.sql' if resume else 'production-schema-at-activation.sql')
    schema_backup.write_bytes(dumped)
    schema_backup.chmod(0o600)
    save()
    try:
        if resume:
            database_file(ROOT / 'resume_inventory_intelligence.sql', 'migration-resume.log')
        else:
            database_file(ROOT / '086_inventory_intelligence.sql', 'migration-apply.log')
        receipt['migration_applied'] = True
        receipt['status'] = 'migration_applied'
        save()
        # Verify sources once more immediately before copying reviewed backend files.
        run(['python3', str(ROOT / 'verify_inventory_intelligence_release.py'),
             str(ROOT / 'inventory-enrichment-source-manifest.json')])
        for row in manifest['files']:
            if row['path'].startswith('backend/'):
                atomic_copy(ROOT / 'candidate' / row['path'], APP / row['path'].removeprefix('backend/'))
        API_OVERRIDE.write_text(API_TEXT)
        run(['systemctl', 'daemon-reload'])
        run(['systemctl', 'restart', 'findez'])
        health()
        try:
            urllib.request.urlopen('http://127.0.0.1:8000/inventories/00000000-0000-0000-0000-000000000000/enrichment', timeout=10)
            raise AssertionError('Anonymous enrichment request must be denied')
        except urllib.error.HTTPError as error:
            assert error.code == 401, 'Enrichment route must exist and require authentication'
        receipt['anonymous_enrichment_access'] = 401
        WEB_OVERRIDE.write_text(WEB_TEXT)
        run(['systemctl', 'daemon-reload'])
        assert effective('findez-web', 'WorkingDirectory') == manifest['candidate_web_root']
        run(['systemctl', 'restart', 'findez-web'])
        web_health()
        receipt['deployed_backend_hashes'] = {}
        for row in manifest['files']:
            if row['path'].startswith('backend/'):
                actual = digest(APP / row['path'].removeprefix('backend/'))
                assert actual == row['candidate_sha256']
                receipt['deployed_backend_hashes'][row['path']] = actual
        receipt['status'] = 'application_active_worker_pending_acceptance'
        receipt['api_health'] = 'ok'
        receipt['database_health'] = 'ok'
        receipt['public_homepage'] = 200
        receipt['web_build_id'] = 'KeBLTtH7OHg1GD_bbZSQ-'
        receipt['activated_at_utc'] = time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())
        save()
    except Exception as error:
        receipt['failure'] = str(error)
        save()
        if receipt.get('migration_applied'):
            rollback()
        raise
    print(json.dumps(receipt, indent=2))


if __name__ == '__main__':
    main()
