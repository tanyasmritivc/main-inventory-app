"""Additional diagnostic queries on the real catalog; these are NOT user history."""

import json
import os
import re
import sys
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from time import perf_counter
from app.services import semantic_search as sem
from app.services.ai_service import parse_search_query_to_keywords
from app.services.discovery_search import ask_glm, discover
from benchmark import baseline, quality
from snapshot import save
import hashlib

PROBES = [
    (
        "calibration",
        "keep a spinning shaft moving smoothly",
        r"\bbearing\b",
        r"washer|spacer|mount|plate",
    ),
    (
        "calibration",
        "toothed wheel that engages a roller chain",
        r"\bsprocket\b",
        r"^$",
    ),
    ("calibration", "a flexible loop that drives a pulley", r"\bbelt\b", r"^$"),
    (
        "held-out",
        "support an axle so it rotates with less friction",
        r"\bbearing\b",
        r"washer|spacer|mount|plate",
    ),
    (
        "held-out",
        "linked metal loops to transmit power between toothed wheels",
        r"steel chain",
        r"^$",
    ),
    (
        "held-out",
        "a wheel with teeth that meshes with drive links",
        r"\bsprocket\b",
        r"^$",
    ),
    ("held-out", "secure a hub by squeezing it around a shaft", r"clamping hub", r"^$"),
    ("illustration", "little silver screws used for assembling things", None, None),
]


def main(src, out):
    data = json.loads(src.read_text())
    key = os.environ["QWEN_EMBEDDING_KEY"]
    snap = next(
        v
        for v in data["snapshots"].values()
        if any(r.get("part_number") == "PN-F305" for g in v["groups"] for r in g[0])
    )
    rows = [r for g in snap["groups"] for r in g[0]]
    docs = sorted({sem.document(r) for r in rows} - {""})
    for i in range(0, len(docs), 24):
        texts = docs[i : i + 24]
        sem._store(
            zip(
                [hashlib.sha256(t.encode()).digest() for t in texts],
                sem.vectors(texts, key, 30),
            )
        )
    traces = []
    sweep = []
    result = {"probes": traces, "sweep": sweep, "route_replays": []}
    for fold, q, include, exclude in PROBES:
        ref = {
            r["item_id"]
            for r in rows
            if include
            and re.search(include, r.get("name") or "", re.I)
            and not re.search(exclude, r.get("name") or "", re.I)
        }
        for threshold in (0.5, 0.54, 0.6):
            v = discover(q, rows, [], {}, "B", key, threshold)
            sweep.append(
                dict(
                    fold=fold,
                    q=q,
                    threshold=threshold,
                    hits=len(v.rows),
                    quality=quality([r["item_id"] for r in v.rows], ref),
                )
            )
        for arm in "ABCDEF":
            t = perf_counter()
            stats = Counter()
            token = sem.metrics.set(stats)
            try:
                r = (
                    baseline(q, rows, [], {}, "direct", key)
                    if arm == "A"
                    else discover(q, rows, [], {}, arm, key)
                )
            finally:
                sem.metrics.reset(token)
            traces.append(
                dict(
                    fold=fold,
                    q=q,
                    arm=arm,
                    ms=1000 * (perf_counter() - t),
                    quality=quality([v["item_id"] for v in r.rows], ref),
                    targets=len(ref),
                    hits=len(r.rows),
                    method=r.method,
                    glm=r.glm_calls,
                    errors=r.failures,
                    timeouts=r.timeouts,
                    stages=r.stages,
                    cache=dict(stats),
                    top=[v.get("part_number") for v in r.rows[:5]],
                )
            )
        save(out, result)
    # Measure the old direct parser vs the new raw-query shortcut separately from fixed-parse retrieval.
    for c in data["cases"]:
        if c["route"] != "direct":
            continue
        grp = data["snapshots"][c["scope"]]["groups"][0]
        rec = {"case": c["case"], "q": c["q"]}
        for a in ("A", "F"):
            start = perf_counter()
            if a == "A":
                parsed = parse_search_query_to_keywords(query=c["q"])
                after = perf_counter()
                eligible = [
                    r
                    for r in grp[0]
                    if all(
                        not parsed.get(k)
                        or str(r.get(k) or "").casefold() == str(parsed[k]).casefold()
                        for k in ("location", "category")
                    )
                ]
                run = baseline(
                    parsed.get("text") or c["q"],
                    eligible,
                    grp[1],
                    grp[2],
                    "direct",
                    key,
                    c["q"],
                )
            else:
                after = start
                run = discover(c["q"], *grp, "F", key)
            rec[a] = {
                "parser_ms": 1000 * (after - start),
                "service_ms": 1000 * (perf_counter() - start),
                "hits": len(run.rows),
            }
        result["route_replays"].append(rec)
        save(out, result)

    def probe(i):
        try:
            return ask_glm("Return the word bearing.", str(i)) == "bearing"
        except (ValueError, RuntimeError, KeyError):
            return False

    for n in (1, 2):
        t = perf_counter()
        with ThreadPoolExecutor(max_workers=n) as pool:
            replies = list(pool.map(probe, range(4)))
        result.setdefault("glm_throughput", {})[str(n)] = {
            "qps": 4 / (perf_counter() - t),
            "valid": sum(replies),
        }
    save(out, result)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
