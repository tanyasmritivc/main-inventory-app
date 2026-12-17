"""Run only in a disposable API process. Real scoped reads, suppressed analytics writes."""

import json
import random
import sys
from pathlib import Path
from time import perf_counter, sleep
from unittest.mock import patch
from fastapi import Depends, FastAPI
from fastapi.testclient import TestClient
from app.api.routes import items
from app.api.routes.inventory_workspaces import inventory_session
from app.core.auth import AuthenticatedUser, get_current_user
from app.core.config import get_settings
from app.services.items_repo import invalidate_inventory_cache
from app.services.resource_access import begin_actor
from compare_recent_searches import sql
from snapshot import digest, save


def main(snapshot, output):
    cases = {
        v["case"]: v
        for v in json.loads(snapshot.read_text())["cases"]
        if v["route"] == "direct"
    }
    history = sql(
        """SELECT json_build_object('receipt',activity_id,'actor',metadata->>'actor_id','inventory',inventory_id)
                   FROM activity_log WHERE event_type='search_items' AND created_at>=now()-interval '30 days' ORDER BY created_at"""
    )
    app = FastAPI()
    app.include_router(
        items.router,
        prefix="/inventories/{inventory_id}",
        dependencies=[Depends(inventory_session)],
    )
    client = TestClient(app)
    settings = get_settings()
    original = settings.findez_discovery_variant
    measures = []
    rng = random.Random(192)
    with patch.object(items, "create_activity", return_value={}), patch(
        "app.services.personalization.repository.record_search"
    ):
        try:
            for x in history:
                k = digest(x["receipt"])
                if k not in cases:
                    continue
                c = cases[k]
                arms = list("ABCDE")
                rng.shuffle(arms)

                def identity():
                    begin_actor(x["actor"])
                    return AuthenticatedUser(user_id=x["actor"])

                app.dependency_overrides[get_current_user] = identity
                for arm in arms:
                    settings.findez_discovery_variant = "off" if arm == "A" else arm
                    sleep(2.1)  # Respect the installed 30 requests/minute route limit.
                    t = perf_counter()
                    res = client.post(
                        "/inventories/" + x["inventory"] + "/search_items",
                        json={"query": c["q"]},
                    )
                    ms = 1000 * (perf_counter() - t)
                    if res.status_code != 200:
                        raise RuntimeError(
                            "Scoped search failed: " + str(res.status_code)
                        )
                    result = res.json()
                    measures.append(
                        {
                            "case": k,
                            "arm": arm,
                            "ms": ms,
                            "hits": len(result["items"]),
                            "status": res.status_code,
                            "matches_recorded_count": len(result["items"])
                            == c["live_hits"],
                        }
                    )
                save(output, measures)
            denied = client.post(
                "/inventories/00000000-0000-0000-0000-000000000001/search_items",
                json={"query": "F205"},
            )
            assert denied.status_code in (403, 404)
        finally:
            settings.findez_discovery_variant = original
            client.close()


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
