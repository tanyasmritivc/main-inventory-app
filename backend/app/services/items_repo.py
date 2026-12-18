
from app.services.prompt_timing import measurement
from datetime import datetime, timezone
import logging
import json
import re
import threading as _threading
import time
from uuid import uuid4

import httpx

from app.services.supabase_client import get_supabase_admin
from app.services.spaces_repo import SpaceLimitExceeded, count_spaces, get_or_create_space
from app.services.inventory_scope import current_inventory, inventory_cache_key
from fastapi import HTTPException


logger = logging.getLogger(__name__)

_INVENTORY_CACHE: dict[str, tuple[list, float]] = {}
_CACHE_LOCK = _threading.Lock()
_CACHE_TTL = 60  # seconds


def _get_cached_inventory(user_id: str) -> list | None:
    with _CACHE_LOCK:
        entry = _INVENTORY_CACHE.get(inventory_cache_key(user_id))
        if entry and (time.time() - entry[1]) < _CACHE_TTL:
            return entry[0]
    return None


def _set_cached_inventory(user_id: str, items: list) -> None:
    with _CACHE_LOCK:
        _INVENTORY_CACHE[inventory_cache_key(user_id)] = (items, time.time())


def invalidate_inventory_cache(user_id: str) -> None:
    with _CACHE_LOCK:
        for key in list(_INVENTORY_CACHE):
            if key == user_id or ':' in key:
                _INVENTORY_CACHE.pop(key, None)


def _singularize_word(word: str) -> str:
    w = (word or "").strip().lower()
    if len(w) <= 3:
        return w
    if w.endswith("ies") and len(w) > 3:
        return w[:-3] + "y"
    if w.endswith("ches") or w.endswith("shes"):
        return w[:-2]
    if w.endswith("xes") or w.endswith("ses") or w.endswith("zes"):
        if not w.endswith("sses"):
            return w[:-2]
    if w.endswith("s") and not w.endswith("ss"):
        return w[:-1]
    return w


def _normalize_item_name(raw: str) -> str:
    s = (raw or "").strip().lower()
    if not s:
        return ""
    s = re.sub(r"\s+", " ", s)
    parts = s.split(" ")
    if not parts:
        return ""
    parts[-1] = _singularize_word(parts[-1])
    return " ".join(p for p in parts if p).strip()


def _normalize_location(raw: str) -> str:
    s = (raw or "").strip()
    if not s:
        return ""
    return s.title()


def _normalize_category(raw: str) -> str:
    s = (raw or "").strip().lower()
    if not s or s == "unsorted":
        return "Other"

    if any(keyword in s for keyword in [
        "robot", "drivetrain", "gearbox", "motor controller", "mecanum",
        "sprocket", "pulley", "servo", "actuator",
    ]):
        return "Robot Parts"

    if any(keyword in s for keyword in ["hardware", "fastener", "bearing", "shaft"]):
        return "Hardware"

    if any(keyword in s for keyword in ["raw material", "extrusion", "sheet metal", "stock"]):
        return "Raw Materials"

    if any(keyword in s for keyword in ["battery", "charger"]):
        return "Batteries"

    if any(keyword in s for keyword in ["safety", "ppe", "goggle", "glove"]):
        return "Safety"

    if "tool" in s:
        return "Tools"
    
    # Food
    if any(keyword in s for keyword in [
        'food', 'grocery', 'beverage', 'snack', 'snacks',
        'nut', 'nuts', 'bar', 'bars', 'kirkland', 'cashew', 'almond', 'pecan',
    ]):
        return "Food"
    
    # Cosmetics
    if any(keyword in s for keyword in ['cosmetic', 'beauty', 'makeup', 'skincare']):
        return "Cosmetics"
    
    # Electronics
    if any(keyword in s for keyword in ['electronic', 'tech', 'gadget', 'computer', 'phone', 'appliance']):
        return "Electronics"
    
    # Clothing
    if any(keyword in s for keyword in ['clothing', 'apparel', 'fashion', 'shoe']):
        return "Clothing"
    
    # Health
    if any(keyword in s for keyword in ['health', 'medicine', 'pharma', 'supplement', 'medication']):
        return "Health"
    
    # Home
    if any(keyword in s for keyword in ['home', 'kitchen', 'furniture', 'decor', 'appliance']):
        return "Home"
    
    # Office
    if any(keyword in s for keyword in ['book', 'media', 'office', 'stationery']):
        return "Office"
    
    # Supplies
    if any(keyword in s for keyword in ['cleaning', 'household', 'supply', 'adhesive']):
        return "Supplies"
    
    # Toys
    if any(keyword in s for keyword in ['toy', 'game', 'hobby']):
        return "Toys"
    
    # Accessories -> Other
    if any(keyword in s for keyword in ['accessories', 'accessory']):
        return "Other"
    
    return "Other"


