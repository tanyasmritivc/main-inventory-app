"""Apply absolute stock counts from a spreadsheet within its destination Space."""

from collections import defaultdict
from decimal import Decimal, InvalidOperation
import json
import re
from uuid import NAMESPACE_URL, uuid5

from fastapi import HTTPException
from postgrest.exceptions import APIError

from app.services.catalog_service import verified_catalog_id_for_identity
from app.services.inventory_scope import current_inventory
from app.services.items_repo import invalidate_inventory_cache
from app.services.spaces_repo import get_or_create_space
from app.services.spreadsheet_import import infer_import_mapping
from app.services.supabase_client import get_supabase_admin


class StocktakeValidationError(ValueError):
    """The sheet needs a correction before its quantities can be applied."""


def _text(value):
    return '' if value is None else str(value).strip().casefold()


def _source(item):
    fields = (item.get('import_data') or {}).get('fields') or []
    headers = [str(f.get('name') or '').strip() for f in fields]
    mapping = infer_import_mapping(headers) or {}
    quantity_header = mapping.get('quantity_column')
    count_cells = [f.get('value') for h, f in zip(headers, fields) if h == quantity_header]
    # Keep unmapped dimensions such as Thread and Tooth Count in the identity.
    mapped = {v for k, v in mapping.items() if k.endswith('_column')}
    mapped.update(mapping.get('name_columns', []))
    mapped.update(mapping.get('notes_columns', []))
    dimensions = sorted((_text(h), _text(f.get('value'))) for h, f in zip(headers, fields)
                        if h not in mapped and _text(f.get('value')))
    return count_cells, dimensions


def _quantity(cells, name):
    raw = _text(cells[0]).strip('()').strip() if cells else ''
    if len(cells) <= 1 and raw in ('', 'n/a', 'na', 'missing', 'unknown', 'not counted', '-'):
        return None, 1
    # A stated lower bound can seed a new record but cannot replace a known count.
    lower_bound = re.fullmatch(r'([0-9]+)\s*\+', raw)
    try:
        value = Decimal(lower_bound[1] if lower_bound else raw)
        if (len(cells) == 1 and value.is_finite() and 0 <= value <= 2147483647
                and value == value.to_integral_value()):
            minimum = int(value)
            return (None if lower_bound else minimum), minimum
    except InvalidOperation:
        pass
    raise StocktakeValidationError(f'Check the count for {name}. Use one nonnegative whole number or leave it blank.')


def _identity(item):
    _, dimensions = _source(item)
    return (_text(item['name']), _text(item.get('brand')), _text(item.get('subcategory')), tuple(dimensions))


