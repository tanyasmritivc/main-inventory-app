import hashlib
import io
import logging
import re
from typing import Any
from uuid import uuid4

import anyio
import httpx
from fastapi import APIRouter, Depends, File, Form, HTTPException, Request, UploadFile
from PIL import Image

from app.core.auth import AuthenticatedUser, get_current_user
from app.core.config import get_settings
from app.core.errors import bad_gateway, bad_request, service_unavailable
from app.schemas.inventory import (
    SearchSelection,
    AddItemRequest,
    AddItemResponse,
    BarcodeLookupRequest,
    BarcodeLookupResponse,
    CatalogCompatibilityResponse,
    BulkCreateRequest,
    BulkCreateResponse,
    DeleteItemResponse,
    ExtractFromImageResponse,
    ItemPhotoMutationResponse,
    ItemPhotosResponse,
    MultiExtractFromImageResponse,
    ProcessBarcodeRequest,
    ProcessBarcodeResponse,
    SearchItemsRequest,
    SearchItemsResponse,
    UpdateItemRequest,
    UpdateItemResponse,
    VerifiedCatalogPart,
)
from app.services.catalog_service import (
    barcode_candidates,
    enrich_scan_items_from_verified_catalog,
    get_verified_catalog_part,
    get_compatible_catalog_parts,
    lookup_in_catalog,
    save_to_catalog,
)
from app.services.documents_repo import create_activity
from app.services.items_repo import (
    _merge_by_item_id,
    add_item,
    delete_item,
    search_items_basic,
    update_item,
)
from app.services.limits import (
    ChatLimitExceeded,
    ScanLimitExceeded,
    TeamSoftCapExceeded,
    check_and_increment_scan,
    check_item_limit,
)
from app.services.item_photos import (
    MAX_ITEM_PHOTO_BYTES,
    add_item_photo,
    delete_item_photo,
    list_item_photos,
)
from app.services.spaces_repo import SpaceLimitExceeded
from app.services.ai_service import (
    interpret_barcode,
    parse_search_query_to_keywords,
)
from app.services.photo_extraction import (
    PhotoExtractionError,
    extract_inventory_items,
)
from app.core.limiter import limiter
from app.services.storage import upload_image
from app.services.supabase_client import get_supabase_admin
from app.services.usage_service import (
    FREE_ITEM_LIMIT,
    check_limit,
    increment_usage,
    is_pro_user,
)
from app.services.review_queue import enqueue_uncertain_items
from app.services.capture_previews import preview_uncertain_items

router = APIRouter(tags=["inventory"])

logger = logging.getLogger(__name__)

MAX_SCAN_IMAGE_BYTES = 20 * 1024 * 1024
MAX_SCAN_IMAGE_PIXELS = 40_000_000


@router.get("/inventory/catalog/{catalog_id}", response_model=VerifiedCatalogPart)
def verified_catalog_part_route(
    catalog_id: str,
    _user: AuthenticatedUser = Depends(get_current_user),
) -> VerifiedCatalogPart:
    part = get_verified_catalog_part(catalog_id)
    if not part:
        raise HTTPException(status_code=404, detail="Verified part information was not found.")
    return VerifiedCatalogPart.model_validate(part)


@router.get(
    "/inventory/catalog/{catalog_id}/compatible",
    response_model=CatalogCompatibilityResponse,
)
def compatible_catalog_parts_route(
    catalog_id: str,
    _user: AuthenticatedUser = Depends(get_current_user),
) -> CatalogCompatibilityResponse:
    return CatalogCompatibilityResponse.model_validate(
        get_compatible_catalog_parts(catalog_id)
    )

_INVALID_NAMES = {
    "unknown",
    "unknown item",
    "n/a",
    "na",
    "none",
    "null",
}


def is_valid_result(result: dict[str, Any] | None) -> bool:
    if not isinstance(result, dict):
        return False
    raw = (result.get("name") or "").strip()
    if not raw:
        return False
    lowered = raw.lower().strip()
    if lowered in _INVALID_NAMES:
        return False
    if lowered.startswith("unknown"):
        return False
    return True


