"""Private frozen replay. Export only anonymous receipts, ranks, timings and labels."""

import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
import hashlib
import json
import math
import os
from pathlib import Path
import random
import re
import resource
import shutil
import subprocess
from time import perf_counter, process_time

from app.services import semantic_search as sem
from app.services.discovery_search import SearchRun, discover, codes, eligible_query
from app.services.item_search import compact, score_item
from app.services.personalization.scoring import rank_rows
from compare_recent_searches import glm
from snapshot import digest, save

ARMS = "ABCDEF"


def category(q):
    s = q.lower()
    if "continue" in s:
        return "Follow-up"
    if re.search(r"\b(box|shelf|garage)\b", s):
        return "Location"
    if re.search(r"\bm\d+\s", s):
        return "Dimensions"
    if s == "f" or s.isdigit() or sem.identifier(q):
        return "Code or typed prefix"
    if "gearsv" in s:
        return "Misspelling"
    if len(s.split()) >= 4:
        return "Natural language"
    return "Item words"


def baseline(q, rows, aliases, scores, route, key, raw=None):
    run = SearchRun()
    with run.measure("lexical"):
        run.rows = rank_rows(rows, q, aliases, scores)
        if raw and raw.casefold() != q.casefold():
            ids = {r["item_id"] for r in run.rows}
            run.rows.extend(
                r
                for r in rank_rows(rows, raw, aliases, scores)
                if r["item_id"] not in ids
            )
    if route == "ask" and not run.rows and q and not sem.identifier(q):
        with run.measure("semantic"):
            matches = sem.related(q, rows, key)
            run.rows = [r for _, r in matches]
            run.scores = {r["item_id"]: s for s, r in matches}
            run.method = "semantic"
    return run


def grades(c, rows):
    if c["case"] in {"8a004780e6b9116e09fd", "155073ac25082a8b10c8"}:
        return "Human", {
            r["item_id"]
            for r in rows
            if digest(r["item_id"]) == "ec7f29319456bbc6ea0a"
            and r.get("part_number") == "PN-F176"
        }
    if sem.identifier(c["q"]):
        exact = {
            r["item_id"]
            for r in rows
            if any(
                compact(code) in (compact(c["q"]), "pn" + compact(c["q"]))
                for code in codes(r)
                if code
            )
        }
        if exact:
            return "Catalog identifier", exact
    if c.get("clicked"):
        return "Implicit click", set(c["clicked"])
    if c["links"]:
        return "Prior reply link", set(c["links"])
    return "Unjudged", set()


def quality(ids, ref):
    vals = {}
    if not ref:
        return vals
    ranks = [i + 1 for i, v in enumerate(ids) if v in ref]
    vals["rr"] = 1 / min(ranks) if ranks else 0
    vals["relevant"] = int(bool(ranks))
    for k in (1, 5, 10):
        found = sum(r <= k for r in ranks)
        vals["r" + str(k)] = found / len(ref)
        vals["p" + str(k)] = found / k
        vals["ndcg" + str(k)] = sum(
            1 / math.log2(r + 1) for r in ranks if r <= k
        ) / sum(1 / math.log2(i + 2) for i in range(min(k, len(ref))))
    return vals