def _resolve_space_id(*, user_id: str, location: str) -> str | None:
    """Return the space id for location, creating the space row if needed."""
    loc = (location or "").strip()
    if not loc or loc.lower() == "unsorted":
        return None
    try:
        space = get_or_create_space(user_id=user_id, name=loc)
        return space.get("id") if space else None
    except SpaceLimitExceeded:
        raise
    except HTTPException:
        raise
    except Exception:
        logger.exception("Failed to resolve space for location %s", loc)
        return None


def _first_existing_match_by_normalized_name(
    *, user_id: str, normalized_name: str, location: str
) -> dict | None:
    if not normalized_name:
        return None
    words = normalized_name.split()
    if not words:
        return None
    first_word = words[0]
    try:
        supabase = get_supabase_admin()
        resp = _execute_with_retry(
            lambda: supabase.table("items")
            .select("item_id, name, quantity, location, space_id")
            .eq("user_id", user_id)
            .ilike("name", f"%{first_word}%")
            .execute()
        )
        candidates = resp.data or []
        target_location = _normalize_location(location).lower()
        for it in candidates:
            if (
                isinstance(it, dict)
                and _normalize_item_name(str(it.get("name") or "")) == normalized_name
                and _normalize_location(str(it.get("location") or "")).lower() == target_location
            ):
                return it
    except Exception:
        logger.exception("Duplicate check query failed")
    return None


def _execute_with_retry(fn, max_attempts: int = 3):
    last_error = None
    for attempt in range(1, max_attempts + 1):
        try:
            result = fn()
            return result
        except Exception as e:
            last_error = e
            if attempt < max_attempts:
                wait = 2 ** (attempt - 1)  # 1s, 2s, 4s
                logger.warning("Supabase error attempt=%d, retrying in %ss: %s", attempt, wait, e)
                time.sleep(wait)
            else:
                logger.error("Supabase failed after %d attempts: %s", max_attempts, e)
    raise last_error


@measurement('inventory_load')
def list_items(*, user_id: str) -> list[dict]:
    cached = _get_cached_inventory(user_id)
    if cached is not None:
        return cached
    supabase = get_supabase_admin()
    items = []
    if current_inventory.get():
        # PostgREST caps each response. Walk the selected inventory, with a
        # stable tie breaker, so large inventories are actually searchable.
        offset = 0
        while True:
            resp = _execute_with_retry(lambda: supabase.table("items").select("*").eq("user_id", user_id)
                .order("created_at", desc=True).order("item_id").range(offset, offset + 499).execute())
            page = resp.data or []
            items.extend(page)
            if len(page) < 500:
                break
            offset += len(page)
    else:
        resp = _execute_with_retry(
            lambda: supabase.table("items").select("*").eq("user_id", user_id).order("created_at", desc=True).execute()
        )
        items = resp.data or []
    _set_cached_inventory(user_id, items)
    return items


def _bulk_item_key(item: dict) -> str:
    key = f"{_normalize_item_name(str(item.get('name') or ''))}::{str(item.get('location') or '').strip().lower()}"
    if item.get('import_data'):
        key += '::' + json.dumps(item['import_data'], sort_keys=True, ensure_ascii=False)
    return key