async def lookup_go_upc(barcode: str) -> dict[str, Any] | None:
    settings = get_settings()
    api_key = (settings.go_upc_api_key or "").strip()
    if not api_key:
        return None

    b = (barcode or "").strip()
    if not b:
        return None

    url = f"https://go-upc.com/api/v1/code/{b}"
    timeout = httpx.Timeout(4.0, connect=2.0)
    async with httpx.AsyncClient(timeout=timeout, follow_redirects=True) as client:
        res = await client.get(
            url,
            params={"format": "true"},
            headers={"Authorization": f"Bearer {api_key}", "User-Agent": "main-inventory-app/1.0"},
        )

    if res.status_code != 200:
        return None

    data = res.json() if res.content else {}
    if not isinstance(data, dict):
        return None

    product = data.get("product")
    if not isinstance(product, dict):
        return None

    out: dict[str, Any] = {
        "barcode": b,
        "name": (product.get("name") or "").strip(),
        "brand": (product.get("brand") or "").strip() or None,
        "category": (product.get("category") or "").strip() or None,
        "image_url": (product.get("imageUrl") or "").strip() or None,
    }
    return out if is_valid_result(out) else None


async def lookup_upcitemdb(barcode: str) -> dict[str, Any] | None:
    settings = get_settings()
    b = (barcode or "").strip()
    if not b:
        return None

    user_key = (settings.upcitemdb_user_key or "").strip()
    key_type = (settings.upcitemdb_key_type or "3scale").strip() or "3scale"
    if user_key:
        url = "https://api.upcitemdb.com/prod/v1/lookup"
        headers = {"user_key": user_key, "key_type": key_type, "User-Agent": "main-inventory-app/1.0"}
    else:
        url = "https://api.upcitemdb.com/prod/trial/lookup"
        headers = {"User-Agent": "main-inventory-app/1.0"}

    timeout = httpx.Timeout(4.0, connect=2.0)
    async with httpx.AsyncClient(timeout=timeout, follow_redirects=True) as client:
        res = await client.get(url, params={"upc": b}, headers=headers)

    if res.status_code != 200:
        return None

    data = res.json() if res.content else {}
    if not isinstance(data, dict):
        return None

    items = data.get("items")
    if not isinstance(items, list) or not items:
        return None
    first = items[0]
    if not isinstance(first, dict):
        return None

    images = first.get("images")
    image_url = None
    if isinstance(images, list) and images:
        image_url = str(images[0]).strip() or None

    out: dict[str, Any] = {
        "barcode": b,
        "name": (first.get("title") or "").strip(),
        "brand": (first.get("brand") or "").strip() or None,
        "category": (first.get("category") or "").strip() or None,
        "image_url": image_url,
    }
    return out if is_valid_result(out) else None


async def lookup_openfoodfacts(barcode: str) -> dict[str, Any] | None:
    b = (barcode or "").strip()
    if not b:
        return None

    url = f"https://world.openfoodfacts.org/api/v0/product/{b}.json"
    timeout = httpx.Timeout(4.0, connect=2.0)
    async with httpx.AsyncClient(timeout=timeout, follow_redirects=True) as client:
        res = await client.get(url, headers={"User-Agent": "main-inventory-app/1.0"})

    if res.status_code != 200:
        return None

    data = res.json() if res.content else {}
    if not isinstance(data, dict) or data.get("status") != 1:
        return None

    product = data.get("product")
    if not isinstance(product, dict):
        return None

    name = (
        product.get("product_name")
        or product.get("product_name_en")
        or product.get("generic_name")
        or product.get("generic_name_en")
        or ""
    ).strip()
    brand = (product.get("brands") or "").strip() or None
    category = (product.get("categories") or "").strip() or None
    image_url = (product.get("image_url") or product.get("image_front_url") or "").strip() or None

    out: dict[str, Any] = {
        "barcode": b,
        "name": name,
        "brand": brand,
        "category": category,
        "image_url": image_url,
    }
    return out if is_valid_result(out) else None


def _convert_to_jpeg(image_bytes: bytes, filename: str) -> tuple[bytes, str]:
    if filename.lower().endswith(".heic"):
        try:
            img = Image.open(io.BytesIO(image_bytes))
            output = io.BytesIO()
            img.convert("RGB").save(output, format="JPEG", quality=85)
            return output.getvalue(), "converted.jpg"
        except Exception:
            pass
    return image_bytes, filename


def _prepare_scan_image(image_bytes: bytes, filename: str) -> tuple[bytes, str]:
    try:
        # Check the compressed source before any conversion loads its full
        # pixel buffer into memory.
        with Image.open(io.BytesIO(image_bytes)) as image:
            width, height = image.size
            if width <= 0 or height <= 0 or width * height > MAX_SCAN_IMAGE_PIXELS:
                raise ValueError("invalid dimensions")
            image.verify()
    except (OSError, ValueError, Image.DecompressionBombError) as exc:
        raise bad_request("Upload a valid photo smaller than 40 megapixels.") from exc
    return _convert_to_jpeg(image_bytes, filename)


