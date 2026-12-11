"""Authenticated, reviewed imports. Provider adapters share one write boundary."""
import hashlib
import logging
from datetime import datetime, timezone, timedelta
from typing import Literal
from uuid import UUID, NAMESPACE_URL, uuid5

from fastapi import APIRouter, Depends, File, Form, HTTPException, Request, UploadFile
from fastapi.responses import Response
from starlette.concurrency import run_in_threadpool
from pydantic import BaseModel, ConfigDict, Field, StrictInt
from app.core.auth import AuthenticatedUser, get_current_user
from app.core.limiter import limiter
from app.core.config import get_settings
from app.services.usage_service import FREE_LIMITS, PRO_LIMITS, resolve_effective_plan
from app.services.limits import TEAM_PLAN_LIMITS
from app.api.routes.imports import _resolve_import_target
from app.services.connector_tables import FIELDS, parse_source, review_table, match_bom, shortage_csv, safe_filename
from app.services.inventory_scope import current_inventory
from app.services.items_repo import list_items, invalidate_inventory_cache
from app.services.supabase_client import get_supabase_raw, get_supabase_admin
from app.services.spreadsheet_import import MAX_IMPORT_BYTES
from app.services.limits import check_item_limit
from app.services.project_kits_service import _list_reservations
from app.services.direct_spreadsheet import automatic_rows
from app.services.space_sheet_review import FIELDS as SHEET_FIELDS, IDENTITY, make_plan, prepare_review_rows, review_digest

router = APIRouter(tags=['connectors'])
logger = logging.getLogger(__name__)


class MappingRequest(BaseModel):
    model_config = ConfigDict(extra='forbid')
    revision: int = Field(ge=0)
    sheet: int = Field(ge=0, le=19)
    columns: dict[str, StrictInt]
    category: str = Field(default='Supplies', min_length=1, max_length=100)
    quantity: int = Field(default=1, ge=0, le=100000)


class CommitRequest(BaseModel):
    model_config = ConfigDict(extra='forbid')
    revision: int = Field(ge=0)
    decisions: dict[str, Literal['create', 'skip', 'create_duplicate']] = Field(max_length=5000)
    retry_failed: bool = False


def _import_quota(actor):
    # Limits come from the server's existing plan model, never from the client.
    if get_settings().pilot_mode:
        return {}
    plan, team = resolve_effective_plan(actor)
    if team:
        return {'team_id': team, 'limit': TEAM_PLAN_LIMITS['imports_per_period']}
    limits = PRO_LIMITS if plan in ('pro', 'team_member') else FREE_LIMITS
    return {'limit': limits['spreadsheet_import']}


def _session(session_id, actor, *, include_tables=False):
    rows = get_supabase_raw().table('connector_import_sessions').select('*' if include_tables else 'id,actor_id,owner_id,inventory_id,share_id,location,filename,kind,review,mapping,decisions,receipts,revision,status,expires_at').eq('id', str(session_id)).eq('actor_id', actor).limit(1).execute().data or []
    if not rows:
        raise HTTPException(404, 'Import not found.')
    s = rows[0]
    scope = current_inventory.get()
    if scope and scope.inventory_id != s['inventory_id']:
        raise HTTPException(404, 'Import not found in this inventory.')
    authorized = get_supabase_raw().rpc('findez_connector_authorized', {'p_session': s['id'], 'p_actor': actor}).execute().data
    if authorized is not True:
        raise HTTPException(403, 'You no longer have access to this import destination.')
    return s


def _locations(s):
    query = get_supabase_admin().table('spaces').select('id,name,inventory_id').eq('inventory_id', s['inventory_id'])
    if s.get('share_id'):
        query = query.eq('name', s['location'])
    return query.order('id').limit(1000).execute().data or []


def _inventory(s):
    invalidate_inventory_cache(s['owner_id'])
    return [i for i in list_items(user_id=s['owner_id']) if i.get('inventory_id') == s['inventory_id']
            and (not s.get('share_id') or i.get('location') == s['location'])]


