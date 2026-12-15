from unittest.mock import patch
import pytest
from app.services import world_chat, search_timing
from scripts.search_performance import report


def test_one_live_search_measures_keyword_and_multiple_fallbacks(caplog, capsys):
    def lookup(actor, world, name, args, timing):
        with timing.fallback():
            pass
        with timing.fallback():
            pass
        return {"items": [], "possible_alternatives": [{"name": "private item"}]}
    caplog.set_level("INFO", logger="uvicorn.error")
    with patch.object(world_chat, "_execute", side_effect=lookup) as search, patch.object(
            search_timing, "perf_counter", side_effect=[0, .01, .03, .04, .05, .08]):
        world_chat.execute("private actor", "private world", "world_search", {"query": "private query"})
    search.assert_called_once()
    assert "private" not in caplog.text
    report([caplog.records[-1].getMessage()])
    output = capsys.readouterr().out
    assert "keyword estimate 50.00 ms, live 80.00 ms, fallback 30.00 ms" in output
    assert "keyword 0/1, live 1/1" in output


def test_keyword_only_and_failed_searches(caplog, capsys):
    caplog.set_level("INFO", logger="uvicorn.error")
    with patch.object(world_chat, "_execute", side_effect=[{"items": [{}]}, ValueError("private")]):
        world_chat.execute("a", "b", "world_search", {"query": "PN-F305"})
        with pytest.raises(ValueError):
            world_chat.execute("a", "b", "world_search", {"query": "other"})
    report([r.getMessage() for r in caplog.records])
    out = capsys.readouterr().out
    assert "keyword 1/1, live 1/1" in out
    assert "Failed lookups: 1" in out
    assert "fallback 0.00 ms" in out