def _check_not_viewer_for_team_write(requesting_user_id: str, target_user_id: str) -> None:
    """
    If target_user_id differs from requesting_user_id (i.e. write resolves to another
    user's space) AND requesting_user_id holds a viewer role in any team, raise 403.
    Fails open on DB error so a connectivity blip never blocks a non-viewer.
    """
    if target_user_id == requesting_user_id:
        return
    try:
        from app.services.teams_repo import is_viewer_in_any_team
        if is_viewer_in_any_team(user_id=requesting_user_id):
            raise HTTPException(
                status_code=403,
                detail={
                    "error": "VIEWER_ROLE",
                    "message": "Your team role is view-only and cannot add items to shared spaces.",
                },
            )
    except HTTPException:
        raise
    except Exception:
        logger.exception("Failed to check viewer write permission for user=%s", requesting_user_id)


def _resolve_owner_for_joined_space(requesting_user_id: str, location: str) -> str:
    """Return the space owner's user_id if location is a joined edit-access space, else requesting_user_id."""
    from app.services.inventory_scope import current_inventory
    if current_inventory.get() or not location or not location.strip():
        return requesting_user_id
    try:
        client = get_supabase_admin()
        memberships = client.table("team_members").select("share_id").eq(
            "member_user_id", requesting_user_id
        ).execute()
        share_ids = [m["share_id"] for m in (memberships.data or [])]
        if not share_ids:
            return requesting_user_id
        shares = client.table("team_shares").select(
            "owner_user_id, share_name, permission"
        ).in_("share_id", share_ids).eq("is_active", True).execute()
        location_lower = location.strip().lower()
        for share in (shares.data or []):
            name = (share.get("share_name") or "").strip().lower()
            perm = share.get("permission") or ""
            if name == location_lower and perm == "edit":
                owner_id = share.get("owner_user_id")
                if owner_id:
                    return owner_id
    except Exception:
        logger.exception("Failed to resolve owner for joined space")
    return requesting_user_id


@router.get("/items/next-part-number")
def next_part_number(location: str, user: AuthenticatedUser = Depends(get_current_user)):
    from app.services.part_numbers import suggest
    location = location.strip()
    if not location or len(location) > 200:
        raise HTTPException(422, "Choose a Space.")
    owner = _resolve_owner_for_joined_space(user.user_id, location)
    _check_not_viewer_for_team_write(user.user_id, owner)
    return {"part_number": suggest(owner, location)}


class ManualAddItemRequest(AddItemRequest):
    suggested_part_number: bool = False


@router.post("/add_item", response_model=AddItemResponse)
def add_item_route(payload: ManualAddItemRequest, user: AuthenticatedUser = Depends(get_current_user)) -> AddItemResponse:
    limit_check = check_item_limit(user.user_id)
    if not limit_check["allowed"]:
        raise HTTPException(
            status_code=403,
            detail={
                "error": "item_limit_reached",
                "message": f"Item limit of {limit_check['limit']} reached.",
                "current": limit_check["current"],
                "limit": limit_check["limit"],
                "upgrade_required": True,
            },
        )
    try:
        item_dict = payload.model_dump(exclude={"suggested_part_number"})
        if getattr(payload, 'suggested_part_number', False):
            if not (payload.part_number or "").strip():
                raise HTTPException(422, "Choose a part number.")
            item_dict["suggested_part_number"] = True
        location = (item_dict.get("location") or "").strip()
        target_user_id = _resolve_owner_for_joined_space(user.user_id, location)
        _check_not_viewer_for_team_write(user.user_id, target_user_id)
        created = add_item(user_id=target_user_id, item=item_dict, manual_category=True)
        return AddItemResponse(item=created)
    except SpaceLimitExceeded:
        raise HTTPException(403, "FREE_TIER_SPACE_LIMIT")


