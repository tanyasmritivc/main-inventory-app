"""Profiling must preserve ordering and keep the user's search text out of the journal."""
import json
import logging

from app.services.personalization.scoring import rank_rows
from app.services.prompt_timing import trace_id


def test_keyword_span_is_request_scoped_and_contains_no_inventory_content(caplog):
    rows = [{"item_id": "own-record", "name": "private-widget"}]
    with caplog.at_level(logging.INFO, logger="uvicorn.error"):
        expected = rank_rows(rows, "private-widget", [], {})
        assert not any("findez_prompt_v1" in msg for msg in caplog.messages)
        token = trace_id.set("test-profile")
        try:
            assert rank_rows(rows, "private-widget", [], {}) == expected
        finally:
            trace_id.reset(token)
    events = [json.loads(msg.split("findez_prompt_v1 ", 1)[1])
              for msg in caplog.messages if "findez_prompt_v1 " in msg]
    assert [e["stage"] for e in events] == ["begin", "keyword_rank"]
    assert events[0]["kind"] == "keyword_rank"
    assert events[1]["ok"] and events[1]["ms"] >= 0
    assert all("private-widget" not in msg and "own-record" not in msg for msg in caplog.messages)
