"""Aggregate-safe timings for the live World Chat discovery path."""
import json
import logging
from contextlib import contextmanager
from time import perf_counter

logger = logging.getLogger("uvicorn.error")
MARKER = "findez_search_timing_v1 "


def record(event, **values):
    from app.services.prompt_timing import record as trace_record
    trace_record(event, **values)
    logger.info("%s%s", MARKER, json.dumps({"event": event, **values}, separators=(",", ":")))


class SearchTiming:
    def __init__(self):
        self.started = perf_counter()
        self.fallback_seconds = 0.0
        self.fallback_calls = 0

    @contextmanager
    def fallback(self):
        self.fallback_calls += 1
        started = perf_counter()
        try:
            yield
        finally:
            self.fallback_seconds += perf_counter() - started

    def finish(self, result):
        elapsed = perf_counter() - self.started
        record("lookup", ok=result is not None,
               baseline_ms=round((elapsed - self.fallback_seconds) * 1000, 3),
               live_ms=round(elapsed * 1000, 3),
               extra_ms=round(self.fallback_seconds * 1000, 3),
               fallback_calls=self.fallback_calls,
               keyword_hits=len((result or {}).get("items", [])),
               related_hits=len((result or {}).get("possible_alternatives", [])))
