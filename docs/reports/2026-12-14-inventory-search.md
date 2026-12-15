# FindEZ inventory search comparison

The 30 days ending December 14, 2026 included 481 recorded personalization search attempts. Of those, 169 returned at least one item and 312 returned none. These are internal search operations. Multiple operations can occur in one chat turn. The event stream retains hashed queries. The separate query log and search activity log had zero replayable search texts in the window.

123 chat turns called world_search, world_query, or world_inventory. All had a linked user prompt. Median elapsed time between user and assistant messages was 8.24 seconds and the 95th percentile was 40.34 seconds. This includes orchestration and generation. The logs do not isolate GPU or retrieval time.

## Paired replay

18 turns used the world_search discovery tool. The benchmark replayed 15, excluding three under its scope and read-only eligibility checks. It reauthorized current inventory reads for the original actor, used the existing GLM to extract one search phrase, and tested both retrieval methods against the same items. Historical tool arguments and historical inventory snapshots were unavailable. Previously linked items are a comparison signal, not independent relevance judgments.

| Measure | Existing retrieval | With Qwen fallback |
| --- | ---: | ---: |
| Queries with results | 9/15 | 12/15 |
| Previous linked item in first five, among turns with item links | 7/13 | 9/13 |
| Median retrieval time | 12.9 ms | 14.4 ms |
| 95th percentile retrieval time | 21.6 ms | 73.8 ms |

The shared GLM query extraction took 1.55 seconds at the median and 3.98 seconds at the 95th percentile. Building the embedding index for 320 distinct item descriptions took 2.36 seconds. Timings above exclude that one-time build and inventory fetches. The live process builds missing vectors in the background. The first lookup after startup can therefore return lexical results alone.

## Labeled check

Twelve synthetic hardware queries covered exact identifiers, literal names, functional descriptions and absent items. The same GLM selected a candidate or abstained for each retrieval path. The existing path gave six correct answers and the hybrid gave ten. Median retrieval plus answer-selection time in this single fixed-order run was 1.40 seconds and 1.08 seconds respectively. The small sample and model timing variation preclude a general speedup claim. Run the labeled check with the configured backend environment and QWEN_EMBEDDING_KEY using backend/scripts/benchmark_semantic_search.py.

## Release

World Chat uses related suggestions after empty lexical discovery searches. Exact identifiers skip semantic expansion. Structured stock counts, quantities and filters retain deterministic matching. Scoped inventory search also skips model parsing for part codes and barcodes. The semantic results omit item IDs and quantities and are presented to GLM as possible alternatives. Scoped rows are checked on every lookup. Cached vectors alone cannot supply inventory results. FINDEZ_SEMANTIC_SEARCH controls activation and QWEN_EMBEDDING_KEY is a server-only secret.

## Live comparison

Operators with the FindEZ SSH connection can open `scripts/watch-search.command` to refresh the last 24 hours every five seconds. On the API host, run `python3 ~/findez/backend/scripts/search_performance.py --since "7 days ago"` for a longer window within journal retention.

Each nonempty World Chat discovery lookup records elapsed server time and the cumulative extra time spent fetching and comparing candidate items in the semantic fallback across inventories. Subtracting the extra time estimates the previous keyword path on the same lookup. Both paths share authorization, inventory reads and keyword ranking. A cache hit or a cold index can complete a fallback without a query embedding request. The report counts a recovered lookup only when the returned answer data contains related suggestions and no keyword matches. Relevance requires separate evaluation.

The report shows median, 95th percentile, sample sizes, failures and the latest successful lookup. Completed search-backed chat replies have a separate server timer from turn generation to final answer, including GLM and tool calls. This timer excludes client/network delivery. One answer can involve several lookups. Failed lookups are counted separately from successful lookup timings. Journal records contain timings and counts only. Earlier searches have no retrospective timing samples.