def bulk_create_items(*, user_id: str, items: list[dict]) -> tuple[list[dict], list[dict]]:
    supabase = get_supabase_admin()
    inserted: list[dict] = []
    failures: list[dict] = []

    existing_items = list_items(user_id=user_id)
    existing_by_norm: dict[str, dict] = {}
    for it in existing_items or []:
        if not isinstance(it, dict):
            continue
        n = _normalize_item_name(str(it.get("name") or ""))
        if n:
            key = _bulk_item_key(it)
            if key not in existing_by_norm:
                existing_by_norm[key] = it

    now = datetime.now(timezone.utc).isoformat()
    payloads: list[dict] = []

    aggregated: dict[str, dict] = {}
    aggregated_qty: dict[str, int] = {}
    aggregated_first_idx: dict[str, int] = {}

    for idx, it in enumerate(items or []):
        name = (it.get("name") or "").strip()
        category = (it.get("category") or "").strip()
        location = (it.get("location") or "").strip()

        if not name or not category or not location:
            failures.append({"index": idx, "reason": "name, category, and location are required"})
            continue

        quantity = it.get("quantity")
        if quantity is None:
            quantity = 1
        try:
            quantity = int(quantity)
        except Exception:
            failures.append({"index": idx, "reason": "invalid quantity"})
            continue

        if quantity < 0:
            quantity = 0

        norm = _normalize_item_name(name)
        if not norm:
            failures.append({"index": idx, "reason": "invalid name"})
            continue

        if it.get('import_data'):
            norm = _bulk_item_key(it)

        if norm not in aggregated:
            aggregated[norm] = {
                "name": name,
                "category": category,
                "subcategory": it.get("subcategory"),
                "brand": it.get("brand"),
                "part_number": it.get("part_number"),
                "tags": it.get("tags"),
                "confidence": it.get("confidence"),
                "location": location,
                "image_url": it.get("image_url"),
                "barcode": it.get("barcode"),
                "purchase_source": it.get("purchase_source"),
                "notes": it.get("notes"),
                "import_data": it.get("import_data"),
                "catalog_id": None,
            }
            aggregated_qty[norm] = 0
            aggregated_first_idx[norm] = idx

        aggregated_qty[norm] = int(aggregated_qty.get(norm, 0)) + int(quantity)

    # Resolve spaces for all distinct locations before any DB writes so that
    # SpaceLimitExceeded fires before any rows are inserted.
    distinct_locations = {
        (base.get("location") or "").strip()
        for base in aggregated.values()
        if (base.get("location") or "").strip()
    }
    space_ids: dict[str, str] = {}
    for loc in distinct_locations:
        if loc.lower() == "unsorted":
            continue
        sid = _resolve_space_id(user_id=user_id, location=loc)
        if sid:
            space_ids[loc.lower()] = sid

    for norm, base in aggregated.items():
        qty = int(aggregated_qty.get(norm, 0))
        if qty < 0:
            qty = 0

        loc_key = (base.get("location") or "").strip().lower()
        resolved_space_id = space_ids.get(loc_key)

        # Verification is server-owned. Never trust catalog_match/catalog_id
        # supplied by a client, even if it originated in a prior scan response.
        from app.services.catalog_service import (
            link_verified_barcode_alias,
            verified_catalog_id_for_identity,
        )
        base["catalog_id"] = verified_catalog_id_for_identity(
            brand=base.get("brand"),
            part_number=base.get("part_number"),
        )
        if base.get("catalog_id") and base.get("barcode"):
            link_verified_barcode_alias(
                barcode=str(base["barcode"]),
                catalog_id=str(base["catalog_id"]),
            )

        existing = existing_by_norm.get(_bulk_item_key(base))
        if existing and isinstance(existing, dict):
            item_id = str(existing.get("item_id") or "")
            if not item_id:
                failures.append({"index": aggregated_first_idx.get(norm, 0), "reason": "missing item_id"})
                continue

            try:
                existing_qty = int(existing.get("quantity") or 0)
            except Exception:
                existing_qty = 0

            qty_updates: dict = {"quantity": existing_qty + qty}
            if not existing.get("space_id") and resolved_space_id:
                qty_updates["space_id"] = resolved_space_id
            if not existing.get("catalog_id") and base.get("catalog_id"):
                qty_updates["catalog_id"] = base.get("catalog_id")
            if base.get("image_url"):
                qty_updates["image_url"] = base["image_url"]
            updated = update_item(user_id=user_id, item_id=item_id, updates=qty_updates)
            inserted.append(updated or {**existing, "quantity": existing_qty + qty})
            continue

        payloads.append(
            {
                "item_id": str(uuid4()),
                "user_id": user_id,
                "created_at": now,
                "name": base.get("name") or "",
                "category": base.get("category") or "",
                "subcategory": base.get("subcategory"),
                "brand": base.get("brand"),
                "part_number": base.get("part_number"),
                "tags": base.get("tags"),
                "confidence": base.get("confidence"),
                "quantity": qty,
                "location": base.get("location") or "",
                "space_id": resolved_space_id,
                "image_url": base.get("image_url"),
                "barcode": base.get("barcode"),
                "purchase_source": base.get("purchase_source"),
                "notes": base.get("notes"),
                **({"import_data": base["import_data"]} if base.get("import_data") else {}),
                "catalog_id": base.get("catalog_id"),
            }
        )

    if not payloads:
        return (inserted, failures)

    resp = _execute_with_retry(lambda: supabase.table("items").insert(payloads).execute())
    inserted = inserted + (resp.data or [])
    invalidate_inventory_cache(user_id)
    return (inserted, failures)


