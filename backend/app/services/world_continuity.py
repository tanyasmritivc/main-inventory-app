"""Read-only, actor-owned handoff for the current inventory world."""
from datetime import datetime, timedelta, timezone

from app.services.supabase_client import get_supabase_raw


def recent_import(groups, activities, sessions):
    spaces = {(g["inventory_id"], s["id"]): s for g in groups for s in g["spaces"]}
    candidates = []
    for row in activities:
        meta = row.get("metadata") or {}
        count = meta.get("inserted")
        if meta.get("failures") or type(count) is not int or count <= 0:
            continue
        candidates.append((row["created_at"], row["inventory_id"], meta.get("space_id"), count))
    for row in sessions:
        count = sum(r.get("status") == "imported" for r in (row.get("receipts") or {}).values())
        if count:
            candidates.append((row["created_at"], row["inventory_id"], row["mapping"].get("space_id"), count))
    for date, inv, sid, count in sorted(candidates, key=lambda v: v[0], reverse=True):
        place = spaces.get((inv, sid))
        if place:
            stamp = datetime.fromisoformat(date.replace("Z", "+00:00"))
            return {"timestamp": int(stamp.timestamp()*1000), "inventory_id": inv,
                    "space_id": sid, "space": place["name"], "count": count}
    return None


def next_action(db, actor, ids, goal):
    if not ids:
        return None
    if goal == "counts":
        candidates = (db.table("items").select("quantity,reorder_enabled,reorder_threshold")
                      .in_("inventory_id", ids).or_("quantity.eq.0,reorder_enabled.eq.true")
                      .order("quantity").limit(100).execute().data or [])
        if any(row["quantity"] == 0 or (row["reorder_enabled"] and row["quantity"] is not None
               and row["reorder_threshold"] is not None and row["quantity"] <= row["reorder_threshold"])
               for row in candidates):
            return {"title": "Review low stock", "prompt": "Which items are running low?"}
    elif goal == "shared":
        loans = (db.table("checkouts").select("checkout_id").in_("inventory_id", ids)
                 .eq("is_active", True).is_("returned_at", "null").limit(1).execute().data)
        if loans:
            return {"title": "Review checkouts", "prompt": "Which items are checked out, and when are they due?"}
    elif goal == "setup":
        from app.services.personalization.repository import profile
        from app.services.personalization.scoring import interest_scores
        if not profile(actor)["effective_enabled"]:
            return None
        cutoff = (datetime.now(timezone.utc) - timedelta(days=90)).isoformat()
        events = (db.table("personalization_events").select("event_type,entity_type,entity_id,occurred_at,source,inventory_id")
                  .eq("user_id", actor).eq("entity_type", "item").in_("inventory_id", ids)
                  .in_("event_type", ["inventory.search_succeeded", "inventory.item_moved", "inventory.quantity_changed",
                                      "inventory.item_updated", "inventory.item_consumed"])
                  .gte("occurred_at", cutoff).order("occurred_at", desc=True).limit(128).execute().data or [])
        from collections import defaultdict
        by_target = defaultdict(list)
        for event in events:
            if event.get("source") in ("database", "search"):
                by_target[(event["inventory_id"], event["entity_id"])].append(event)
        ranked = [(interest_scores(rows).get(item, 0), inv, item)
                  for (inv, item), rows in by_target.items() if len(rows) >= 2]
        for score, inv, item in sorted(ranked, reverse=True)[:3]:
            if score <= 0:
                continue
            found = db.table("items").select("name").eq("inventory_id", inv).eq("item_id", item).limit(1).execute().data
            if found and found[0].get("name"):
                return {"title": "Revisit an item", "prompt": f"What do we have on record for {found[0]['name']}?"}
    return None


def read(actor, world, goal=None):
    from app.services import world_chat
    groups = world_chat.spaces(actor, world)["inventories"]
    ids = [g["inventory_id"] for g in groups]
    db = get_supabase_raw()
    cutoff = (datetime.now(timezone.utc) - timedelta(days=7)).isoformat()
    activities, sessions = [], []
    if ids:
        activities = (db.table("activity_log").select("inventory_id,created_at,metadata")
                      .eq("event_type", "spreadsheet_import").contains("metadata", {"actor_id": actor})
                      .in_("inventory_id", ids).gte("created_at", cutoff)
                      .order("created_at", desc=True).limit(20).execute().data or [])
        sessions = (db.table("connector_import_sessions").select("inventory_id,created_at,receipts,mapping")
                    .eq("actor_id", actor).eq("status", "complete").contains("mapping", {"direct": True})
                    .in_("inventory_id", ids).gte("created_at", cutoff)
                    .order("created_at", desc=True).limit(10).execute().data or [])
    drafts = (db.table("messages").select("conversation_id,conversations!inner(user_id,world_key)")
              .eq("conversations.user_id", actor).eq("conversations.world_key", world)
              .eq("role", "assistant").contains("answer_context", {"chat_capture": {"version": 1, "status": "draft"}})
              .order("created_at", desc=True).limit(1).execute().data or [])
    try:
        user = db.auth.admin.get_user_by_id(actor).user
        metadata = user.user_metadata if user and str(user.id) == actor else {}
        keys = [f"findez_{field}_{world}" for field in ("primary", "focus", "kit", "source", "hidden_goal")]
        preferences = {key: metadata[key] for key in keys if isinstance(metadata.get(key), str)}
        goal = preferences.get(f"findez_focus_{world}", goal)
    except Exception:
        preferences = {}
    try:
        suggestion = next_action(db, actor, ids, goal)
    except Exception:
        import logging
        logging.getLogger(__name__).warning("Optional inventory suggestion unavailable", exc_info=True)
        suggestion = None
    return {"world": world, "preferences": preferences, "next_action": suggestion, "recent_import": recent_import(groups, activities, sessions),
            "review_conversation_id": drafts[0]["conversation_id"] if drafts else None}
