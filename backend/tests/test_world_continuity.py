from app.services.world_continuity import recent_import, next_action

GROUPS = [{"inventory_id": "inventory", "spaces": [{"id": "shelf", "name": "Renamed shelf"}]}]
STAMP = "2026-12-01T08:00:00+00:00"


def test_mobile_receipt_uses_current_space_label_and_confirmed_count():
    row = {"inventory_id": "inventory", "created_at": STAMP,
           "metadata": {"space_id": "shelf", "inserted": 295, "failures": 0}}
    assert recent_import(GROUPS, [row], []) == {
        "inventory_id": "inventory", "timestamp": 1796112000000, "space_id": "shelf", "space": "Renamed shelf", "count": 295}
    assert recent_import([], [row], []) is None
    assert recent_import(GROUPS, [{**row, "metadata": {"inserted": 295, "location": "Renamed shelf"}}], []) is None


def test_connector_receipt_counts_only_imported_rows():
    row = {"inventory_id": "inventory", "created_at": STAMP, "mapping": {"space_id": "shelf"},
           "receipts": {"0": {"status": "failed"}, "1": {"status": "imported"}}}
    assert recent_import(GROUPS, [], [row])["count"] == 1
    assert recent_import(GROUPS, [], [{**row, "inventory_id": "elsewhere"}]) is None
    assert next_action(None, "actor", [], "shared") is None


class Query:
    def __init__(self, rows):
        self.rows = rows
        self.predicates = []

    def __getattr__(self, name):
        def chain(*args, **kwargs):
            self.predicates.append((name, *args))
            return self
        return chain

    def execute(self):
        from types import SimpleNamespace
        return SimpleNamespace(data=self.rows)


def test_action_uses_current_inventory_evidence():
    from unittest.mock import Mock
    db = Mock()
    query = Query([{"quantity": 6, "reorder_enabled": True, "reorder_threshold": 2}])
    db.table.return_value = query
    assert next_action(db, "me", ["i"], "counts") is None
    query.rows[0]["quantity"] = 2
    assert next_action(db, "me", ["i"], "counts")["title"] == "Review low stock"
    assert ("in_", "inventory_id", ["i"]) in query.predicates
    query.rows = [{"checkout_id": "loan"}]
    assert next_action(db, "me", ["i"], "shared")["title"] == "Review checkouts"
    assert ("is_", "returned_at", "null") in query.predicates


def test_learned_suggestion_requires_consent_and_repeated_scoped_activity(monkeypatch):
    from datetime import datetime, timezone
    from unittest.mock import Mock
    from app.services.personalization import repository
    db = Mock()
    monkeypatch.setattr(repository, "profile", lambda _: {"effective_enabled": False})
    assert next_action(db, "me", ["i"], "setup") is None
    db.table.assert_not_called()
    monkeypatch.setattr(repository, "profile", lambda _: {"effective_enabled": True})
    event = {"entity_type": "item", "entity_id": "bolt", "inventory_id": "i", "event_type": "inventory.quantity_changed",
             "source": "database", "occurred_at": datetime.now(timezone.utc).isoformat()}
    events = Query([event])
    item = Query([{"name": "Bolt"}])
    db.table.side_effect = lambda table: events if table == "personalization_events" else item
    assert next_action(db, "me", ["i"], "setup") is None
    events.rows.append({**event, "event_type": "inventory.item_moved"})
    assert next_action(db, "me", ["i"], "setup")["title"] == "Revisit an item"
    assert ("eq", "user_id", "me") in events.predicates
    assert ("eq", "inventory_id", "i") in item.predicates
