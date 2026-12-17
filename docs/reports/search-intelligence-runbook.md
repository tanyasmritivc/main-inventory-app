# FindEZ search intelligence

The selected candidate is **B**, deterministic catalog evidence followed by a Qwen semantic fallback. The feature flag defaults to `off`. The hourly isolated shadow runs A–F and publishes the operator dashboard; it does not select customer responses. GLM interpretation (C and D) and reranking (E) remain experimental.

## Open the report

Run `python3 backend/scripts/search_study/open_dashboard.py` on a Mac with the existing authorized FindEZ SSH connection. It copies the private HTML over SSH and opens it locally. Use the date and version selectors and expand a request to see its candidates. The historical snapshot, PDF, charts, and exports from this study are in the operator's private release-archive folder. Candidate IDs in exports are pseudonyms. The private hourly HTML includes retained user messages and nonempty direct search receipts for the preceding 30 days. Its Individual prompts section links to a replay by receipt when one exists. It matches a saved assistant reply by request ID in the same conversation. Automatic assistant notices are excluded. Keep this HTML private. Copy a single reviewed prompt breakdown to share. The standalone benchmark dashboard and CSV/JSON exports use reviewed examples or pseudonymous query keys. The descriptive challenge stays fixed as historical traffic refreshes.

## Reproduce the study

Use the backend service virtual environment, the approved model credentials already configured on the host, and a private directory with mode 0700. From the backend directory set PYTHONPATH to its absolute path plus its scripts and scripts/search_study directories. Use the already-authorized operator account for read-only PostgreSQL access through the supabase-db container. Keep the frozen inventory snapshot and .plans.json file on the operator host. The file digest in the export identifies the input. The paired replay uses seed 719, a warmed index, and frozen direct filters. Exact timings vary on shared hardware.

```sh
umask 077
python scripts/search_study/snapshot.py "$study_dir/private-snapshot.json"
python scripts/search_study/benchmark.py "$study_dir/private-snapshot.json" "$study_dir/benchmark.json"
python scripts/search_study/probes.py "$study_dir/private-snapshot.json" "$study_dir/probes.json"
python scripts/search_study/verified_filters.py "$study_dir/private-snapshot.json" "$study_dir/filters.json"
python scripts/search_study/history.py "$study_dir/private-snapshot.json" > "$study_dir/history.json"
python scripts/search_study/acceptance.py "$study_dir/private-snapshot.json" "$study_dir/acceptance.json"
python scripts/search_study/dashboard.py "$study_dir/benchmark.json" "$study_dir/probes.json" "$study_dir/dashboard.html"
```

Run acceptance only in an isolated process. It uses the current installed actor membership and inventory rows, never updates the inventory, and suppresses activity writes. The source includes the original production ranker comparison, optimized variants, catalog proxy rules, and fixed human-labeled receipts. Cross-inventory or state-changing historical actions are never replayed as writes. The human grade applies to the two original receipts and their verified item ID.

For the December report, place the exported pre-optimization probe run alongside the files above as pre-optimization.json, then run `python scripts/search_study/report.py "$study_dir"` in a Python environment with ReportLab. The historical study window and operator-authored interpretation in that report are specific to December 16. Dashboard and CSV/JSON row data cover the actual input window. Capture future hardware samples by running gpu_sampler.py on the GPU host during a benchmark. It requires local nvidia-smi access. Sampled hardware load is shared-device utilization, not isolated per-model energy.

## Shadow deployment and rollback

The dedicated service runs as ubuntu under /home/ubuntu/findez-compare-dec16/intelligence. Its isolated app tree contains the installed backend plus the candidate patch. Helpers are copied from backend/scripts/search_study; compare_recent_searches.py lives in the parent directory. Two environment files reference existing server-side connections. The unit files are in backend/ops/search-comparison. On each hourly tick the worker reauthorizes sources, freezes permitted rows, and updates aggregate data. When inputs change it repeats all six paired evaluations. Snapshots made by the hourly worker use an ephemeral directory. Completed exports publish by atomic file replacement. If a run fails, systemd records the error and the prior dashboard remains available.

```sh
systemctl list-timers findez-search-intelligence.timer
systemctl show findez-search-intelligence.service -p Result -p ExecMainStatus
journalctl -u findez-search-intelligence.service --since today
sudo systemctl disable --now findez-search-intelligence.timer
sudo systemctl stop findez-search-intelligence.service
```

For a customer canary, build the candidate commit on a separate API instance and select FINDEZ_DISCOVERY_VARIANT=B only there. Starting with the existing owner-approved test cohort allows rollback by routing that cohort back or by setting FINDEZ_DISCOVERY_VARIANT=off and restarting the canary. New web click telemetry requires the matching UI release and a served, flagged result. Measure the receipt-linked selected item, empty rate, authorization failures, tail latency, timeouts and descriptive-query grades before broad activation. The remaining release decision is whether more independently reviewed real descriptive cases justify a customer-facing canary. No database migrations or new indexes are required for the evaluated corpus.

## Audit scope

The backend surfaces reviewed include scoped and legacy item search, World Chat discovery, structured inventory queries, conversation reference resolution, saved-photo search, the agent/tool gateway and query analytics. Web and mobile inventory transports use scoped POST search; empty-list/overview loads and local screen filtering are separate. Photo search, barcode enrichment, user edits, and structured stock totals have distinct evidence requirements and were not benchmarked as free-text discovery. Search succeeds operationally when records return. Correctness is separately assessed with catalog identifiers, the user's one human judgment, earlier item links, and labeled diagnostic probes.

### Model details for one prompt

The private prompt card reads the saved reply model and joins measured model/tool events only by the hashed receipt key. Older turns may retain the reply and tool names without per-call measurements. Timestamps alone are insufficient to match a trace. A saved reply excerpt shows what FindEZ told the user. Original chat time and lookup replay times have different measurement boundaries.

For a read-only Ask turn with a linked reply, run `prompt_probe.py CASE_KEY prompt-probes/CASE_KEY.json` from the isolated worker environment in a fresh process. Use the 20-character case key. The script reloads records under the actor's current authorized scope and prepares document embeddings once. It tests the original question with Qwen, a GLM rewrite with word search, and the same rewrite with Qwen. It stores single-run lookup timings and the rank of a previously linked item. The next private dashboard refresh attaches the measurement to that case. These supplemental measurements stay outside the fixed historical benchmark and the shared exports.

### Live request profiles

Launch **Open live dashboard.command** on the operator Mac. Keep its Terminal window open while viewing. The launcher serves the private report on a random loopback port with a per-session URL, then streams the FindEZ system journal over the existing operator SSH connection. The API records independently when the viewer is closed. The live pane reads up to 30 days of retained events, groups retries by distinct trace ID, and follows new events as they arrive. Reconnects resume at the last journal cursor. The emailed HTML remains an offline snapshot.

Each row shows the elapsed time since arrival and the measured duration of individual operations. Child timings may overlap. Prompt text is looked up from saved messages or search activity by receipt, never by proximity in time. Requests with no saved text can still show timings and failure or interruption status. Earlier requests without stage instrumentation have no recoverable stage durations. Client rendering time and GPU-only execution time are outside the server measurements.