def _plan(rows, existing, scope_key):
    by_part, by_name = defaultdict(list), defaultdict(list)
    additions, counts, claimed = {}, {}, {}

    def index(item):
        by_name[_text(item['name'])].append(item)
        if part := _text(item.get('part_number')):
            by_part[part].append(item)

    # Some source files reuse a part number for multiple named variants.
    sheet_variants = defaultdict(set)
    for row in rows:
        if part := _text(row.get('part_number')):
            sheet_variants[part].add(_identity(row))
    for item in existing:
        index(item)
    for row in rows:
        name = row['name']
        quantity, initial_quantity = _quantity(_source(row)[0], name)
        part = _text(row.get('part_number'))
        identity = _identity(row)
        matches = by_part.get(part, []) if part else []
        repeated_part = part and (len(sheet_variants[part]) > 1 or len(matches) > 1)
        if repeated_part:
            same_variant = [it for it in matches if _identity(it) == identity]
            if matches and not same_variant and len(sheet_variants[part]) == 1:
                raise StocktakeValidationError(f'Multiple items use the part number for {name}. Check its name and variant.')
            matches = same_variant
        if not matches:
            candidates = [it for it in by_name[identity[0]] if not part or not it.get('part_number')]
            matches = [it for it in candidates if _identity(it) == identity]
            if not matches:
                # A manually entered item may lack the sheet's variant columns.
                # Only use a less specific record if there is one possible match.
                compatible = [it for it in candidates if all(
                    not a or not b or a == b for a, b in zip(_identity(it)[1:], identity[1:])
                )]
                matches = compatible
        if len(matches) > 1:
            raise StocktakeValidationError(f'Multiple items match {name}. Give each variant a unique part number.')
        row_identity = (part, identity) if repeated_part else (('part', part) if part else identity)
        if matches:
            item = matches[0]
            if part and _text(row.get('brand')) and _text(item.get('brand')) not in ('', _text(row['brand'])):
                raise StocktakeValidationError(f'{name} has a part number used by a different brand. Check the sheet before importing.')
        else:
            key = json.dumps([scope_key, row_identity], ensure_ascii=False)
            item = {**row, 'quantity': initial_quantity, 'item_id': str(uuid5(NAMESPACE_URL, 'findez:stocktake:' + key))}
            additions[item['item_id']] = item
            index(item)
        item_id = item['item_id']
        if item_id in claimed and claimed[item_id] != row_identity:
            raise StocktakeValidationError(f'Multiple sheet entries match {name}. Give each variant a unique part number.')
        claimed[item_id] = row_identity
        previous = counts.get(item_id)
        if previous is not None and quantity is not None and previous != quantity:
            raise StocktakeValidationError(f'{name} has conflicting counts. Enter one final count per item.')
        counts[item_id] = quantity if quantity is not None else previous
    return additions, counts


def apply_stocktake(*, user_id, location, items):
    db = get_supabase_admin()
    space = None if _text(location) == 'unsorted' else get_or_create_space(user_id=user_id, name=location)
    space_id = space['id'] if space else None
    existing = []
    # Include old items which predate space_id, while respecting inventory and owner filters.
    for with_id in ([True, False] if space_id else [False]):
        offset = 0
        while True:
            query = db.table('items').select('*').eq('user_id', user_id)
            if with_id:
                query = query.eq('space_id', space_id)
            else:
                query = query.is_('space_id', 'null')
            page = query.order('item_id').range(offset, offset + 499).execute().data or []
            existing.extend(it for it in page if with_id or _text(it.get('location')) == _text(location))
            if len(page) < 500:
                break
            offset += len(page)
    scope = current_inventory.get()
    additions, counts = _plan(items, existing, [scope.inventory_id if scope else user_id, space_id or 'unsorted'])
    for item_id, row in additions.items():
        row.update(user_id=user_id, space_id=space_id, quantity=counts[item_id] if counts[item_id] is not None else row['quantity'],
                   catalog_id=verified_catalog_id_for_identity(brand=row.get('brand'), part_number=row.get('part_number')))
    # Absolute updates can be resumed after an interrupted import. Deterministic new IDs
    # ensure overlapping imports cannot insert the same new identity twice.
    changes = defaultdict(list)
    for item in existing:
        qty = counts.get(item['item_id'])
        if qty is not None and item.get('quantity') != qty:
            changes[(qty, item.get('space_id'), item.get('location'))].append(item['item_id'])
    try:
        if additions:
            try:
                db.table('items').insert(list(additions.values())).execute()
            except APIError as exc:
                if exc.code == '23505':
                    raise HTTPException(409, 'Another import changed this Space. Import the sheet again to check its counts.') from exc
                raise
        for (quantity, saved_space, saved_location), ids in changes.items():
            for start in range(0, len(ids), 100):
                batch = ids[start:start + 100]
                query = db.table('items').update({'quantity': quantity}).eq('user_id', user_id)
                if saved_space:
                    query = query.eq('space_id', saved_space)
                else:
                    query = query.is_('space_id', 'null').eq('location', saved_location)
                saved = query.in_('item_id', batch).execute().data or []
                if len(saved) != len(batch):
                    raise HTTPException(409, 'The Space changed during import. Import the sheet again to check its counts.')
    finally:
        invalidate_inventory_cache(user_id)
    return len(counts), space_id
