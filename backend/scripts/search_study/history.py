"""Aggregate repeat requests and a representative read-only page plan on the API host."""

import sys
import json
from collections import Counter
from datetime import datetime
from pathlib import Path
import subprocess

src = Path(sys.argv[1])
d = json.loads(src.read_text())
cases = d["cases"]
prev = {}
retyped = Counter()
for c in sorted(cases, key=lambda c: c["at"]):
    if c["route"] != "direct":
        continue
    last = prev.get(c["scope"])
    prev[c["scope"]] = c
    if (
        last
        and (
            datetime.fromisoformat(c["at"]) - datetime.fromisoformat(last["at"])
        ).total_seconds()
        <= 60
    ):
        a, b = last["q"].lower(), c["q"].lower()
        retyped[
            (
                "repeat"
                if a == b
                else (
                    "prefix change"
                    if a.startswith(b) or b.startswith(a)
                    else "other change"
                )
            )
        ] += 1
query = """EXPLAIN (ANALYZE,BUFFERS,FORMAT JSON) SELECT * FROM items WHERE inventory_id =
 (SELECT inventory_id FROM activity_log WHERE event_type='search_items' AND inventory_id IS NOT NULL ORDER BY created_at DESC LIMIT 1)
 AND user_id=(SELECT user_id FROM activity_log WHERE event_type='search_items' AND inventory_id IS NOT NULL ORDER BY created_at DESC LIMIT 1)
 ORDER BY created_at DESC,item_id LIMIT 500"""
plan = json.loads(
    subprocess.check_output(
        ["docker", "exec", "supabase-db", "psql", "-XAt", "-U", "postgres", "-c", query]
    )
)[0]


def nodes(p):
    yield p.get("Node Type")
    for v in p.get("Plans", []):
        yield from nodes(v)


print(
    json.dumps(
        dict(
            transitions=retyped,
            scope_ms=[v["read_ms"] for v in d["snapshots"].values()],
            explain={
                "planning_ms": plan["Planning Time"],
                "execution_ms": plan["Execution Time"],
                "rows": plan["Plan"]["Actual Rows"],
                "nodes": list(nodes(plan["Plan"])),
                "shared_hits": plan["Plan"]["Shared Hit Blocks"],
            },
            date_max=max(c["at"] for c in cases),
            date_min=min(c["at"] for c in cases),
        )
    )
)
