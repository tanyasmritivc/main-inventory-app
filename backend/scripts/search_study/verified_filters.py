"""Declaring a test predicate never changes an inventory. Inspect the actual candidate rows."""

import json
import sys
from pathlib import Path
from app.services.discovery_search import discover
from benchmark import baseline
from snapshot import save


def check(src, out):
    snap = json.loads(src.read_text())
    groups = next(
        v["groups"]
        for v in snap["snapshots"].values()
        if any(r.get("part_number") == "PN-F176" for g in v["groups"] for r in g[0])
    )
    rows = [r for g in groups for r in g[0]]
    cases = []
    for part in ("PN-F176", "PN-F205", "PN-F305"):
        target = next(r for r in rows if r.get("part_number") == part)
        for field in ("category", "location"):
            if not target.get(field):
                continue
            for value in (target[field], "__no_such_saved_value__"):
                eligible = [
                    r
                    for r in rows
                    if str(r.get(field) or "").casefold() == value.casefold()
                ]
                for arm in "ABCDE":
                    run = (
                        baseline(part, eligible, [], {}, "direct", None)
                        if arm == "A"
                        else discover(part, eligible, [], {}, arm, None)
                    )
                    cases.append(
                        dict(
                            arm=arm,
                            field=field,
                            allows_target=(value == target[field]),
                            returned=len(run.rows),
                            satisfies=all(r.get(field) == value for r in run.rows),
                            expected_presence=(
                                any(r["item_id"] == target["item_id"] for r in run.rows)
                                == (value == target[field])
                            ),
                        )
                    )
    save(out, cases)


if __name__ == "__main__":
    check(Path(sys.argv[1]), Path(sys.argv[2]))
