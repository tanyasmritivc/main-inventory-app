#!/usr/bin/env bash
# Run on the self-hosted API VM after the demo migration. When ending the pilot,
# run with --disable before disabling PILOT_MODE on the API.
set -euo pipefail
case "${1:-}" in
  --disable) mode=off ;;
  '')
    pid=$(systemctl show findez -p MainPID --value)
    test "$pid" -gt 1
    mode=$(python3 - "$pid" <<'PY'
from pathlib import Path
import sys
env = Path(f"/proc/{int(sys.argv[1])}/environ").read_bytes().split(b"\0")
pilot = next((entry.partition(b"=")[2].lower() for entry in env if entry.startswith(b"PILOT_MODE=")), b"false")
print("on" if pilot in {b"true", b"1", b"on", b"yes"} else "off")
PY
)
    ;;
  *) exit 2 ;;
esac
policy="FindEZ demo standard limits"
if [[ "$mode" == on ]]; then policy="FindEZ demo pilot enabled"; fi
docker exec -i supabase-db psql -Xq -v ON_ERROR_STOP=1 -U postgres -d postgres <<SQL
COMMENT ON FUNCTION public.findez_install_demo_pack(text,text) IS '$policy';
SQL
echo "Demo pilot allowance: $mode"