@router.post("/search_items", response_model=SearchItemsResponse)
@limiter.limit("30/minute")
def search_items_route(request: Request, payload: SearchItemsRequest, user: AuthenticatedUser = Depends(get_current_user)) -> SearchItemsResponse:
    try:
        raw_query = (payload.query or "").strip()
        from app.services.inventory_scope import current_inventory
        from app.services.discovery_search import configured, eligible_query, scoped_discovery
        variant, key = configured()
        if current_inventory.get() and variant != 'off' and eligible_query(raw_query):
            parsed = {"text": raw_query, "category": None, "location": None}
            items, parsed = scoped_discovery(user.user_id, raw_query, variant, key)
        else:
            if not raw_query or (current_inventory.get() and re.fullmatch(r'(?:[A-Za-z]{1,12}[-_/][A-Za-z0-9-]*[0-9][A-Za-z0-9-]*|[0-9]{8,18})', raw_query)):
                parsed = {"text": raw_query, "category": None, "location": None}
            else:
                parsed = parse_search_query_to_keywords(query=raw_query)
            q = (parsed.get("text") or raw_query).strip()

            items = search_items_basic(user_id=user.user_id, q=q)

            # When the NL parser rewrites the query (e.g. strips "PN-" from "PN-F156"),
            # also search the raw text so identifier-like codes are never lost.
            if raw_query and q.lower() != raw_query.lower():
                raw_items = search_items_basic(user_id=user.user_id, q=raw_query)
                items = _merge_by_item_id(items, raw_items)

            category = parsed.get("category")
            location = parsed.get("location")
            if category:
                items = [i for i in items if (i.get("category") or "").lower() == str(category).lower()]
            if location:
                items = [i for i in items if (i.get("location") or "").lower() == str(location).lower()]

        from app.services.prompt_timing import record, receipt_key
        record('search_results', hits=len(items), is_query=bool(raw_query))
        receipt = None
        if raw_query or not current_inventory.get():
            try:
                activity = create_activity(
                    user_id=user.user_id,
                    summary=f"Searched inventory: {payload.query}",
                    metadata={"type": "search_items", "query": payload.query, "parsed": parsed, "results": len(items),
                                          **({"ranked_ids":[str(row["item_id"]) for row in items[:10]], "search_version":variant} if current_inventory.get() and variant!="off" else {})},
                                )
                if isinstance(activity, dict) and activity.get('activity_id'):
                    record('receipt', key=receipt_key(activity['activity_id']))
                    if current_inventory.get() and variant!='off':
                        receipt = str(activity['activity_id'])
            except Exception:
                logger.exception("Failed to write search activity")

        return SearchItemsResponse(items=items, parsed=parsed, search_receipt=receipt)
    except httpx.HTTPError:
        logger.exception("Upstream error during /search_items")
        raise service_unavailable("Search temporarily unavailable. Please try again.")
    except Exception:
        logger.exception("Agent gateway error during /search_items")
        raise bad_gateway("Search temporarily unavailable. Please try again.")


@router.post("/search_items/selection", status_code=204)
def record_selection(payload: SearchSelection, user: AuthenticatedUser = Depends(get_current_user)):
    from app.services.inventory_scope import current_inventory
    scope = current_inventory.get()
    if not scope:
        raise HTTPException(404, "Search unavailable")
    records = get_supabase_admin().table('activity_log').select('metadata').eq(
        'activity_id', str(payload.receipt)).eq('event_type','search_items').eq('inventory_id',scope.inventory_id).limit(1).execute().data
    metadata = records[0]['metadata'] if records else {}
    ranked = metadata.get('ranked_ids', [])
    if metadata.get('actor_id') != scope.actor_id or str(payload.item) not in ranked:
        raise HTTPException(404, "Search unavailable")
    create_activity(user_id=user.user_id,summary="Opened a search result",metadata={
        'type':'search_result_opened','receipt':str(payload.receipt),'item_id':str(payload.item),
        'rank':ranked.index(str(payload.item))+1,'search_version':metadata.get('search_version')})


@router.delete("/delete_item", response_model=DeleteItemResponse)
def delete_item_route(item_id: str, user: AuthenticatedUser = Depends(get_current_user)) -> DeleteItemResponse:
    ok = delete_item(user_id=user.user_id, item_id=item_id)
    return DeleteItemResponse(deleted=ok)


@router.patch("/update_item", response_model=UpdateItemResponse)
def update_item_route(payload: UpdateItemRequest, user: AuthenticatedUser = Depends(get_current_user)) -> UpdateItemResponse:
    try:
        updates = payload.model_dump(exclude_none=True)
        item_id = str(updates.pop("item_id"))
        updated = update_item(user_id=user.user_id, item_id=item_id, updates=updates, manual_category=True)
        if not updated:
            raise bad_request("No updates applied")
        return UpdateItemResponse(item=updated)
    except SpaceLimitExceeded:
        raise HTTPException(403, "FREE_TIER_SPACE_LIMIT")
    except HTTPException:
        raise
    except Exception:
        logger.exception("Unhandled error during /update_item")
        raise service_unavailable("Update temporarily unavailable. Please try again.")