def _public(s, *, include_tables=False, include_rows=True):
    receipts = s.get('receipts') or {}
    counts = {status: sum(r.get('status') == status for r in receipts.values()) for status in ('imported', 'skipped', 'failed')}
    rows = s.get('review') or []
    result = {k: s.get(k) for k in ('id', 'filename', 'kind', 'location', 'revision', 'status', 'mapping', 'decisions')}
    if include_rows:
        result['rows'] = rows
    result.update(receipts=receipts, counts={**counts, 'total': len(rows),
                  'pending': len(rows)-len(receipts), 'duplicates': sum(bool(r['duplicates'] or r['duplicate_rows']) for r in rows)})
    if include_tables:
        result['sheets'] = [{ 'name': t['name'], 'headers': t['headers'], 'row_count': len(t['rows']),
                            'sample': t['rows'][:5], 'suggested_mapping': t['suggested_mapping'], 'warnings': t['warnings']}
                           for t in s['tables']]
        result['fields'] = list(FIELDS) + (['exclude'] if s['kind'] == 'bom' else [])
    return result


@router.get('/connectors')
def connector_status(user: AuthenticatedUser = Depends(get_current_user)):
    return {'connectors': [
        {'id': 'spreadsheet', 'name': 'CSV, Excel & JSON', 'status': 'available', 'action': 'upload'},
        {'id': 'bom', 'name': 'KiCad / Fusion BOM', 'status': 'available', 'action': 'upload'},
    ]}


@router.post('/connectors/imports')
@limiter.limit('5/minute')
async def upload_source(request: Request, file: UploadFile = File(...), location: str = Form(...),
                        kind: Literal['inventory', 'bom'] = Form('inventory'), share_id: str | None = Form(None),
                        direct: bool = Form(False), space_id: UUID | None = Form(None),
                        intent: Literal['update', 'receive', 'separate'] | None = Form(None),
                        operation_id: UUID | None = Form(None),
                        user: AuthenticatedUser = Depends(get_current_user)):
    owner, location = _resolve_import_target(requesting_user_id=user.user_id, location=location, share_id=share_id)
    scope = current_inventory.get()
    if scope:
        if not scope.can_edit:
            raise HTTPException(403, 'You have view-only access to this inventory.')
        owner = scope.owner_id
    query = get_supabase_admin().table('spaces').select('id,name,inventory_id,user_id').eq('user_id', owner)
    if scope:
        query = query.eq('inventory_id', scope.inventory_id)
    query = query.eq('id', str(space_id)) if space_id else query.eq('name', location)
    places = query.limit(2).execute().data or []
    if len(places) != 1 or not places[0].get('inventory_id'):
        raise HTTPException(422, 'Select an existing Space in a single inventory before importing.')
    inv = places[0]['inventory_id']
    if share_id and places[0]['name'] != location:
        raise HTTPException(403, 'Choose the shared Space for this import.')
    location = places[0]['name']
    if direct and kind != 'inventory':
        raise HTTPException(422, 'Direct import is available for inventory files only.')
    raw = await file.read(MAX_IMPORT_BYTES + 1)
    filename = safe_filename(file.filename or '')
    try:
        tables = await run_in_threadpool(parse_source, raw, filename, file.content_type, direct=direct)
    except ValueError as exc:
        raise HTTPException(413 if len(raw) > MAX_IMPORT_BYTES else 422, str(exc)) from exc
    digest = hashlib.sha256(raw).hexdigest()
    identity = f'findez:import:{user.user_id}:{inv}:{location}:{share_id}:{kind}:{digest}'
    if direct:
        identity += f":direct:{places[0]['id']}"
    if intent:
        if not direct or not operation_id:
            raise HTTPException(422, 'Choose an import purpose and destination.')
        identity += f":review:{intent}:{operation_id}"
    session_id = str(uuid5(NAMESPACE_URL, identity))
    client = get_supabase_raw()
    existing = client.table('connector_import_sessions').select('id,decisions,expires_at,revision').eq('id', session_id).eq('actor_id', user.user_id).execute().data
    if existing and direct and existing[0]['decisions'] is None:
        # Renew an untouched direct import without changing its identity, rows,
        # revision or receipts. A concurrent commit cannot be reset by re-upload.
        client.table('connector_import_sessions').update({
            'expires_at': (datetime.now(timezone.utc)+timedelta(days=7)).isoformat(),
        }).eq('id', session_id).eq('actor_id', user.user_id).is_('decisions', 'null').execute()
    if existing and not direct and existing[0]['decisions'] is None and datetime.fromisoformat(existing[0]['expires_at'].replace('Z', '+00:00')) < datetime.now(timezone.utc):
        # A new upload renews only an uncommitted draft. Old previews become stale.
        client.table('connector_import_sessions').update({
            'review': [], 'mapping': {}, 'status': 'draft', 'revision': existing[0]['revision'] + 1,
            'expires_at': (datetime.now(timezone.utc) + timedelta(days=7)).isoformat(),
        }).eq('id', session_id).eq('actor_id', user.user_id).eq('revision', existing[0]['revision']).is_('decisions', 'null').execute()
    if not existing:
        payload = {'id': session_id, 'actor_id': user.user_id, 'owner_id': owner, 'inventory_id': inv,
                   'share_id': share_id, 'location': location, 'filename': filename, 'source_hash': digest, 'kind': kind, 'tables': tables}
        if direct:
            try:
                if intent:
                    rows = prepare_review_rows(tables, filename, places[0], _sheet_items(inv, places[0]['id'], location), mode=intent)
                else:
                    rows = automatic_rows(tables, filename=filename, destination=places[0])
            except ValueError as exc:
                raise HTTPException(422, str(exc)) from exc
            payload.update(review=rows, revision=1, status='review', mapping={'direct': True, 'space_id': places[0]['id']})
        if intent:
            payload['mapping'].update(intent=intent, direct=False)
        try:
            client.table('connector_import_sessions').insert(payload).execute()
        except Exception:
            # Reconcile a duplicate/lost response; never replace an existing session.
            if not client.table('connector_import_sessions').select('id').eq('id', session_id).eq('actor_id', user.user_id).execute().data:
                raise HTTPException(503, 'The file could not be retained. Please retry.')
    if intent:
        return {'id': session_id}
    return _public(_session(session_id, user.user_id, include_tables=True), include_tables=True)


