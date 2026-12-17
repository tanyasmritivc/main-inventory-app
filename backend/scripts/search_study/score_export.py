"""Add lexical evidence scores to an archived export, using its original private snapshot."""

from pathlib import Path
import hashlib
import json
import sys
from app.services.item_search import score_item
from snapshot import digest, save


def add(snapshot, results):
    raw = snapshot.read_bytes()
    bench = json.loads(results.read_text())
    if hashlib.sha256(raw).hexdigest() != bench["snapshot_sha256"]:
        raise ValueError("Snapshot mismatch")
    data = json.loads(raw)
    cases = {r["case"]: r for r in data["cases"]}
    plans = json.loads(snapshot.with_suffix(".plans.json").read_text())
    cache = {}
    for r in bench["rows"]:
        c = cases[r["case"]]
        scope = c["scope"]
        if scope not in cache:
            cache[scope] = {
                digest(it["item_id"]): it
                for g in data["snapshots"][scope]["groups"]
                for it in g[0]
            }
        q = plans.get(c["case"]) or c["filters"].get("text") or c["q"]
        for candidate in r["candidates"]:
            candidate["base_word_score"] = score_item(cache[scope][candidate["id"]], q)
    save(results, bench)


if __name__ == "__main__":
    add(Path(sys.argv[1]), Path(sys.argv[2]))