@router.get("/items/{item_id}/photos", response_model=ItemPhotosResponse)
def list_item_photos_route(
    item_id: str,
    user: AuthenticatedUser = Depends(get_current_user),
) -> ItemPhotosResponse:
    try:
        _, photos = list_item_photos(user_id=user.user_id, item_id=item_id)
        return ItemPhotosResponse(photos=photos)
    except LookupError as exc:
        raise HTTPException(404, "Item not found") from exc


@router.post(
    "/items/{item_id}/photos",
    response_model=ItemPhotoMutationResponse,
)
@limiter.limit("10/minute")
async def add_item_photo_route(
    request: Request,
    item_id: str,
    file: UploadFile = File(...),
    user: AuthenticatedUser = Depends(get_current_user),
) -> ItemPhotoMutationResponse:
    raw = await file.read(MAX_ITEM_PHOTO_BYTES + 1)
    try:
        item, photos = add_item_photo(
            user_id=user.user_id,
            item_id=item_id,
            filename=file.filename or "photo.jpg",
            content=raw,
        )
        return ItemPhotoMutationResponse(item=item, photos=photos)
    except LookupError as exc:
        raise HTTPException(404, "Item not found") from exc
    except ValueError as exc:
        raise HTTPException(400, str(exc)) from exc
    except HTTPException:
        raise
    except Exception as exc:
        logger.exception("Could not add item photo")
        raise service_unavailable("Photo could not be saved. Try again.") from exc


@router.delete(
    "/items/{item_id}/photos/{photo_id}",
    response_model=ItemPhotoMutationResponse,
)
def delete_item_photo_route(
    item_id: str,
    photo_id: str,
    user: AuthenticatedUser = Depends(get_current_user),
) -> ItemPhotoMutationResponse:
    try:
        item, photos = delete_item_photo(
            user_id=user.user_id,
            item_id=item_id,
            photo_id=photo_id,
        )
        return ItemPhotoMutationResponse(item=item, photos=photos)
    except LookupError as exc:
        raise HTTPException(404, "Photo not found") from exc
    except HTTPException:
        raise
    except Exception as exc:
        logger.exception("Could not delete item photo")
        raise service_unavailable("Photo could not be deleted. Try again.") from exc


@router.post("/extract_from_image", response_model=ExtractFromImageResponse)
@limiter.limit("10/minute")
async def extract_from_image_route(
    request: Request,
    file: UploadFile = File(...),
    preview_only: bool = Form(False),
    user: AuthenticatedUser = Depends(get_current_user),
) -> ExtractFromImageResponse:
    raw = await file.read(MAX_SCAN_IMAGE_BYTES + 1)
    if not raw:
        raise bad_request("Empty file")
    if len(raw) > MAX_SCAN_IMAGE_BYTES:
        raise HTTPException(413, "Photo is too large. Choose a file under 20 MB.")

    filename = file.filename or "upload.png"
    analysis_bytes, analysis_filename = _prepare_scan_image(raw, filename)

    try:
        check_and_increment_scan(user.user_id)
    except TeamSoftCapExceeded as exc:
        raise HTTPException(
            status_code=403,
            detail={
                "error": "TEAM_SOFT_CAP",
                "feature": exc.feature,
                "current": exc.current,
                "limit": exc.limit,
                "resets_at": exc.resets_at,
                "message": f"Your team has used {exc.current} of {exc.limit} {exc.feature} for this period.",
            },
        )
    except ScanLimitExceeded as exc:
        raise HTTPException(
            status_code=403,
            detail={
                "error": "SCAN_LIMIT_REACHED",
                "daily": exc.daily,
                "current": exc.current,
                "limit": exc.limit,
                "resets_at": exc.resets_at,
                "message": (
                    f"You've reached today's {exc.limit} photo scan limit."
                    if exc.daily else
                    f"You've used all {exc.limit} photo scans for this month."
                ),
            },
        )

    source_digest = hashlib.sha256(analysis_bytes).hexdigest()
    stored = upload_image(
        user_id=user.user_id,
        filename=f"capture-{uuid4().hex}-{analysis_filename}",
        content=analysis_bytes,
    )
    try:
        data = await extract_inventory_items(
            direct_photo=True,
            filename=analysis_filename,
            image_bytes=analysis_bytes,
            content_type="image/jpeg",
            user_id=user.user_id,
            source_frame_url=stored.url,
        )
        items = enrich_scan_items_from_verified_catalog(data.get("items") or [])
    except PhotoExtractionError as exc:
        logger.warning("Photo single item extraction failed: %s", exc.public_message)
        raise HTTPException(status_code=exc.status_code, detail=exc.public_message)
    except Exception:
        logger.exception("Photo single item extraction failed (file=%s, size=%d)", file.filename, len(raw))
        raise bad_gateway("Photo analysis temporarily unavailable. Please try again.")

    try:
        prepare = preview_uncertain_items if preview_only is True else enqueue_uncertain_items
        items = prepare(
            user_id=user.user_id, source_digest=source_digest, items=items
        )
    except Exception as exc:
        logger.exception("Could not prepare an uncertain capture result")
        raise service_unavailable(
            "Photo preview could not be prepared. Please try again."
            if preview_only is True else
            "The uncertain item could not be saved for review. Please try again."
        ) from exc
    extracted = items[0] if items else {}

    return ExtractFromImageResponse(extracted=extracted, image_url=stored.url)