def add_item(*, user_id: str, item: dict, manual_category: bool = False) -> dict:
    supabase = get_supabase_admin()

    name = (item.get("name") or "").strip()
    norm = _normalize_item_name(name)
    location = (item.get("location") or "").strip()
    existing = None if item.get("suggested_part_number") else _first_existing_match_by_normalized_name(
        user_id=user_id,
        normalized_name=norm,
        location=location,
    )
    if existing and isinstance(existing, dict):
        item_id = str(existing.get("item_id") or "")
        if item_id:
            try:
                existing_qty = int(existing.get("quantity") or 0)
            except Exception:
                existing_qty = 0
            quantity_in = item.get("quantity")
            if quantity_in is None:
                quantity_in = 1
            try:
                quantity_in = int(quantity_in)
            except Exception:
                quantity_in = 1
            if quantity_in < 0:
                quantity_in = 0

            qty_updates: dict = {"quantity": existing_qty + quantity_in}
            if manual_category and str(item.get("category") or "").strip():
                qty_updates["category"] = item["category"].strip()
            # Backfill space_id if the matched item is missing it.
            # SpaceLimitExceeded is swallowed here: the quantity bump must
            # succeed even if the space backfill cannot run.
            if not existing.get("space_id"):
                loc = (existing.get("location") or "").strip()
                if loc:
                    try:
                        space_id = _resolve_space_id(user_id=user_id, location=loc)
                    except SpaceLimitExceeded:
                        space_id = None
                    if space_id:
                        qty_updates["space_id"] = space_id
            updated = update_item(user_id=user_id, item_id=item_id, updates=qty_updates, manual_category=manual_category)
            return updated or {**existing, "quantity": existing_qty + quantity_in}

    now = datetime.now(timezone.utc).isoformat()
    payload = {
        **item,
        "item_id": str(uuid4()),
        "user_id": user_id,
        "created_at": now,
    }

    # Normalize location field
    if "location" in payload and payload["location"] is not None:
        payload["location"] = _normalize_location(str(payload["location"]))

    # Normalize category field
    if "category" in payload and payload["category"] is not None:
        category = str(payload["category"]).strip()
        payload["category"] = category if manual_category and category else _normalize_category(category)

    # Resolve space_id from location
    if not payload.get("space_id"):
        loc = (payload.get("location") or "").strip()
        if loc:
            space_id = _resolve_space_id(user_id=user_id, location=loc)
            if space_id:
                payload["space_id"] = space_id

    from app.services.catalog_service import verified_catalog_id_for_identity
    payload["catalog_id"] = verified_catalog_id_for_identity(
        brand=payload.get("brand"),
        part_number=payload.get("part_number"),
    )

    from postgrest.exceptions import APIError
    try:
        if item.get("suggested_part_number"):
            resp = supabase.table("items").insert(payload).execute()
        else:
            resp = _execute_with_retry(lambda: supabase.table("items").insert(payload).execute())
    except APIError as exc:
        if exc.code == '23505' and 'findez_part_number_taken' in str(exc):
            raise HTTPException(409, 'That part number is in use. Choose Suggest again.') from exc
        raise
    invalidate_inventory_cache(user_id)
    return (resp.data or [payload])[0]


