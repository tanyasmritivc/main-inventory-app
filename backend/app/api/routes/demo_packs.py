"""Explicitly opt-in, account-scoped inventory demos."""
import json
from pathlib import Path
from uuid import UUID

import httpx
from fastapi import APIRouter, Depends, HTTPException, Request
from fastapi.security import HTTPAuthorizationCredentials
from pydantic import BaseModel

from app.core.auth import AuthenticatedUser, bearer_scheme, get_current_user
from app.core.config import get_settings
from app.core.limiter import limiter
from app.services.items_repo import invalidate_inventory_cache

router = APIRouter(prefix="/demo-packs", tags=["Demo packs"])
definitions = json.loads((Path(__file__).parents[2] / "services/demo_packs.json").read_text())
catalog = {key: json.dumps(rows, separators=(",", ":")) for key, rows in definitions.items()}


class InstalledPack(BaseModel):
    space: str
    space_id: UUID
    inventory_id: UUID
    created: int
    already_installed: bool


@router.post("/{pack_key}/install", response_model=InstalledPack)
@limiter.limit("10/minute")
async def install(request: Request, pack_key: str,
                  user: AuthenticatedUser = Depends(get_current_user),
                  credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme)):
    if pack_key not in catalog:
        raise HTTPException(404, "Demo not found.")
    settings = get_settings()
    url = str(settings.supabase_url).rstrip("/") + "/rest/v1/rpc/findez_install_demo_pack"
    # Only the caller's session reaches PostgREST. Never use the admin client here.
    try:
        async with httpx.AsyncClient(timeout=18) as client:
            response = await client.post(url, headers={
                "apikey": settings.supabase_anon_key,
                "Authorization": "Bearer " + credentials.credentials,
            }, json={"p_pack": pack_key, "p_catalog": catalog[pack_key]})
    except httpx.RequestError:
        raise HTTPException(503, "Demo setup could not be confirmed. Retry safely.") from None
    if response.status_code in (401, 403):
        raise HTTPException(response.status_code, "Your account cannot install this demo.")
    if response.is_error:
        try:
            code = response.json().get("code")
        except (ValueError, AttributeError):
            code = None
        if code == "23514":
            raise HTTPException(409, "There is not enough room in your inventory for this demo.")
        raise HTTPException(503, "Demo setup could not be confirmed. Retry safely.")
    receipt = InstalledPack.model_validate(response.json())
    invalidate_inventory_cache(user.user_id)
    return receipt
