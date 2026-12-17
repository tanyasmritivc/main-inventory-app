from unittest.mock import patch

import httpx
import pytest
from app.services.discovery_search import discover, eligible_query

ROWS = [
    {
        "item_id": "a",
        "name": "M4x25 screw",
        "part_number": "PN-F176",
        "location": "Workshop",
    },
    {
        "item_id": "b",
        "name": "M4x18 screw",
        "part_number": "PN-F175",
        "location": "Garage",
    },
    {
        "item_id": "c",
        "name": "M4 screw",
        "part_number": "PN-F258",
        "location": "Garage",
    },
    {
        "item_id": "d",
        "name": "Cable clamp",
        "sku": "XYZ-123",
        "barcode": "123456789",
        "location": "Garage",
    },
]


@pytest.mark.parametrize(
    "q,expected",
    [("m4 25mm", "a"), ("PN-F176", "a"), ("XYZ123", "d"), ("123456789", "d")],
)
def test_deterministic_paths(q, expected):
    with patch("app.services.discovery_search.ask_glm") as glm, patch(
        "app.services.semantic_search.related"
    ) as vector:
        assert discover(q, ROWS, [], {}, "E", "key").rows[0]["item_id"] == expected
        assert not glm.called and not vector.called


def test_dimension_retains_required_modifier_and_current_scope():
    assert discover("m4 25mm flat head", ROWS, [], {}, "D").rows == []
    assert discover("m4 25mm", ROWS[1:], [], {}, "D").rows == []


@pytest.mark.parametrize(
    "q", ["screws under 20 mm", "not red", "screws in Garage", "box 249"]
)
def test_structured_queries_stay_on_existing_route(q):
    assert not eligible_query(q)


def test_reranking_cannot_add_a_record_and_failure_preserves_candidates():
    with patch(
        "app.services.semantic_search.related",
        return_value=[(0.8, ROWS[0]), (0.7, ROWS[1])],
    ), patch("app.services.discovery_search.ask_glm", return_value=[5, 0]):
        run = discover("fasten two pieces together", ROWS[:2], [], {}, "E", "key")
        assert [r["item_id"] for r in run.rows] == ["a", "b"]
    with patch(
        "app.services.discovery_search.ask_glm",
        side_effect=httpx.ReadTimeout("timeout"),
    ):
        run = discover("fasten two pieces together", ROWS, [], {}, "C")
        assert run.rows == [] and run.failures == 1 and run.timeouts == 1


def test_prevent_attribute_loss_in_fallback():
    with patch("app.services.discovery_search.ask_glm", return_value="screw") as glm:
        assert discover("find a blue fastener", ROWS, [], {}, "C").rows == []
        assert not glm.called


def test_model_contention_keeps_existing_candidates():
    from app.services import discovery_search as search

    with search._optional_glm_slot:
        run = discover("fasten two pieces together", ROWS, [], {}, "C")
    assert run.busy_skips == 1 and run.glm_calls == 0


def test_actor_cannot_attribute_a_click_to_someone_elses_receipt():
    from unittest.mock import MagicMock
    from fastapi import HTTPException
    from uuid import uuid4
    from app.api.routes.items import record_selection
    from app.schemas.inventory import SearchSelection
    from app.core.auth import AuthenticatedUser
    from app.services.inventory_scope import current_inventory, InventoryScope

    receipt, item = uuid4(), uuid4()
    table = MagicMock()
    table.select.return_value = table
    table.eq.return_value = table
    table.limit.return_value = table
    table.execute.return_value.data = [
        {"metadata": {"actor_id": "another-actor", "ranked_ids": [str(item)]}}
    ]
    t = current_inventory.set(
        InventoryScope("inventory", "viewer", "owner", None, "viewer")
    )
    try:
        with patch("app.api.routes.items.get_supabase_admin") as client, patch(
            "app.api.routes.items.create_activity"
        ) as write:
            client.return_value.table.return_value = table
            with pytest.raises(HTTPException) as exc:
                record_selection(
                    SearchSelection(receipt=receipt, item=item),
                    AuthenticatedUser(user_id="owner"),
                )
            assert exc.value.status_code == 404 and not write.called
            table.execute.return_value.data[0]["metadata"]["actor_id"] = "viewer"
            record_selection(
                SearchSelection(receipt=receipt, item=item),
                AuthenticatedUser(user_id="owner"),
            )
            assert write.call_args.kwargs["metadata"]["rank"] == 1
    finally:
        current_inventory.reset(t)