@router.post('/connectors/imports/{session_id}/import')
@limiter.limit('30/minute')
def import_direct(request: Request, session_id: UUID, user: AuthenticatedUser = Depends(get_current_user)):
    s = _session(session_id, user.user_id)
    if not (s.get('mapping') or {}).get('direct') or s['kind'] != 'inventory':
        raise HTTPException(409, 'Upload the file again to start a direct import.')
    # One choice per source row, including repeated rows. Existing durable RPC
    # receipts make each batch and lost-response retry idempotent.
    choices = {str(row['index']): 'create_duplicate' for row in s['review']}
    return commit_import.__wrapped__(request=request, session_id=session_id,
        payload=CommitRequest(revision=s['revision'], decisions=choices, retry_failed=s['status'] == 'complete'), user=user)


@router.get('/connectors/imports/{session_id}')
def get_import(session_id: UUID, user: AuthenticatedUser = Depends(get_current_user)):
    return _public(_session(session_id, user.user_id, include_tables=True), include_tables=True)


@router.post('/connectors/imports/{session_id}/preview')
def preview_import(session_id: UUID, payload: MappingRequest, user: AuthenticatedUser = Depends(get_current_user)):
    s = _session(session_id, user.user_id, include_tables=True)
    if (s.get('mapping') or {}).get('intent'):
        raise HTTPException(409, 'Use the Space change preview for this sheet.')
    if s['decisions'] is not None or s['revision'] != payload.revision:
        raise HTTPException(409, 'This import has changed or already started. Reload its results.')
    if datetime.fromisoformat(s['expires_at'].replace('Z', '+00:00')) < datetime.now(timezone.utc):
        raise HTTPException(410, 'This preview expired. Upload the source file again to review it.')
    if payload.sheet >= len(s['tables']):
        raise HTTPException(422, 'Choose an existing worksheet.')
    try:
        rows = review_table(s['tables'][payload.sheet], filename=s['filename'], columns=payload.columns,
                            defaults={'category': payload.category, 'quantity': payload.quantity, 'location': s['location']},
                            inventory=_inventory(s), locations=_locations(s), bom=s['kind']=='bom')
    except ValueError as exc:
        raise HTTPException(422, str(exc)) from exc
    updated = get_supabase_raw().table('connector_import_sessions').update({
        'mapping': payload.model_dump(), 'review': rows, 'revision': s['revision']+1, 'status': 'review',
    }).eq('id', s['id']).eq('actor_id', user.user_id).eq('revision', payload.revision).is_('decisions', 'null').execute().data
    if not updated:
        raise HTTPException(409, 'This import changed. Reload before reviewing again.')
    return _public(updated[0], include_tables=True)


