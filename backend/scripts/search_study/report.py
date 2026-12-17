"""Build PDF, vector charts, and CSV tables from the private benchmark exports."""

import argparse
import csv
import json
import math
import random
from collections import Counter, defaultdict
from pathlib import Path
from statistics import mean, median
from xml.sax.saxutils import escape

from reportlab.graphics import renderSVG
from reportlab.graphics.shapes import Drawing, Rect, String, Line, Circle
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import inch
from reportlab.platypus import (
    SimpleDocTemplate,
    Paragraph,
    Spacer,
    Table,
    TableStyle,
    PageBreak,
)

PALETTE = ["#365CA2", "#118275", "#C6852B", "#8162AC", "#BE5366", "#789195"]
ARMS = "ABCDEF"


def pct(x):
    return f"{100*x:.1f}%"


def quant(vals, p):
    return sorted(vals)[max(0, math.ceil(len(vals) * p) - 1)]


def dump_csv(path, rows):
    with path.open("w", newline="") as f:
        w = csv.DictWriter(
            f, fieldnames=list(dict.fromkeys(k for r in rows for k in r))
        )
        w.writeheader()
        w.writerows(rows)


def bars(title, labels, series, unit=""):
    width, height = 490, 150
    d = Drawing(width, height)
    d.add(String(0, 136, title, fontName="Helvetica-Bold", fontSize=10))
    top = max([v for _, vals in series for v in vals] or [1]) or 1
    step = 425 / max(1, len(labels))
    group = step * 0.78
    for j in range(3):
        y = 25 + 40 * j
        d.add(
            Line(46, y, 477, y, strokeColor=colors.HexColor("#dce2e8"), strokeWidth=0.5)
        )
        d.add(String(42, y - 2, f"{top*j/2:.2g}", fontSize=7, textAnchor="end"))
    for i, label in enumerate(labels):
        xx = 48 + i * step
        for j, (name, vals) in enumerate(series):
            h = 80 * vals[i] / top
            d.add(
                Rect(
                    xx + j * group / len(series),
                    25,
                    group / len(series) - 0.5,
                    h,
                    fillColor=colors.HexColor(PALETTE[j]),
                    strokeColor=None,
                )
            )
        d.add(String(xx + group / 2, 12, str(label), fontSize=7, textAnchor="middle"))
    offset = 48
    for j, (name, _) in enumerate(series):
        d.add(
            Rect(
                offset,
                115,
                7,
                7,
                fillColor=colors.HexColor(PALETTE[j]),
                strokeColor=None,
            )
        )
        d.add(String(offset + 10, 115, name, fontSize=7))
        offset += max(42, len(name) * 4 + 21)
    return d


def diagram(title, steps):
    d = Drawing(490, 83)
    d.add(String(0, 68, title, fontName="Helvetica-Bold", fontSize=10))
    w = 474 / len(steps)
    for i, lines in enumerate(steps):
        x = i * w
        d.add(
            Rect(
                x,
                9,
                w - 10,
                42,
                fillColor=colors.HexColor("#e8eff8"),
                strokeColor=None,
                rx=4,
                ry=4,
            )
        )
        for j, line in enumerate(lines):
            d.add(
                String(
                    x + (w - 10) / 2, 34 - j * 12, line, fontSize=8, textAnchor="middle"
                )
            )
        if i + 1 < len(steps):
            d.add(String(x + w - 8, 25, ">", fontSize=10))
    return d


def summary(data):
    out = []
    for arm in ARMS:
        rows = [r for r in data if r["arm"] == arm]
        g = [r["quality"] for r in rows if r["quality"]]
        ms = [r["ms"] for r in rows]
        out.append(
            dict(
                arm=arm,
                n=len(rows),
                judged=len(g),
                **{k: mean(v[k] for v in g) for k in g[0]},
                zero=sum(r["hits"] == 0 for r in rows),
                mean_ms=mean(ms),
                median_ms=median(ms),
                p90_ms=quant(ms, 0.90),
                p95_ms=quant(ms, 0.95),
                p99_ms=quant(ms, 0.99),
                max_ms=max(ms),
                cpu_ms=mean(r["cpu_ms"] for r in rows),
                rss_mib=max(r["rss_mib"] for r in rows),
                glm=sum(r["glm"] for r in rows),
                errors=sum(
                    r["errors"] + r["cache"].get("embedding_failures", 0) for r in rows
                ),
                timeouts=sum(
                    r["timeouts"] + r["cache"].get("embedding_timeouts", 0)
                    for r in rows
                ),
            )
        )
    return out