@router.post("/inventory/extract_from_image", response_model=MultiExtractFromImageResponse)
@limiter.limit("10/minute")
async def inventory_extract_from_image_route(
    request: Request,
    file: UploadFile = File(...),
    preview_only: bool = Form(False),
    user: AuthenticatedUser = Depends(get_current_user),
) -> MultiExtractFromImageResponse:
    raw = await file.read(MAX_SCAN_IMAGE_BYTES + 1)
    if not raw:
        raise bad_request("Empty file")
    if len(raw) > MAX_SCAN_IMAGE_BYTES:
        raise HTTPException(413, "Photo is too large. Choose a file under 20 MB.")

    filename = file.filename or "upload.png"
    analysis_bytes, analysis_filename = _prepare_scan_image(raw, filename)

    try:
        check_and_increment_scan(user.user_id)
    except TeamSoftCapExceeded as exc:
        raise HTTPException(
            status_code=403,
            detail={
                "error": "TEAM_SOFT_CAP",
                "feature": exc.feature,
                "current": exc.current,
                "limit": exc.limit,
                "resets_at": exc.resets_at,
                "message": f"Your team has used {exc.current} of {exc.limit} {exc.feature} for this period.",
            },
        )
    except ScanLimitExceeded as exc:
        raise HTTPException(
            status_code=403,
            detail={
                "error": "SCAN_LIMIT_REACHED",
                "daily": exc.daily,
                "current": exc.current,
                "limit": exc.limit,
                "resets_at": exc.resets_at,
                "message": (
                    f"You've reached today's {exc.limit} photo scan limit."
                    if exc.daily else
                    f"You've used all {exc.limit} photo scans for this month."
                ),
            },
        )

    source_digest = hashlib.sha256(analysis_bytes).hexdigest()
    stored = upload_image(
        user_id=user.user_id,
        filename=f"capture-{uuid4().hex}-{analysis_filename}",
        content=analysis_bytes,
    )

    try:
        data = await extract_inventory_items(
            direct_photo=True,
            filename=analysis_filename,
            image_bytes=analysis_bytes,
            content_type="image/jpeg",
            user_id=user.user_id,
            source_frame_url=stored.url,
        )
    except PhotoExtractionError as exc:
        logger.warning(
            "Photo inventory extraction failed (file=%s, size=%d, status=%d)",
            file.filename,
            len(analysis_bytes),
            exc.status_code,
        )
        raise HTTPException(status_code=exc.status_code, detail=exc.public_message)
    except Exception:
        logger.exception(
            "Photo inventory extraction failed unexpectedly (file=%s, size=%d)",
            file.filename,
            len(analysis_bytes),
        )
        raise HTTPException(
            status_code=503,
            detail="Photo analysis is temporarily unavailable. Please try again.",
        )

    items = enrich_scan_items_from_verified_catalog(data.get("items") or [])
    try:
        prepare = preview_uncertain_items if preview_only is True else enqueue_uncertain_items
        items = prepare(
            user_id=user.user_id, source_digest=source_digest, items=items
        )
    except Exception as exc:
        logger.exception("Could not prepare uncertain capture results")
        raise service_unavailable(
            "Photo preview could not be prepared. Please try again."
            if preview_only is True else
            "Uncertain items could not be saved for review. Please try again."
        ) from exc
    summary = data.get("summary") or {"total_detected": len(items), "categories": {}}

    if not isinstance(summary, dict):
        summary = {"total_detected": len(items), "categories": {}}

    if "total_detected" not in summary:
        summary["total_detected"] = len(items)
    if "categories" not in summary:
        summary["categories"] = {}

    try:
        create_activity(
            user_id=user.user_id,
            summary=f"Scanned image for inventory items ({len(items)} detected)",
            metadata={"type": "scan_image", "filename": file.filename, "total_detected": len(items)},
                    )
    except Exception:
        logger.exception("Failed to write scan activity")

    return MultiExtractFromImageResponse(items=items, summary=summary)


