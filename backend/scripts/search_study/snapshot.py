"""Freeze a private 30-day receipt set. Run on the owner host with 0700 directory."""

import argparse
import hashlib
import json
import os
from pathlib import Path
from time import perf_counter

from fastapi import HTTPException
from compare_recent_searches import CASES, sql
from app.api.routes.inventory_workspaces import _inventory
from app.services.inventory_scope import InventoryScope, current_inventory
from app.services.items_repo import list_items
from app.services.personalization.repository import search_context
from app.services.resource_access import begin_actor
from app.services.world_chat import directory, in_inventory


def digest(value):
    return hashlib.sha256(str(value).encode()).hexdigest()[:20]


def save(path, data):
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, ensure_ascii=False))
    tmp.replace(path)


def capture(target):
    os.umask(0o077)
    recent = sql(CASES)
    direct = sql(
        """SELECT json_build_object('receipt',activity_id,'inventory',inventory_id,'actor',metadata->>'actor_id',
      'raw',metadata->>'query','parsed',metadata->'parsed','hits',metadata->'results','at',created_at)
      FROM activity_log WHERE event_type='search_items' AND created_at>=now()-interval '30 days' ORDER BY created_at,activity_id"""
    )
    dates = {
        r["id"]: r["at"]
        for r in sql("""SELECT json_build_object('id',id,'at',created_at) FROM messages
      WHERE role='assistant' AND created_at>=now()-interval '30 days'""")
    }
    days = sql(
        """SELECT json_build_object('day',event_day,'type',event_type,'n',count(*)) FROM
      (SELECT (occurred_at AT TIME ZONE 'America/Los_Angeles')::date AS event_day,event_type FROM personalization_events
      WHERE occurred_at>=now()-interval '30 days' AND event_type LIKE 'inventory.search_%') s GROUP BY event_day,event_type ORDER BY event_day"""
    )
    clicks = {
        str(v["receipt"]): v["items"]
        for v in sql("""SELECT json_build_object('receipt',metadata->>'receipt',
      'items',json_agg(DISTINCT metadata->>'item_id')) FROM activity_log WHERE event_type='search_result_opened'
      AND created_at>=now()-interval '30 days' GROUP BY metadata->>'receipt'""")
    }
    cases, unavailable, snapshots = [], [], {}
    keep = (
        "item_id",
        "name",
        "part_number",
        "sku",
        "barcode",
        "brand",
        "category",
        "subcategory",
        "description",
        "notes",
        "tags",
        "location",
        "purchase_source",
        "import_data",
    )
    for route, history in [("ask", recent), ("direct", direct)]:
        for c in history:
            rid = digest(c["receipt"])
            query = c.get("raw") or c.get("query")
            if (
                not query
                or not c.get("actor")
                or (
                    route == "ask"
                    and (
                        c["scoped"]
                        or not c["world"]
                        or any(not o.get("read_only") for o in c["ops"])
                    )
                )
            ):
                unavailable.append(rid)
                continue
            actor = c["actor"]
            begin_actor(actor)
            key = digest((route, actor, c.get("world") or c.get("inventory")))
            if key not in snapshots:
                t = perf_counter()
                groups = []

                def collect(owner):
                    context = search_context() or {}
                    rows = [
                        {k: r.get(k) for k in keep if k in r}
                        for r in list_items(user_id=owner)
                    ]
                    groups.append(
                        [rows, context.get("aliases", []), context.get("scores", {})]
                    )

                try:
                    if route == "ask":
                        for i in directory(actor, c["world"])["inventories"]:
                            with in_inventory(
                                actor, c["world"], i["inventory_id"]
                            ) as inv:
                                collect(inv["owner_user_id"])
                    else:
                        i = _inventory(c["inventory"], actor)
                        token = current_inventory.set(
                            InventoryScope(
                                c["inventory"],
                                actor,
                                i["owner_user_id"],
                                i["team_id"],
                                i["role"],
                            )
                        )
                        try:
                            collect(i["owner_user_id"])
                        finally:
                            current_inventory.reset(token)
                except HTTPException as exc:
                    if exc.status_code not in (403, 404):
                        raise
                    unavailable.append(rid)
                    continue
                snapshots[key] = {
                    "groups": groups,
                    "read_ms": 1000 * (perf_counter() - t),
                }
            links = [r["id"] for r in c.get("links") or [] if r.get("kind") == "item"]
            cases.append(
                dict(
                    case=rid,
                    route=route,
                    scope=key,
                    q=query,
                    at=c.get("at") or dates[c["receipt"]],
                    filters=c.get("parsed") or {},
                    clicked=clicks.get(str(c["receipt"]), []),
                    links=links,
                    live_hits=c.get("hits"),
                    live_reply_ms=c.get("original_reply_ms"),
                )
            )
    save(
        target, dict(cases=cases, snapshots=snapshots, excluded=unavailable, days=days)
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("path", type=Path)
    capture(parser.parse_args().path)