@router.post('/connectors/imports/{session_id}/commit')
@limiter.limit('30/minute')
def commit_import(request: Request, session_id: UUID, payload: CommitRequest, user: AuthenticatedUser = Depends(get_current_user)):
    s = _session(session_id, user.user_id)
    if (s.get('mapping') or {}).get('intent'):
        raise HTTPException(409, 'Confirm the previewed Space changes first.')
    if s['kind'] != 'inventory':
        raise HTTPException(422, 'BOM analysis does not create inventory.')
    if s['revision'] != payload.revision or s['status'] == 'draft':
        raise HTTPException(409, 'Review the latest preview before importing.')
    if s['decisions'] is not None and s['decisions'] != payload.decisions:
        raise HTTPException(409, 'This import already started with different choices.')
    expected = {str(r['index']) for r in s['review']}
    if set(payload.decisions) != expected:
        raise HTTPException(422, 'Choose an action for every row.')
    for r in s['review']:
        choice = payload.decisions[str(r['index'])]
        if choice != 'skip' and r['errors']:
            raise HTTPException(422, 'Exclude invalid rows before importing.')
        if choice == 'create' and (r['duplicates'] or r['duplicate_rows']):
            raise HTTPException(422, 'Review duplicate rows before importing.')
    limit = check_item_limit(s['owner_id'])['limit']
    try:
        receipt = get_supabase_raw().rpc('findez_commit_connector_import', {
            'p_actor': user.user_id, 'p_session': s['id'], 'p_revision': payload.revision,
            'p_decisions': payload.decisions, 'p_item_limit': limit, 'p_retry_failed': payload.retry_failed,
            'p_quota': _import_quota(user.user_id),
        }).execute().data
        if not isinstance(receipt, dict) or receipt.get('id') != s['id'] or receipt.get('status') not in ('complete', 'importing'):
            raise ValueError('Unverified receipt')
    except Exception as exc:
        if getattr(exc, 'message', '') == 'CONNECTOR_IMPORT_LIMIT':
            raise HTTPException(403, 'Your monthly import allowance has been used. No rows were saved by this request.') from exc
        # Return no invented success when the network loses a response. The same
        # session can be fetched/retried; receipts and writes commit together.
        logger.warning('connector_commit_unconfirmed session=%s', s['id'])
        raise HTTPException(503, 'The result could not be confirmed. Retry this import safely.')
    invalidate_inventory_cache(s['owner_id'])
    return _public({**s, **receipt, 'decisions': payload.decisions}, include_rows=False)


@router.get('/connectors/imports/{session_id}/bom')
def analyze_import(session_id: UUID, export: bool = False, user: AuthenticatedUser = Depends(get_current_user)):
    s = _session(session_id, user.user_id)
    if s['kind'] != 'bom' or not s['review']:
        raise HTTPException(422, 'Map and review a BOM first.')
    rows = match_bom(s['review'], _inventory(s), _list_reservations())
    if export and any(r['errors'] for r in s['review']):
        raise HTTPException(422, 'Correct invalid BOM rows before exporting a complete purchasing list.')
    if export:
        return Response(shortage_csv(rows), media_type='text/csv', headers={'Content-Disposition': 'attachment; filename="findez-shortages.csv"'})
    return {'items': rows, 'purchasing_csv': shortage_csv(rows), 'invalid_rows': sum(bool(r['errors']) for r in s['review']),
            'excluded_rows': sum(bool(r.get('excluded')) for r in s['review'])}


class SheetConfirmation(BaseModel):
    digest: str = Field(pattern=r'^[a-f0-9]{64}$')
    skip: set[int] = Field(default_factory=set, max_length=5000)