def delete_item(*, user_id: str, item_id: str) -> bool:
    supabase = get_supabase_admin()
    resp = _execute_with_retry(lambda: supabase.table("items").delete().eq("user_id", user_id).eq("item_id", item_id).execute())
    deleted = bool(resp.data)
    if deleted:
        invalidate_inventory_cache(user_id)
    return deleted


def update_item(*, user_id: str, item_id: str, updates: dict, manual_category: bool = False) -> dict | None:
    supabase = get_supabase_admin()
    if current_inventory.get():
        # Validate before creating a location or changing any related record.
        supabase.record('items','item_id',item_id)

    allowed = {
        "name",
        "category",
        "subcategory",
        "brand",
        "part_number",
        "tags",
        "confidence",
        "quantity",
        "location",
        "space_id",
        "image_url",
        "barcode",
        "purchase_source",
        "notes",
    }

    payload = {k: v for k, v in (updates or {}).items() if k in allowed}
    if not payload:
        return None

    # Normalize location field if present
    if "location" in payload and payload["location"] is not None:
        payload["location"] = _normalize_location(str(payload["location"]))

    # Normalize category field if present
    if "category" in payload and payload["category"] is not None:
        category = str(payload["category"]).strip()
        payload["category"] = category if manual_category and category else _normalize_category(category)

    # When location changes, keep space_id consistent unless caller already set it
    if "location" in payload and "space_id" not in payload:
        loc = (payload.get("location") or "").strip()
        if loc:
            space_id = _resolve_space_id(user_id=user_id, location=loc)
            if space_id:
                payload["space_id"] = space_id

    if "brand" in payload and "part_number" in payload:
        from app.services.catalog_service import verified_catalog_id_for_identity
        payload["catalog_id"] = verified_catalog_id_for_identity(
            brand=payload.get("brand"),
            part_number=payload.get("part_number"),
        )

    try:
        resp = _execute_with_retry(
            lambda: supabase.table("items").update(payload).eq("user_id", user_id).eq("item_id", item_id).execute()
        )

        data = resp.data or []
        result = data[0] if data else None
    except Exception:
        logger.exception("Failed to update item (select fallback)")
        _execute_with_retry(lambda: supabase.table("items").update(payload).eq("user_id", user_id).eq("item_id", item_id).execute())
        resp = _execute_with_retry(
            lambda: supabase.table("items").select("*").eq("user_id", user_id).eq("item_id", item_id).maybe_single().execute()
        )
        result = resp.data if isinstance(resp.data, dict) else None

    # Flywheel: save confirmed barcode data to parts_catalog
    try:
        if updates.get("barcode"):
            from app.services.catalog_service import save_to_catalog
            save_to_catalog(
                barcode=updates["barcode"],
                data={k: updates.get(k) for k in ["name", "brand", "category", "subcategory", "part_number"]},
                source="user"
            )
    except Exception:
        pass

    invalidate_inventory_cache(user_id)
    return result


def search_items_basic(*, user_id: str, q: str) -> list[dict]:
    q = (q or "").strip()
    if not q:
        return list_items(user_id=user_id)
    if current_inventory.get():
        from app.services.personalization.repository import search_context, record_search
        from app.services.personalization.scoring import rank_rows
        context = search_context()
        ranked = rank_rows(list_items(user_id=user_id), q,
            context['aliases'] if context else [], context['scores'] if context else {})
        record_search(context, q, ranked)
        return ranked

    supabase = get_supabase_admin()
    pattern = f"%{q}%"

    resp = _execute_with_retry(
        lambda: supabase.table("items")
        .select("*")
        .eq("user_id", user_id)
        .or_(
            f"name.ilike.{pattern},"
            f"part_number.ilike.{pattern},"
            f"brand.ilike.{pattern},"
            f"category.ilike.{pattern},"
            f"subcategory.ilike.{pattern},"
            f"location.ilike.{pattern},"
            f"notes.ilike.{pattern},"
            f"purchase_source.ilike.{pattern},"
            f"barcode.ilike.{pattern}"
        )
        .order("created_at", desc=True)
        .execute()
    )

    return resp.data or []


