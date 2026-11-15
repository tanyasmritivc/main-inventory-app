"""Read-only drift check. Repeat immediately before any approved activation."""
import hashlib
import json
from pathlib import Path
import sys

manifest = json.loads(Path(sys.argv[1]).read_text())
original = manifest['original_source_hashes']
changed = {row['path']: row for row in manifest['files']}
candidate_root = Path(manifest['candidate_web_root']).parent
roots = {'backend': Path(manifest['backend_root']), 'frontend': Path(manifest['previous_web_root'])}
errors = []


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None


for name, expected in original.items():
    part, relative = name.split('/', 1)
    if digest(roots[part] / relative) != expected:
        errors.append('Production changed: ' + name)
    wanted = changed[name]['candidate_sha256'] if name in changed else expected
    if digest(candidate_root / name) != wanted:
        errors.append('Candidate differs from reviewed source: ' + name)
for name, row in changed.items():
    part, relative = name.split('/', 1)
    if row['original_sha256'] is None and (roots[part] / relative).exists():
        errors.append('New feature path already exists on production: ' + name)
    if digest(candidate_root / name) != row['candidate_sha256']:
        errors.append('Candidate feature hash changed: ' + name)
for part, folder, suffix in [('backend', 'app', '.py'), ('frontend', 'src', None)]:
    for path in (roots[part] / folder).rglob('*'):
        if not path.is_file() or '__pycache__' in path.parts or (suffix and path.suffix != suffix):
            continue
        name = part + '/' + str(path.relative_to(roots[part]))
        if name not in original:
            errors.append('New production source absent from snapshot: ' + name)
print(json.dumps({'passed': not errors, 'original_files_checked': len(original),
                  'feature_files_checked': len(changed), 'errors': errors}, indent=2))
sys.exit(bool(errors))
