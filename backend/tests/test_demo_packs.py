import hashlib
from pathlib import Path

from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.api.routes.demo_packs import catalog, definitions, router
from app.core.auth import AuthenticatedUser, get_current_user


def test_demo_auth_and_unknown_pack():
    app = FastAPI()
    app.include_router(router)
    client = TestClient(app)
    assert client.post("/demo-packs/bearings/install").status_code == 401
    app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(user_id="fixture")
    assert client.post("/demo-packs/unknown/install").status_code == 404


def test_only_vetted_fixtures_are_accepted_by_database():
    migration = (Path(__file__).parents[1] / "supabase/migrations/20261204_demo_packs.sql").read_text()
    assert {key: len(rows) for key, rows in definitions.items()} == {"bearings": 7, "gears": 10}
    for key, wire in catalog.items():
        assert hashlib.sha256(wire.encode()).hexdigest() in migration
        assert sum(item.get("minimum") == 2 for item in definitions[key]) == 2