def search_memory_candidates(*, user_id: str, terms: list[str], limit: int = 501) -> dict:
    """Search authorized pages before limiting matches, with a bounded scan.

    A SQL substring prefilter loses typos, formatting variants and imported
    fields. Scan up to 10,000 scoped records, keeping one extra match as a
    completeness sentinel. No user text enters PostgREST grammar.
    """
    from app.services.item_search import score_item, normalize
    from app.services.personalization.repository import search_context
    context = search_context()
    limit = min(max(limit, 2), 501)
    client = get_supabase_admin()
    matches = []
    text = ' '.join(terms)
    query_key = normalize(text).strip()
    alias_targets = {str(alias['item_id']) for alias in (context or {}).get('aliases', [])
                     if alias.get('confirmed_at') and normalize(str(alias.get('alias', ''))).strip() == query_key}
    alias_target = next(iter(alias_targets)) if len(alias_targets) == 1 else None
    for offset in range(0, 10000, 500):
        response = _execute_with_retry(lambda: client.table('items').select('*').eq('user_id', user_id)
            .order('created_at', desc=True).order('item_id').range(offset, offset + 499).execute())
        page = response.data or []
        for row in page:
            if score_item(row, text) or (alias_target and str(row.get('item_id')) == alias_target):
                matches.append(row)
                if len(matches) >= limit:
                    return {'items': matches[:limit - 1], 'truncated': True, '_personalization': context}
        if len(page) < 500:
            return {'items': matches, 'truncated': False, '_personalization': context}
    return {'items': matches, 'truncated': True, '_personalization': context}


def update_item_from_chat(*, user_id: str, item_id: str, updates: dict,
                          expected_item: dict | None = None) -> dict | None:
    """One compare-and-set for literal chat edits; no inferred identity/stock writes.

    The established general item editor remains unchanged. Unknown write outcomes
    are not retried, and the old snapshot cannot overwrite concurrent changes.
    """
    if not updates or set(updates) - {'name', 'category', 'location', 'notes'}:
        raise ValueError('Use the item editor for this change')
    limits = {'name': 200, 'category': 100, 'location': 200, 'notes': 2000}
    if any(not isinstance(value, str) or not value.strip() or len(value) > limits[key]
           for key, value in updates.items()):
        raise ValueError('Invalid item field')
    client = get_supabase_admin()
    rows = client.table('items').select('*').eq('user_id', user_id).eq('item_id', item_id).limit(1).execute().data or []
    if not rows:
        return None
    before = rows[0]
    compared = ('name', 'category', 'location', 'space_id', 'notes', 'quantity')
    if expected_item is not None and (expected_item.get('item_id') != item_id or any(
        expected_item.get(key) != before.get(key) for key in compared
    )):
        invalidate_inventory_cache(user_id)
        return None
    payload = dict(updates)
    if 'location' in payload:
        from app.services.spaces_repo import list_spaces
        spaces = [s for s in list_spaces(user_id=user_id)
                  if str(s.get('name') or '').casefold() == payload['location'].casefold()]
        if len(spaces) != 1:
            raise ValueError('Choose one existing space')
        payload['location'], payload['space_id'] = spaces[0]['name'], spaces[0]['id']
    if all(before.get(k) == v for k, v in payload.items()):
        return before  # A replay of the same absolute edit is already satisfied.
    query = client.table('items').update(payload).eq('user_id', user_id).eq('item_id', item_id)
    for key in compared:
        value = before.get(key)
        query = query.is_(key, 'null') if value is None else query.eq(key, value)
    try:
        result = query.execute().data or []
        return result[0] if result else None
    finally:
        invalidate_inventory_cache(user_id)


@measurement('merge_matches')
def _merge_by_item_id(primary: list[dict], secondary: list[dict]) -> list[dict]:
    """Append secondary items that are not already in primary, deduplicating by item_id."""
    seen = {i["item_id"] for i in primary if i.get("item_id")}
    return primary + [i for i in secondary if i.get("item_id") not in seen]