@router.post("/inventory/bulk_create", response_model=BulkCreateResponse)
def inventory_bulk_create_route(
    payload: BulkCreateRequest,
    user: AuthenticatedUser = Depends(get_current_user),
) -> BulkCreateResponse:
    items_to_insert = [i.model_dump() for i in payload.items]
    owners = {
        _resolve_owner_for_joined_space(user.user_id, (item.get('location') or '').strip())
        for item in items_to_insert if (item.get('location') or '').strip()
    }
    if len(owners) > 1:
        raise bad_request('Save to one account at a time. Your draft has not changed.')
    target_user_id = next(iter(owners), user.user_id)
    slots_remaining = None
    if not is_pro_user(target_user_id):
        try:
            client = get_supabase_admin()
            from app.services.inventory_scope import current_inventory
            if current_inventory.get():
                client = client.raw
            count_result = client.table("items").select("item_id", count="exact").eq("user_id", target_user_id).execute()
            if count_result.count is None:
                raise ValueError('Item count unavailable')
            current = count_result.count
        except Exception:
            raise service_unavailable('Your item limit could not be checked. Please try again.')
        slots_remaining = max(0, FREE_ITEM_LIMIT - current)

    try:
        from app.services.capture_save import save_capture_items
        inserted, failures = save_capture_items(user_id=target_user_id, items=items_to_insert, max_new_items=slots_remaining)

        try:
            create_activity(
                user_id=user.user_id,
                summary=f"Confirmed {len(inserted)} saved capture records",
                metadata={"type": "bulk_create", "inserted": len(inserted), "failures": len(failures)},
                            )
        except Exception:
            logger.exception("Failed to write bulk create activity")

        failed_indices = {failure['index'] for failure in failures}
        return BulkCreateResponse(
            inserted=inserted, failures=failures,
            accepted_indices=[index for index in range(len(items_to_insert)) if index not in failed_indices],
        )
    except SpaceLimitExceeded:
        raise HTTPException(403, 'FREE_TIER_SPACE_LIMIT')
    except httpx.HTTPError:
        logger.exception("Upstream error during bulk create")
        raise service_unavailable("Bulk insert temporarily unavailable. Please try again.")
    except Exception:
        logger.exception("Unhandled error during bulk create")
        raise service_unavailable("Bulk insert temporarily unavailable. Please try again.")


@router.post("/process_barcode", response_model=ProcessBarcodeResponse)
async def process_barcode_route(
    payload: ProcessBarcodeRequest,
    user: AuthenticatedUser = Depends(get_current_user),
) -> ProcessBarcodeResponse:
    limit_check = await check_limit(user.user_id, "barcode_scan")
    if not limit_check["allowed"]:
        raise HTTPException(
            status_code=403,
            detail={
                "error": "FREE_TIER_BARCODE_LIMIT",
                "used": limit_check["current"],
                "max": limit_check["limit"],
            },
        )
    guess = interpret_barcode(barcode=payload.barcode)
    await increment_usage(user.user_id, "barcode_scan")
    return ProcessBarcodeResponse(result=guess)