def main(snapshot, target):
    os.umask(0o077)
    data = json.loads(snapshot.read_text())
    key = os.environ["QWEN_EMBEDDING_KEY"]
    seed = 719
    rng = random.Random(seed)
    result = dict(
        snapshot_sha256=hashlib.sha256(snapshot.read_bytes()).hexdigest(),
        seed=seed,
        days=data["days"],
        excluded=len(data["excluded"]),
        rows=[],
        model="glm-5.3-flash-agent",
        embedding=sem.MODEL,
    )
    # Populate the identical document representation before measuring warm retrieval.
    documents = sorted(
        {
            sem.document(r)
            for v in data["snapshots"].values()
            for g in v["groups"]
            for r in g[0]
        }
        - {""}
    )
    start = perf_counter()
    for i in range(0, len(documents), 24):
        texts = documents[i : i + 24]
        sem._store(
            zip(
                [hashlib.sha256(t.encode()).digest() for t in texts],
                sem.vectors(texts, key, 30),
            )
        )
    result["index"] = {
        "documents": len(documents),
        "ms": 1000 * (perf_counter() - start),
        "batches": math.ceil(len(documents) / 24),
    }
    plan_file = snapshot.with_suffix(".plans.json")
    plans = json.loads(plan_file.read_text()) if plan_file.exists() else {}
    for c in data["cases"]:
        snap = data["snapshots"][c["scope"]]
        # Preserve per-inventory ranking in current Ask, with global semantic fallback.
        filt = c["filters"]
        groups = snap["groups"]
        selected = [
            [
                [
                    r
                    for r in g[0]
                    if all(
                        not filt.get(k)
                        or str(r.get(k) or "").casefold() == str(filt[k]).casefold()
                        for k in ("location", "category")
                    )
                ],
                g[1],
                g[2],
            ]
            for g in groups
        ]
        rows = [r for g in selected for r in g[0]]
        aliases = [a for g in selected for a in g[1]]
        scores = {k: v for g in selected for k, v in g[2].items()}
        q = c["q"]
        intent_ms = 0
        if c["route"] == "ask":
            start = perf_counter()
            phrase = (
                plans.get(c["case"])
                or glm(
                    "Extract one concise inventory lookup phrase. Preserve exact identifiers and sizes. Return only the search phrase.",
                    q,
                )[:200].strip()
                or q
            )
            intent_ms = 1000 * (perf_counter() - start) if c["case"] not in plans else 0
            plans[c["case"]] = phrase
            save(plan_file, plans)
        else:
            phrase = filt.get("text") or q
        # Equal query-cache conditions within each matched set. Report preparation separately.
        prep = 0.0
        if len(compact(phrase)) >= 3 and not sem.identifier(phrase):
            text = sem.INSTRUCTION + phrase.strip()[:500]
            h = hashlib.sha256(text.encode()).digest()
            if h not in sem._cache:
                start = perf_counter()
                sem._store([(h, sem.vectors([text], key, 15)[0])])
                prep = 1000 * (perf_counter() - start)
        label, ref = grades(c, rows)
        arms = list(ARMS)
        rng.shuffle(arms)
        for arm in arms:
            start = perf_counter()
            started_utc = datetime.now(timezone.utc).isoformat()
            cpu = process_time()
            stat = Counter()
            token = sem.metrics.set(stat)
            try:
                if arm == "A" or not eligible_query(phrase):
                    # Ids, filters and reference links are identical across treatments.
                    if c["route"] == "ask":
                        run = SearchRun()
                        with run.measure("lexical"):
                            for gr, al, sc in selected:
                                run.rows.extend(rank_rows(gr, phrase, al, sc)[:100])
                                if len(run.rows) >= 200:
                                    break
                        if not run.rows and not sem.identifier(phrase):
                            with run.measure("semantic"):
                                m = sem.related(phrase, rows, key)
                                run.rows = [r for _, r in m]
                                run.scores = {r["item_id"]: s for s, r in m}
                                run.method = "semantic"
                    else:
                        run = baseline(phrase, rows, aliases, scores, "direct", key, q)
                else:
                    run = discover(phrase, rows, aliases, scores, arm, key)
                    if c["route"] == "direct" and phrase.casefold() != q.casefold():
                        seen = {r["item_id"] for r in run.rows}
                        run.rows.extend(
                            r
                            for r in rank_rows(rows, q, aliases, scores)
                            if r["item_id"] not in seen
                        )
            finally:
                sem.metrics.reset(token)
            ms = 1000 * (perf_counter() - start)
            ids = [r["item_id"] for r in run.rows]
            entry = dict(
                case=c["case"],
                at=c["at"],
                route=c["route"],
                arm=arm,
                observed_utc=started_utc,
                category=category(q),
                phrase_key=digest(q.casefold().strip()),
                label=label,
                # Disclosure-reviewed inventory queries only. Other prompts export as categories.
                example=(
                    q
                    if q.casefold()
                    in {
                        "f205",
                        "f168",
                        "f20",
                        "f1",
                        "20",
                        "f",
                        "gears",
                        "where are my gearsv",
                        "plastic chain",
                        "washer black oxide",
                        "m4 25mm",
                        "m4 18mm flat head",
                        "what is in box 249",
                        "continue to f40",
                    }
                    else None
                ),
                live_hits=c["live_hits"],
                live_reply_ms=c["live_reply_ms"],
                method=run.method,
                hits=len(ids),
                ms=ms,
                cpu_ms=1000 * (process_time() - cpu),
                query_prep_ms=prep,
                shared_scope_ms=snap["read_ms"],
                shared_ask_planning_ms=intent_ms,
                stages=run.stages,
                glm=run.glm_calls,
                errors=run.failures,
                timeouts=run.timeouts,
                cache=dict(stat),
                filter_count=sum(bool(filt.get(k)) for k in ("location", "category")),
                rss_mib=resource.getrusage(resource.RUSAGE_SELF).ru_maxrss / 1024,
                candidates=[
                    {
                        "id": digest(r["item_id"]),
                        "reason": r.get("_match_basis", run.method),
                        "cosine": run.scores.get(r["item_id"]),
                        "base_word_score": score_item(r, phrase),
                    }
                    for r in run.rows[:10]
                ],
                references=sorted(digest(x) for x in ref),
                quality=quality(ids, ref),
            )
            result["rows"].append(entry)
        save(target, result)

    # Shared two-worker diagnostic; only embedding requests, separate from arm latency.
    def vector_probe(i):
        return len(
            sem.vectors([sem.INSTRUCTION + "inventory benchmark " + str(i)], key, 10)[0]
        )

    for n in (1, 2):
        start = perf_counter()
        with ThreadPoolExecutor(max_workers=n) as pool:
            assert list(pool.map(vector_probe, range(4))) == [4096] * 4
        result.setdefault("embedding_throughput", {})[str(n)] = 4 / (
            perf_counter() - start
        )
    if shutil.which("nvidia-smi"):
        gpu = subprocess.run(
            [
                "nvidia-smi",
                "--query-gpu=name,utilization.gpu,memory.used",
                "--format=csv,noheader",
            ],
            capture_output=True,
            text=True,
        )
        if gpu.returncode == 0:
            result["gpu_end_sample"] = gpu.stdout.strip()
    save(target, result)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("snapshot", type=Path)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    main(args.snapshot, args.output)
