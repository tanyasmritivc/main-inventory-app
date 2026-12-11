"""Build reviewable, field-level changes from the same parsed rows as direct import."""
from collections import Counter, defaultdict
from decimal import Decimal, InvalidOperation
import hashlib
import json
import re

from app.services.connector_tables import ALIASES
from app.services.direct_spreadsheet import EXTRA_ALIASES, automatic_rows, normalized

FIELDS = ('name', 'part_number', 'barcode', 'category', 'subcategory', 'quantity', 'brand', 'purchase_source', 'notes')
IDENTITY = ('part_number', 'barcode', 'name')


def text(value):
    return '' if value is None else str(value).strip()


def key(value):
    return text(value).casefold()


def legacy_cell_key(value):
    # Excel may export an integer cell as 6 or 6.0 between revisions.
    return re.sub(r'^([1-9][0-9]*|0)\.0+$', r'\1', key(value))


def prepare_review_rows(tables, filename, destination, existing, mode='update'):
    """Recognize a headerless revision only when saved items verify the layout."""
    rows = []
    known_headers = {normalized(alias) for field in FIELDS for alias in (*ALIASES[field], *EXTRA_ALIASES.get(field, ()))}
    for table in tables:
        headers = table['source_headers']
        raw_headers = None
        if not any(normalized(h) in known_headers for h in headers):
            layouts = defaultdict(list)
            for item in existing:
                data = item.get('import_data') or {}
                cells = data.get('fields') or []
                if data.get('sheet') == table['name'] and len(cells) == len(headers):
                    layouts[tuple(c['name'] for c in cells)].append(item)
            candidates = []
            for labels, records in layouts.items():
                # Two independent identities on the first line establish that it is data.
                matching = [r for r in records if all(legacy_cell_key(r.get(f)) and legacy_cell_key(r[f]) in {legacy_cell_key(x) for x in headers}
                                                       for f in ('name', 'part_number'))]
                if len(matching) != 1:
                    continue
                aliases = list(labels)
                anchors = {}
                for field in ('part_number', 'name'):
                    cell_positions = {i for i, val in enumerate(headers) if legacy_cell_key(val) == legacy_cell_key(matching[0][field])}
                    for i in cell_positions:
                        confirmed = {legacy_cell_key(r[field]) for r in records if legacy_cell_key(r.get(field)) and
                                     legacy_cell_key(r['import_data']['fields'][i]['value']) == legacy_cell_key(r[field])}
                        if len(confirmed) >= 2:
                            anchors[field] = i
                if len(set(anchors.values())) != 2:
                    continue
                # Require another row with the same two saved identities in the same positions.
                pairs = {(legacy_cell_key(r.get('part_number')), legacy_cell_key(r.get('name'))) for r in records if r != matching[0]}
                if not any(len(row) > max(anchors.values()) and
                           (legacy_cell_key(row[anchors['part_number']]), legacy_cell_key(row[anchors['name']])) in pairs
                           for row in table['source_rows']):
                    continue
                for field, i in anchors.items():
                    aliases[i] = field.replace('_', ' ')
                candidates.append((labels, aliases, anchors, matching[0]))
            if len(candidates) != 1:
                raise ValueError(f"{table['name']}: add a header row identifying the item and quantity columns, then preview again.")
            raw_headers, aliases, _, first_item = candidates[0]
            headers = list(headers)
            for i, previous in enumerate(first_item['import_data']['fields']):
                old = previous.get('value')
                if isinstance(old, (int, float)) and legacy_cell_key(old) == legacy_cell_key(headers[i]):
                    headers[i] = old
            first = table['row_numbers'][0] - 1 if table.get('row_numbers') else 1
            table = {**table, 'source_headers': aliases, 'row_numbers': [first, *table.get('row_numbers', [])],
                     'source_rows': [headers, *table['source_rows']],
                     'computed_rows': [headers, *table.get('computed_rows', [[] for _ in table['source_rows']])]}
        for row in automatic_rows([table], filename=filename, destination=destination, review_counts=mode != 'separate'):
            if raw_headers:
                row['mapped_headers'] = table['source_headers']
                for cell, original in zip(row['item']['import_data']['fields'], raw_headers):
                    cell['name'] = original
            row['index'] = len(rows)
            rows.append(row)
    return rows


def source_values(item, mapped_headers=None):
    cells = item['import_data']['fields']
    by_header = defaultdict(list)
    for i, cell in enumerate(cells):
        by_header[normalized(mapped_headers[i] if mapped_headers else cell['name'])].append(cell)
    values = {}
    for field in FIELDS:
        for alias in (*ALIASES[field], *EXTRA_ALIASES.get(field, ())):
            matches = by_header.get(normalized(alias), [])
            if len(matches) == 1:
                cell = matches[0]
                raw = text(cell.get('computed_value', cell.get('value')))
                if raw:
                    values[field] = raw
                break
    count = values.pop('quantity', '')
    try:
        qty = Decimal(count)
        if qty.is_finite() and qty == qty.to_integral_value() and 0 <= qty <= 100000:
            values['quantity'] = int(qty)
    except InvalidOperation:
        pass
    return values