@router.post("/barcode_lookup", response_model=BarcodeLookupResponse)
async def barcode_lookup_route(
    payload: BarcodeLookupRequest,
    user: AuthenticatedUser = Depends(get_current_user),
) -> BarcodeLookupResponse:
    import re
    barcode = (payload.barcode or "").strip()
    if not barcode:
        raise bad_request("Missing barcode")

    from app.services.camera_barcode import internal_item_id
    barcode = internal_item_id(barcode) or barcode

    # STEP -1: UUID → FindEZ QR code, look up by item_id directly
    _UUID_RE = re.compile(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
        re.IGNORECASE,
    )
    if _UUID_RE.match(barcode):
        client = get_supabase_admin()
        qr_item = client.table("items").select(
            "item_id, name, quantity, location, category, image_url"
        ).eq("item_id", barcode).eq("user_id", user.user_id).execute()
        if qr_item.data:
            d = qr_item.data[0]
            return BarcodeLookupResponse(
                barcode=barcode,
                name=d.get("name"),
                category=d.get("category"),
                image_url=d.get("image_url"),
                found_in_inventory=True,
                existing_item={
                    "item_id": d.get("item_id"),
                    "name": d.get("name"),
                    "quantity": d.get("quantity"),
                    "location": d.get("location"),
                    "category": d.get("category"),
                    "image_url": d.get("image_url"),
                },
            )
        return BarcodeLookupResponse(
            barcode=barcode,
            name="Unknown QR Code",
            found_in_inventory=False,
        )

    limit_check = await check_limit(user.user_id, "barcode_scan")
    if not limit_check["allowed"]:
        raise HTTPException(
            status_code=403,
            detail={
                "error": "FREE_TIER_BARCODE_LIMIT",
                "used": limit_check["current"],
                "max": limit_check["limit"],
            },
        )

    client = get_supabase_admin()
    inv_check = client.table("items").select(
        "item_id, name, quantity, location, category, image_url"
    ).eq("user_id", user.user_id).in_("barcode", barcode_candidates(barcode)).execute()
    if inv_check.data:
        existing = inv_check.data[0]
        return BarcodeLookupResponse(
            barcode=barcode,
            name=existing.get("name"),
            brand=None,
            model=None,
            category=existing.get("category"),
            image_url=existing.get("image_url"),
            found_in_inventory=True,
            existing_item={
                "item_id": existing.get("item_id"),
                "name": existing.get("name"),
                "quantity": existing.get("quantity"),
                "location": existing.get("location"),
                "category": existing.get("category"),
                "image_url": existing.get("image_url"),
            },
        )

    return await lookup_barcode_product(barcode, user.user_id)


async def lookup_barcode_product(barcode: str, user_id: str) -> BarcodeLookupResponse:
    """Resolve product identity without reading any user's inventory."""
    out: dict[str, Any] | None = None

    # STEP 0: Check internal parts_catalog first
    catalog_result = lookup_in_catalog(barcode)
    if catalog_result:
        return BarcodeLookupResponse(
            barcode=barcode,
            name=(catalog_result.get("name") or "Unknown item"),
            brand=catalog_result.get("brand") or None,
            model=catalog_result.get("part_number") or None,
            category=catalog_result.get("category") or None,
            image_url=catalog_result.get("image_url") or None,
        )

    # STEP 1: Try UPCitemDB API
    try:
        out = await lookup_upcitemdb(barcode)
        if is_valid_result(out):
            save_to_catalog(barcode=barcode, data=out, source="upcitemdb")
    except Exception:
        logger.exception("UPCitemDB lookup failed")
        out = None

    # STEP 2: Try Go-UPC API
    if out is None:
        try:
            out = await lookup_go_upc(barcode)
            if is_valid_result(out):
                save_to_catalog(barcode=barcode, data=out, source="go_upc")
        except Exception:
            logger.exception("Go-UPC lookup failed")
            out = None

    # STEP 3: Try Open Food Facts API
    if out is None:
        try:
            out = await lookup_openfoodfacts(barcode)
            if is_valid_result(out):
                save_to_catalog(barcode=barcode, data=out, source="openfoodfacts")
        except Exception:
            logger.exception("OpenFoodFacts barcode lookup failed")
            out = None

    # A barcode alone is not visual evidence. Unknown products stay unknown.
    if not is_valid_result(out):
        return BarcodeLookupResponse(
            barcode=barcode,
            name="Unknown item",
            brand=None,
            model=None,
            category=None,
            image_url=None,
        )

    await increment_usage(user_id, "barcode_scan")
    return BarcodeLookupResponse(
        barcode=barcode,
        name=(out.get("name") or "Unknown item"),
        brand=out.get("brand") or None,
        model=out.get("model") if isinstance(out, dict) else None,
        category=out.get("category") or None,
        image_url=out.get("image_url") or None,
    )


@router.get("/items/{item_id}/history")
def get_item_history(
    item_id: str,
    user: AuthenticatedUser = Depends(get_current_user),
):
    from app.services.item_events_repo import get_events_for_item
    events = get_events_for_item(user_id=user.user_id, item_id=item_id, limit=50)
    return {"events": events}