def _sheet_items(inventory_id, space_id, location):
    db = get_supabase_admin()
    items = []
    fields = ','.join(('item_id', 'space_id', 'location', 'import_data', 'catalog_id', *SHEET_FIELDS))
    for legacy in (False, True):
        offset = 0
        while True:
            q = db.table('items').select(fields).eq('inventory_id', inventory_id)
            q = q.is_('space_id', 'null') if legacy else q.eq('space_id', space_id)
            batch = q.order('item_id').range(offset, offset + 499).execute().data or []
            items.extend(i for i in batch if not legacy or (i.get('location') or '').strip().lower() == location.strip().lower())
            if len(batch) < 500:
                break
            offset += len(batch)
    return items


def _sheet_plan(s):
    mapping = s['mapping']
    if mapping.get('intent') not in ('update', 'receive', 'separate'):
        raise HTTPException(409, 'Choose how to import this sheet first.')
    db = get_supabase_admin()
    space_id = mapping['space_id']
    places = db.table('spaces').select('id,name').eq('inventory_id', s['inventory_id']).eq('id', space_id).execute().data
    if not places or places[0]['name'] != s['location']:
        raise HTTPException(409, 'The destination changed. Reopen this import.')
    items = _sheet_items(s['inventory_id'], space_id, s['location'])
    plan = make_plan(s['review'], items, mapping['intent'])
    return plan, items, review_digest(s['id'], mapping['intent'], plan)


@router.post('/connectors/imports/{session_id}/changes')
def preview_sheet_changes(session_id: UUID, user: AuthenticatedUser = Depends(get_current_user)):
    s = _session(session_id, user.user_id)
    plan, _, digest = _sheet_plan(s)
    return {'digest': digest, 'rows': [{k: v for k, v in row.items() if k not in ('patch', 'before', 'item_id')} for row in plan]}


@router.post('/connectors/imports/{session_id}/apply-changes')
@limiter.limit('15/minute')
def apply_sheet_changes(request: Request, session_id: UUID, payload: SheetConfirmation, user: AuthenticatedUser = Depends(get_current_user)):
    s = _session(session_id, user.user_id)
    # Bind retry receipts to both the preview and the user's row selection.
    choice_digest = hashlib.sha256(f'{payload.digest}:{sorted(payload.skip)}'.encode()).hexdigest()
    if receipt := s['mapping'].get('sheet_receipt'):
        if receipt['digest'] == choice_digest:
            return receipt
        raise HTTPException(409, 'This sheet was already saved with different choices.')
    plan, items, digest = _sheet_plan(s)
    if digest != payload.digest:
        raise HTTPException(409, 'Inventory changed. Preview the sheet again before saving.')
    writes = []
    by_id = {i['item_id']: i for i in items}
    for row in plan:
        status = 'skip' if row['status'] == 'review' or row['index'] in payload.skip else row['status']
        line = {'index': row['index'], 'status': status}
        if status == 'update':
            patch = row['patch']
            current = by_id[row['item_id']]
            if 'brand' in patch or 'part_number' in patch:
                from app.services.catalog_service import verified_catalog_id_for_identity
                patch['catalog_id'] = verified_catalog_id_for_identity(
                    brand=patch.get('brand', current.get('brand')), part_number=patch.get('part_number', current.get('part_number')))
                row['before']['catalog_id'] = current.get('catalog_id')
            line.update(item_id=row['item_id'], patch=patch, before=row['before'])
        writes.append(line)
    try:
        receipt = get_supabase_raw().rpc('findez_apply_space_sheet', {
            'p_actor': user.user_id, 'p_session': s['id'], 'p_digest': choice_digest, 'p_rows': writes,
            'p_witness': {i['item_id']: [i.get(f) for f in IDENTITY] for i in items},
            'p_item_limit': check_item_limit(s['owner_id'])['limit'], 'p_quota': _import_quota(user.user_id),
        }).execute().data
    except Exception as exc:
        message = getattr(exc, 'message', '')
        if message == 'PREVIEW_CHANGED':
            raise HTTPException(409, 'Inventory changed. Preview the sheet again before saving.') from exc
        if message == 'CONNECTOR_IMPORT_LIMIT':
            raise HTTPException(403, 'Monthly import allowance reached. No changes were saved.') from exc
        if message == 'CREATE_FAILED':
            raise HTTPException(422, 'A new item could not be created. Check item limits and the source rows. No changes were saved.') from exc
        raise HTTPException(503, 'Save could not be confirmed. Retry this preview to check the result.') from exc
    invalidate_inventory_cache(s['owner_id'])
    return receipt