def merge_sheet_fields(saved, incoming):
    # Keep previously imported columns, including repeated and unnamed headers.
    fields = list((saved or {}).get('fields') or [])
    positions = defaultdict(list)
    for i, cell in enumerate(fields):
        positions[key(cell['name'])].append(i)
    seen = Counter()
    differences = []
    for cell in incoming['fields']:
        header = key(cell['name'])
        occurrence = seen[header]
        seen[header] += 1
        if not text(cell.get('computed_value', cell.get('value'))):
            continue
        old = None
        if occurrence < len(positions[header]):
            i = positions[header][occurrence]
            old = fields[i]
            if old == cell:
                continue
            fields[i] = cell
        else:
            fields.append(cell)
        differences.append({'field': 'Sheet · ' + (cell['name'] or '(unnamed column)'),
                            'before': old.get('computed_value', old.get('value')) if old else None,
                            'after': cell.get('computed_value', cell.get('value'))})
    return {**(saved or incoming), 'fields': fields}, differences


def make_plan(rows, existing, mode):
    index = {field: defaultdict(set) for field in IDENTITY}
    by_id = {i['item_id']: i for i in existing}
    for item in existing:
        for field in IDENTITY:
            if value := key(item.get(field)):
                index[field][value].add(item['item_id'])
    seen = defaultdict(list)
    plan = []
    for row in rows:
        item = row['item']
        values = source_values(item, row.get('mapped_headers'))
        record = {'index': row['index'], 'sheet': item['import_data']['sheet'], 'row': row['source_row'],
                  'label': item.get('part_number') or item['name'], 'changes': [], 'status': 'new'}
        plan.append(record)
        if mode == 'separate':
            record['changes'] = [{'field': f, 'before': None, 'after': item[f]} for f in FIELDS if item.get(f) is not None]
            continue
        identifiers = [(f, key(values[f])) for f in IDENTITY[:2] if f in values]
        for identifier in identifiers or ([('name', key(values['name']))] if values.get('name') else []):
            seen[identifier].append(record)
        candidates = set().union(*(index[f][v] for f, v in identifiers))
        if not candidates and values.get('name'):
            name = key(values['name'])
            candidates = set(index['name'][name])
            if not identifiers:
                by_code = index['part_number'][name] | index['barcode'][name]
                candidates.update(by_code)
                if len(candidates) == 1 and by_code:
                    values.pop('name')  # The Name cell identifies the part; retain its description.
        if not identifiers and not values.get('name') and not candidates:
            cells = item['import_data']['fields']
            if cells and key(cells[0]['name']) and text(cells[0].get('value')):
                # Older imports named variants from the worksheet and first column.
                val = cells[0]['value']
                names = [f"{item['import_data']['sheet']} - {cells[0]['name']} {val}"]
                if isinstance(val, int):
                    names.append(names[0] + '.0')
                candidates = set().union(*(index['name'][key(n)] for n in names))
                if len(candidates) == 1:
                    record['label'] = by_id[next(iter(candidates))]['name']
        if len(candidates) > 1 or (not candidates and not any(values.get(f) for f in IDENTITY)):
            record.update(status='review', reason='A unique part number, barcode, or item name is needed.')
            continue
        if not candidates:
            if 'quantity' not in values:
                record.update(status='review', reason='Enter an exact count for this new item.')
            else:
                record['changes'] = [{'field': f, 'before': None, 'after': item[f]} for f in FIELDS if item.get(f) is not None]
            continue
        item_id = next(iter(candidates))
        saved = by_id[item_id]
        if any(key(saved.get(f)) and key(saved[f]) != v for f, v in identifiers):
            record.update(status='review', reason='The identifiers disagree with the saved item.')
            continue
        seen[('matched id', item_id)].append(record)
        if mode == 'receive':
            if 'quantity' not in values or saved['quantity'] + values['quantity'] > 2147483647:
                record.update(status='review', reason='Check the quantity to receive.')
                continue
            values = {'quantity': saved['quantity'] + values['quantity']}
        patch = {f: v for f, v in values.items() if v != saved.get(f)}
        for field in tuple(patch):
            value = patch[field]
            if isinstance(value, str) and re.fullmatch(r'\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}', value):
                if value.replace('T', ' ', 1) == saved.get(field):
                    del patch[field]
        changes = [{'field': f, 'before': saved.get(f), 'after': v} for f, v in patch.items()]
        if mode == 'update':
            merged, sheet_changes = merge_sheet_fields(saved.get('import_data'), item['import_data'])
            if sheet_changes:
                patch['import_data'] = merged
                changes.extend(sheet_changes)
        record.update(status='update' if patch else 'same', item_id=item_id, changes=changes, patch=patch,
                      before={f: saved.get(f) for f in patch})
        if 'quantity' not in values:
            record['reason'] = 'No exact count supplied. Saved quantity is kept.'
    for duplicates in seen.values():
        if len(duplicates) > 1:
            for record in duplicates:
                record.update(status='review', reason='Multiple sheet rows refer to this identifier. Review them together.', changes=[])
                record.pop('patch', None)
                record.pop('before', None)
    return plan


def review_digest(session_id, mode, plan):
    encoded = json.dumps([session_id, mode, plan], sort_keys=True, separators=(',', ':'), ensure_ascii=False).encode()
    return hashlib.sha256(encoded).hexdigest()