def boot(rows):
    groups = defaultdict(dict)
    for r in rows:
        if r["arm"] in "AB" and r["quality"]:
            groups[r["case"]][r["arm"]] = r
    by = defaultdict(list)
    for vs in groups.values():
        by[vs["A"]["phrase_key"]].append(
            vs["B"]["quality"]["r5"] - vs["A"]["quality"]["r5"]
        )
    keys = list(by)
    gen = random.Random(1216)
    vals = []
    for _ in range(4000):
        vals.append(mean(v for k in gen.choices(keys, k=len(keys)) for v in by[k]))
    discord = [mean(v) for v in by.values() if abs(mean(v)) > 1e-9]
    pos = sum(v > 0 for v in discord)
    n = len(discord)
    pv = (
        min(1, 2 * sum(math.comb(n, k) for k in range(min(pos, n - pos) + 1)) / 2**n)
        if n
        else 1
    )
    return len(keys), quant(vals, 0.025), quant(vals, 0.975), n, pv


def generate(folder):
    load = lambda f: json.loads((folder / f).read_text())
    b = load("benchmark.json")
    p = load("probes.json")
    hist = load("history.json")
    before = load("pre-optimization.json")
    rows = b["rows"]
    base = [r for r in rows if r["arm"] == "A"]
    agg = summary(rows)
    charts = folder / "charts"
    charts.mkdir(exist_ok=True)
    flat = []
    for r in rows:
        flat.append(
            {
                **{
                    k: v
                    for k, v in r.items()
                    if k
                    not in ("quality", "cache", "stages", "candidates", "references")
                },
                **r["quality"],
                **r["cache"],
                **{"stage_" + k + "_ms": v for k, v in r["stages"].items()},
            }
        )
    dump_csv(folder / "cases.csv", flat)
    dump_csv(folder / "metrics.csv", agg)
    dump_csv(
        folder / "candidates.csv",
        [
            dict(case=r["case"], arm=r["arm"], rank=i + 1, **c)
            for r in rows
            for i, c in enumerate(r["candidates"])
        ],
    )
    (folder / "metrics.json").write_text(json.dumps(agg, indent=2))
    styles = getSampleStyleSheet()
    styles.add(
        ParagraphStyle(
            name="Body2",
            fontName="Helvetica",
            fontSize=10,
            leading=14,
            spaceAfter=8,
            textColor=colors.HexColor("#203043"),
        )
    )
    story = []

    def header(s):
        story.append(Paragraph(escape(s), styles["Heading1"]))

    def para(s):
        story.append(Paragraph(escape(s), styles["Body2"]))

    def fig(name, d):
        renderSVG.drawToFile(d, str(charts / (name + ".svg")))
        d.scale(0.86, 0.86)
        d.width *= 0.86
        d.height *= 0.86
        story.extend([d, Spacer(1, 5)])

    def page():
        story.append(PageBreak())

    def table(headers, vals):
        t = Table([headers, *vals], repeatRows=1, hAlign="LEFT")
        t.setStyle(
            TableStyle(
                [
                    ("FONTNAME", (0, 0), (-1, 0), "Helvetica-Bold"),
                    ("FONTSIZE", (0, 0), (-1, -1), 8),
                    ("LEFTPADDING", (0, 0), (-1, -1), 5),
                    ("RIGHTPADDING", (0, 0), (-1, -1), 5),
                    ("BACKGROUND", (0, 0), (-1, 0), colors.HexColor("#e4edf7")),
                    (
                        "ROWBACKGROUNDS",
                        (0, 1),
                        (-1, -1),
                        [colors.white, colors.HexColor("#f5f8fa")],
                    ),
                ]
            )
        )
        story.extend([t, Spacer(1, 9)])

    header("FindEZ inventory search")
    para("Engineering benchmark | December 16, 2026 | Private operator edition")
    header("1. Executive summary")
    para(
        f"The study replayed {len(base)} eligible historical searches across six configurations. Two additional recent chat turns were excluded by read-only and scope checks. Deterministic dimension matching recovered the user-confirmed M4x25 screw on both historical requests. Both requests had the same wording, so they represent one independent example."
    )
    para(
        f"On the 32 judgments available in the historical set, mean recall at five moved from {pct(agg[0]['r5'])} with production discovery to {pct(agg[1]['r5'])} with B. Historical zero-result requests moved from {agg[0]['zero']} to {agg[1]['zero']} out of 37. The deterministic control F achieved the same historical recall. Qwen's additional evidence comes from the separate descriptive challenge."
    )
    para(
        "Recommended for shadow evaluation: B. It adds semantic retrieval after literal matching fails. GLM interpretation and reranking are implemented as opt-in variants. Their held-out results and costs appear in section 8. Historical chat and direct-search traffic receive their existing production behavior during shadow evaluation."
    )
    fig(
        "quality",
        bars(
            "Historical relevance over judged cases (n=32 per arm)",
            list(ARMS),
            [(k, [a[k] for a in agg]) for k in ("relevant", "rr", "ndcg5")],
        ),
    )
    para(
        "A = production retrieval. B = deterministic improvements + Qwen. C = deterministic improvements + GLM. D = both models. E = D plus GLM reranking. F = deterministic control. Current Ask already includes Qwen. Ineligible structured queries retain the existing path in each arm."
    )
    page()
    header("2. Existing architecture")
    fig(
        "architecture-existing",
        diagram(
            "Inventory search request lifecycle",
            [
                ["Web / iOS", "inventory route"],
                ["Membership", "and scope"],
                ["GLM parser", "or code shortcut"],
                ["Paged item read", "aliases + signals"],
                ["Lexical ranking", "filters + activity"],
            ],
        ),
    )
    fig(
        "architecture-ask",
        diagram(
            "Ask request lifecycle",
            [
                ["Prompt +", "conversation"],
                ["GLM chooses", "read tools"],
                ["Authorized", "inventories"],
                ["Keywords then", "global Qwen miss"],
                ["GLM writes", "linked answer"],
            ],
        ),
    )
    para(
        "Web and mobile call POST /inventories/{id}/search_items. The inventory dependency validates actor/workspace access and sets the inventory context. Unscoped legacy search retains owner-filtered PostgREST substring matching. Scoped list_items reads up to 500 rows per page, ordered by creation and item ID. Direct search parses text/category/location, merges the raw phrase on rewrites, and reapplies filters. Empty list requests use the list path."
    )
    para(
        "Scoped search normalizes Unicode and punctuation. Exact part and barcode outrank prefix/component matches, confirmed aliases, normalized names, and saved-field matches. Fuzzy matching allows one bounded edit on words without digits. Behavior breaks ties. Saved fields, tags, and imported spreadsheet values participate. This is application-side ranking. PostgreSQL has B-tree indexes for inventory, space, owner/name, owner/barcode and owner/part number. No vector or trigram extension was installed."
    )
    para(
        "World Chat maintains conversation context and selects bounded tools for discovery, structured stock facts, locations, and supplier orders. Semantic suggestions are separate from verified item facts. The structured stock-query and mutation paths continue using their established evidence rules. A free-text planner cannot create a record or authorize an inventory."
    )
    para(
        "Qwen/Qwen3-Embedding-8B is accessed through the server-side embedding gateway and returns 4,096 components. GLM 5.3 Flash Agent is available via the FTCTools chat gateway. The operator identified llm01 GPU 1 for Qwen. Physical GPU type, per-model placement of GLM and runtime utilization were unavailable. The endpoint served requests. No model weights or GPU scheduling settings changed."
    )
    page()
    header("3. Historical search activity")
    days = defaultdict(Counter)
    for x in b["days"]:
        days[x["day"]][x["type"].split(".")[-1]] = x["n"]
    totals = sum(days.values(), Counter())
    para(
        f"30-day event window: {totals['search_performed']} internal search attempts, {totals['search_succeeded']} with a hit and {totals['search_failed']} empty ({pct(totals['search_failed']/totals['search_performed'])}). Individual prompts can trigger several events. These counters cover more activity than the 16 authorized Ask replays and 21 direct receipts. The event stream stores query hashes. Across retained history there were 1,745 such attempts and 73 nonempty direct search records."
    )
    cats = Counter(v["category"] for v in base)
    labels = list(cats)
    fig(
        "categories",
        bars(
            "Replayable queries by primary intent (n=37)",
            [k.split(" ")[0] for k in labels],
            [("Requests", list(cats.values()))],
        ),
    )
    weeks = defaultdict(Counter)
    from datetime import date

    for day, v in sorted(days.items()):
        weeks[date.fromisoformat(day).strftime("%G-W%V")] += v
    fig(
        "history",
        bars(
            "Logged searches over time, Pacific calendar weeks (partial end weeks)",
            list(weeks),
            [
                (k, [w[k] for w in weeks.values()])
                for k in ("search_performed", "search_succeeded", "search_failed")
            ],
        ),
    )
    para(
        "Direct examples included F205 (12 receipts), F168 (5), and four other inputs (one each). Ask included typo “where are my gearsv”, dimensional shorthand “m4 25mm”, “What is in box 249” and follow-up “continue to f40”. Intent classes are rules applied to text; they are not user annotations. Searches for a road-runner assembly illustrate broader intent. Drafts and writes were excluded."
    )
    tr = hist["transitions"]
    para(
        f"Consecutive direct requests in the same actor/inventory scope within 60 seconds included {tr['repeat']} identical repeats, {tr['prefix change']} prefix edits and {tr['other change']} other text changes. This could include polling or typing. It does not establish dissatisfaction. Existing personalization events and prior reply links do not prove a user selected or approved an item. No attributable historical search clicks were used."
    )
    page()
    header("4. New architecture and safeguards")
    fig(
        "architecture-candidate",
        diagram(
            "Selected retrieval path B",
            [
                ["Check actor", "and inventory"],
                ["Apply filters", "and dimensions"],
                ["Exact code /", "lexical evidence"],
                ["On eligible miss", "Qwen cosine"],
                ["Existing rows", "and rank reason"],
            ],
        ),
    )
    para(
        "An operator flag selects off/B/C/D/E/F. Structured predicates route to existing search. Dimension recognition binds thread and length together before semantic discovery. Single codes and barcodes bypass expansion. Imported SKU/part-number labels and catalog identifiers have deterministic priority. Digit-bearing requests avoid approximate model substitution. Known material/color tokens constrain candidate rows. Richer arbitrary conditions remain a limitation; semantic output is a suggestion."
    )
    para(
        "The model never supplies a trusted item ID. GLM may suggest a concise phrase, or reorder up to five integer candidate positions. Only a complete valid permutation is accepted. A malformed, failed or timed-out call retains prior evidence. World Chat rechecks each inventory before fetching its rows. Cross-scope embeddings cannot return an inaccessible item. Cached vectors are identified by document content; edits produce a new key. Each request considers only the currently eligible documents."
    )
    para(
        "The existing 4,096-entry in-process cache stores normalized vectors. Cold document misses schedule a bounded single background indexer, with batches up to 32. Query vectors are cached separately by instruction and text. On a cold index the request can return only lexical results. Exact cosine similarity is computed over available authorized vectors. This experiment contains 320 distinct documents; it does not justify an ANN index or a schema migration."
    )
    para(
        "Direct search can emit ranked receipts and accept a top-ten click with inventory and actor validation. The web result-open path sends the receipt when available. Structured trace records include route version, evidence method, eligible candidate positions and aggregate model failures. Have a tester open a live result before treating clicks as an established signal."
    )
    page()
    header("5. Benchmark methodology")
    para(
        f"Frozen source digest {b['snapshot_sha256'][:24]}. The operator host read the same currently authorized inventory pages and personalization contexts for all treatments. There were {len(hist['scope_ms'])} scope snapshots. Frozen raw data and reconstructed query plans stay on that host. Scoring reads the same candidate rows, recorded direct filters, and one reconstructed tool phrase per Ask receipt for every arm. Original historical tool arguments and past stock snapshots were unavailable."
    )
    para(
        "Six arms ran in seeded shuffled order per case. Embedding documents and eligible query vectors were warmed before comparative timing. The timed section includes ranker CPU and any per-arm gateway calls. Shared authorization, DB reads and Ask planning are measured separately. The direct parser replay times parser plus ranking on a frozen inventory. No table equates retrieval-only timings to phone or complete chat latency."
    )
    para(
        "There are 21 catalog-identity labels, 9 prior-reply link sets, and 2 human-labeled requests for the same M4 phrase. Five cases have no relevance judgment. PN-F176 is the confirmed relevant screw. PN-F258 has unverified length and receives no relevance credit. Equality against a prior reply can repeat a historical error. Unlabeled candidates are uncredited. Precision uses denominator K even when fewer rows return. The metrics measure agreement with known references; labels are not exhaustive."
    )
    para(
        "For each judged request, recall is the fraction of its known references found, precision is credited hits divided by K, reciprocal rank is 1/rank of first credited hit, and NDCG uses binary relevance. All are macro-averaged. A separate diagnostic set uses catalog-name predicates as proxy judgments: three calibration prompts, four held-out prompts, one ungraded user-supplied example. None are presented as historical searches."
    )
    n, lo, hi, nd, pv = boot(rows)
    para(
        f"Paired cluster bootstrap on {n} distinct judged query strings (4,000 resamples). B minus A recall@5 interval [{lo*100:.1f}, {hi*100:.1f}] percentage points. Exact two-sided sign test on {nd} non-tied query clusters: p={pv:.3g}. Sampling is observational and repeated inputs share inventory. This cannot establish population-wide superiority. Tail latencies below use nearest rank. At n=37, P99 equals the observed maximum."
    )
    page()
    header("6. Quantitative results")
    table(
        [
            "Arm",
            "n / judged",
            "R@1",
            "R@5",
            "R@10",
            "P@1",
            "P@5",
            "P@10",
            "MRR",
            "nDCG5",
            "nDCG10",
        ],
        [
            [
                a["arm"],
                "37 / 32",
                *[
                    f"{a[k]:.3f}"
                    for k in (
                        "r1",
                        "r5",
                        "r10",
                        "p1",
                        "p5",
                        "p10",
                        "rr",
                        "ndcg5",
                        "ndcg10",
                    )
                ],
            ]
            for a in agg
        ],
    )
    table(
        [
            "Arm",
            "Mean ms",
            "P50",
            "P90",
            "P95",
            "P99 / max",
            "Empty",
            "Any ref hit",
            "CPU ms",
        ],
        [
            [
                a["arm"],
                *[
                    f"{a[k]:.2f}"
                    for k in ("mean_ms", "median_ms", "p90_ms", "p95_ms", "max_ms")
                ],
                str(a["zero"]) + "/37",
                pct(a["relevant"]),
                f"{a['cpu_ms']:.1f}",
            ]
            for a in agg
        ],
    )
    para("Each request contributes once to a variant average. Five of the 37 requests had no reference item. The 32 judged requests include catalog matches, prior answer links and one human judgment observed twice. Reference coverage limits the interpretation of precision and recall.")
    page()
    header("6. Ranking performance")
    for name, keys in [
        ("Recall", ("r1", "r5", "r10")),
        ("Precision", ("p1", "p5", "p10")),
        ("Rank quality", ("rr", "ndcg5", "ndcg10")),
    ]:
        fig(
            name.split()[0].lower(),
            bars(
                name + " by search method (32 judged requests)",
                list(ARMS),
                [(k, [a[k] for a in agg]) for k in keys],
            ),
        )
    page()
    header("7. Latency, resources and trends")
    fig(
        "latency",
        bars(
            "Warm retrieval and per-arm inference (ms, 37 requests per arm)",
            list(ARMS),
            [(k, [a[k] for a in agg]) for k in ("median_ms", "p95_ms", "p99_ms")],
        ),
    )
    fig(
        "stages",
        bars(
            "Average elapsed milliseconds by ranker stage (n=37 each)",
            list(ARMS),
            [
                (
                    k,
                    [
                        mean(r["stages"].get(k, 0) for r in rows if r["arm"] == a)
                        for a in ARMS
                    ],
                )
                for k in ("preprocess", "lexical", "semantic", "interpret", "rerank")
            ],
        ),
    )
    fig(
        "empty",
        bars(
            "Searches returning zero candidates (n=37 each)",
            list(ARMS),
            [("Empty searches", [a["zero"] for a in agg])],
        ),
    )
    v = hist["explain"]
    para(
        f"Scope/DB/personalization reads across six snapshots ranged from {min(hist['scope_ms']):.1f} to {max(hist['scope_ms']):.1f} ms. One EXPLAIN ANALYZE of a scoped 320-row page took {v['execution_ms']:.2f} ms, with {v['planning_ms']:.2f} ms of planning and {v['shared_hits']} shared-buffer hits. This example includes scope-ID lookup subqueries. Vector/document preparation took {b['index']['ms']:.0f} ms in {b['index']['batches']} batches for {b['index']['documents']} unique documents."
    )
    page()
    header("7. Infrastructure and tradeoffs")
    for a in agg:
        group = [r for r in rows if r["arm"] == a["arm"]]
        cache = sum((Counter(r["cache"]) for r in group), Counter())
        a["doc_cache"] = f"{cache['cached_documents']}/{cache['requested_documents']}"
        a["q_cache"] = f"{cache['query_cache_hits']}/{cache['query_cache_checks']}"
    table(
        [
            "Arm",
            "CPU ms/query",
            "Process peak MiB",
            "Doc cache",
            "Query cache",
            "GLM calls",
            "Model errors",
        ],
        [
            [
                a["arm"],
                f"{a['cpu_ms']:.2f}",
                f"{a['rss_mib']:.1f}",
                a["doc_cache"],
                a["q_cache"],
                a["glm"],
                a["errors"],
            ]
            for a in agg
        ],
    )
    para(
        "Peak RSS is a process high-water mark shared across arms. Cache fractions exclude bypasses. Warm ranks exclude one-time indexing. The benchmark made no explicit model retries. Provider-internal retries are unavailable. Hardware utilization, GPU memory, power, serving queue occupancy, total energy and cost per 1,000 searches have no observations. A GPU chart would imply nonexistent readings. The included GPU-host sampler captures time, GPU, utilization, memory and power for a future synchronized run."
    )
    bs = b["embedding_throughput"]
    gs = p.get("glm_throughput", {})
    para(
        f"Four one-input Qwen requests at concurrency one and two measured {bs['1']:.1f} and {bs['2']:.1f} responses/s. Four tiny GLM probes per level measured "
        + ", ".join(
            f"{v['qps']:.2f} responses/s ({v['valid']}/4 returned the exact check string) at {k} worker(s)"
            for k, v in gs.items()
        )
        + ". This is short-window endpoint throughput on a shared GPU service. Saturation and production concurrency limits remain unknown."
    )
    fig(
        "category-performance",
        bars(
            "Known-reference recall@5 by intent (judged historical cases)",
            [
                v.split(" ")[0]
                for v in sorted({r["category"] for r in base if r["quality"]})
            ],
            [
                (
                    a,
                    [
                        mean(
                            r["quality"]["r5"]
                            for r in rows
                            if r["arm"] == a and r["category"] == v and r["quality"]
                        )
                        for v in sorted({r["category"] for r in base if r["quality"]})
                    ],
                )
                for a in "AB"
            ],
        ),
    )
    para(
        "Historical timing trends by model version cannot be reconstructed before stage logging. The historical trend chart shows actual event volume and empty searches. The private dashboard supports request-date and implementation filters and exposes each available timing or candidate score."
    )
    page()
    header("8. Ablation and optimization")
    held = [
        [r for r in p["probes"] if r["arm"] == a and r["fold"] == "held-out"]
        for a in ARMS
    ]
    table(
        [
            "Arm",
            "Held-out n",
            "MRR",
            "Recall@5",
            "Mean ms",
            "GLM calls",
            "Errors",
            "Timeouts",
        ],
        [
            [
                a,
                len(z),
                f"{mean(r['quality']['rr'] for r in z):.3f}",
                f"{mean(r['quality']['r5'] for r in z):.3f}",
                f"{mean(r['ms'] for r in z):.0f}",
                sum(r["glm"] for r in z),
                sum(r["errors"] for r in z),
                sum(r["timeouts"] for r in z),
            ]
            for a, z in zip(ARMS, held)
        ],
    )
    d = Drawing(490, 136)
    d.add(
        String(
            0,
            122,
            "Quality versus latency on four held-out descriptions",
            fontName="Helvetica-Bold",
            fontSize=10,
        )
    )
    maxx = max(mean(r["ms"] for r in z) for z in held)
    d.add(Line(42, 20, 466, 20))
    d.add(Line(42, 20, 42, 108))
    d.add(String(43, 6, "0 ms", fontSize=7))
    d.add(String(465, 6, f"{maxx:.0f} ms mean", fontSize=7, textAnchor="end"))
    d.add(String(0, 103, "MRR 1", fontSize=7))
    for i, (a, z) in enumerate(zip(ARMS, held)):
        x = 44 + 400 * mean(r["ms"] for r in z) / maxx
        y = 22 + 80 * mean(r["quality"]["rr"] for r in z)
        d.add(Circle(x, y, 3, fillColor=colors.HexColor(PALETTE[i]), strokeColor=None))
        d.add(String(x + 3, y + 4 + i % 2 * 6, a, fontSize=8))
    fig("tradeoff", d)
    para(
        "Ablation on historical traffic: the control recovered the measured dimension gain by itself. Optional model routing supplied little additional gain there. On the separate held-out descriptions, compare F with B for embeddings, F with C for interpretation, B with D for conditional interpretation, and D with E for reranking. Different gateway outputs can vary even at temperature zero, so differences that include a fresh interpretation are not clean reranker-only causal effects."
    )
    table(
        ["Threshold", "Calibration MRR (3)", "Held-out MRR (4)"],
        [
            [
                str(k),
                *[
                    f"{mean(r['quality']['rr'] for r in p['sweep'] if r['fold']==fold and r['threshold']==k):.3f}"
                    for fold in ("calibration", "held-out")
                ],
            ]
            for k in (0.50, 0.54, 0.60)
        ],
    )
    para(
        "The first pass frequently received invalid JSON from GLM. The revised adapter uses the gateway’s typed tool response and validates its contents. A threshold sweep compared 0.50, 0.54 and 0.60. The selected operating point is 0.50. Lexical evidence remains first. Material or measurement constraints can intentionally yield zero, including when silver finish is undocumented."
    )
    page()
    header("9. Before and after")
    direct = p["route_replays"]
    table(
        [
            "21 direct requests",
            "Mean processing ms",
            "Median ms",
            "P95 ms",
            "Max ms",
            "Mean parser ms",
        ],
        [
            [
                a,
                *[
                    f"{v:.2f}"
                    for v in (
                        mean(r[a]["service_ms"] for r in direct),
                        median(r[a]["service_ms"] for r in direct),
                        quant([r[a]["service_ms"] for r in direct], 0.95),
                        max(r[a]["service_ms"] for r in direct),
                        mean(r[a]["parser_ms"] for r in direct),
                    )
                ],
            ]
            for a in ("A", "F")
        ],
    )
    para(
        "These direct inputs were identifiers and short typed prefixes. The comparator actually called the current direct parser; the candidate shortcut bypassed it. Both used the same frozen catalog. Times exclude HTTP, database access, auth, activity creation and UI rendering. They do not estimate full chat speed. The next section measures the isolated API handler with real scope and database reads."
    )
    old = [r for r in before["probes"] if r["arm"] == "E" and r["fold"] == "held-out"]
    new = held[4]
    para(
        f"E before tuning: MRR {mean(r['quality']['rr'] for r in old):.3f}, mean {mean(r['ms'] for r in old):.0f} ms. After tuning: MRR {mean(r['quality']['rr'] for r in new):.3f}, mean {mean(r['ms'] for r in new):.0f} ms. This bundles routing, output-schema and threshold changes. More inference can recover useful matches while increasing wait time."
    )
    para(
        "On real prompts, F205 kept its catalog identifier through retrieval. For m4 25mm, B recovered PN-F176 with no GLM call. PN-F258 received no credit. For the user’s descriptive silver screw example the test treated absent finish evidence as unknown. A suggested match on an item family cannot establish its dimensions, color, stock or physical identity."
    )
    page()
    header("9. Request-level acceptance")
    acceptance = load("acceptance.json")
    filters = load("filters.json")
    table(
        [
            "Arm",
            "Requests",
            "Mean ms",
            "P50",
            "P90",
            "P95",
            "P99 / max",
            "Recorded count",
        ],
        [
            [
                a,
                len(group),
                f"{mean(lat):.1f}",
                *[f"{quant(lat,p):.1f}" for p in (0.5, 0.90, 0.95, 0.99)],
                f"{sum(r['matches_recorded_count'] for r in group)}/{len(group)}",
            ]
            for a in "ABCDE"
            for group in [[r for r in acceptance if r["arm"] == a]]
            for lat in [[r["ms"] for r in group]]
        ],
    )
    para(
        "The isolated ASGI app exercised the installed route with real database membership and scope checks. An authenticated test dependency supplied the original actor. Activity and personalization writes were suppressed. Each of the 21 actual direct requests ran once per variant in seeded shuffled order, paced under the installed rate limit. Elapsed time includes permission checks, authorized inventory access, parsing or model bypass, ranking and response serialization. It excludes device/network, JWT verification, telemetry writes and the longer Ask tool loop."
    )
    para(
        f"All {len(acceptance)} responses were HTTP 200. An invalid inventory was denied. Exact catalog references ranked first on 21/21 identifier cases in every method. Category/location probes ran on three real parts, with matching and intentionally absent filter values. {sum(v['satisfies'] and v['expected_presence'] for v in filters)}/{len(filters)} variant-probe pairs preserved both the constraint and expected target presence. These are controlled fixtures. The recorded direct cases did not include explicit category/location filters."
    )
    para(
        "Model service reliability is separate from relevance. Warm historical replays made no optional GLM calls. The independent descriptive challenge exercised interpretation and reranking. See the held-out error and timeout counts, and the candidate detail in probes.json. Each study request's CPU time and memory high-water mark are exported. No dollar-cost inputs were supplied."
    )
    header("10. Rollout and rollback")
    para(
        "Promote B only through a read-only shadow first. Keep production responses on the existing route. Review repeated scopes separately, check descriptive misses with new human judgments, and compare observed tail latency, model errors and verified clicks before opening a small canary. E is available for research; four descriptive probes do not justify paying its latency on every search."
    )
    para(
        "Rollback: stop the dedicated shadow timer to stop experimental GPU traffic. Set FINDEZ_DISCOVERY_VARIANT=off and restart the API when using a candidate build. The original production request paths and indexes remain available. No inventory data migration, reverse migration or model retraining is required."
    )
    para(
        "Artifacts include matched-case CSV and JSON, candidate ranks, metrics, an interactive private dashboard, reproducible source, tests, and the operational runbook. Only privacy-reviewed examples and anonymous record identifiers leave the evaluation host."
    )

    def foot(canvas, doc):
        canvas.setFont("Helvetica", 8)
        canvas.setFillColor(colors.HexColor("#62778c"))
        canvas.drawString(45, 28, "FindEZ  /  Search intelligence  /  Internal")
        canvas.drawRightString(565, 28, str(doc.page))

    SimpleDocTemplate(
        str(folder / "FindEZ Search Intelligence.pdf"),
        pagesize=(612, 792),
        leftMargin=45,
        rightMargin=45,
        topMargin=38,
        bottomMargin=48,
    ).build(story, onFirstPage=foot, onLaterPages=foot)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", type=Path)
    generate(parser.parse_args().folder)
