import hashlib,json,subprocess,time
from pathlib import Path
root=Path('/home/ubuntu/findez-intelligence-release-20261115')
r=json.loads((root/'activation-receipt.json').read_text())
m=json.loads((root/'inventory-enrichment-source-manifest.json').read_text())
assert r['status']=='application_active_worker_pending_acceptance'
def output(args): return subprocess.check_output(args,text=True).strip()
for service in ('findez','findez-web','findez-enrichment'):
    assert output(['systemctl','is-active',service])=='active'
assert output(['systemctl','is-enabled','findez-enrichment'])=='enabled'
assert output(['systemctl','show','findez-enrichment','-p','NRestarts','--value'])=='0'
for row in m['files']:
    target=Path('/home/ubuntu/findez/backend')/row['path'].removeprefix('backend/') if row['path'].startswith('backend/') else root/'candidate'/row['path']
    assert hashlib.sha256(target.read_bytes()).hexdigest()==row['candidate_sha256']
changed={row['path'] for row in m['files']}
untouched=0
for name,sha in m['original_source_hashes'].items():
    if name in changed: continue
    target=Path('/home/ubuntu/findez/backend')/name.removeprefix('backend/') if name.startswith('backend/') else root/'candidate'/name
    assert hashlib.sha256(target.read_bytes()).hexdigest()==sha,name
    untouched+=1
journal=output(['journalctl','-u','findez-enrichment','--since','10 minutes ago','-o','json','--no-pager'])
messages=[json.loads(line).get('MESSAGE','') for line in journal.splitlines()]
assert not any('Enrichment queue unavailable' in message or 'Enable the worker only' in message or 'Enable inventory intelligence' in message for message in messages)
r.update(status='deployed',worker_started=True,worker_enabled=True,worker_restarts=0,
    worker_service_sha256=hashlib.sha256(Path('/etc/systemd/system/findez-enrichment.service').read_bytes()).hexdigest(),
    unchanged_source_files_verified=untouched,
    public_review_verification='Signed-in Chrome: selected inventory, loaded All caught up, review controls visible; no writes.',
    limitations=['External barcode photo provider is not configured; verified catalog matching is available.',
                 'No historical-item backfill; new imports and qualifying edits enqueue suggestions.',
                 'No native review UI binary released; review is on the web.'],
    finished_at_utc=time.strftime('%Y-%m-%dT%H:%M:%SZ',time.gmtime()))
(root/'activation-receipt.json').write_text(json.dumps(r,indent=2)+'\n')
print(json.dumps({'status':r['status'],'worker_enabled':True,'worker_restarts':0,'unchanged_source_files_verified':untouched,'public_review_verification':r['public_review_verification']}))
