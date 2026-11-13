"""Inventory Ask must read the same original columns visible in imported Spaces."""
from copy import deepcopy
from types import SimpleNamespace
from unittest.mock import patch
from uuid import uuid4

import pytest

from app.services import ai_agent, world_imports
from app.services.assistant_tool_safety import provider_data, rejection
from app.services.inventory_scope import InventoryScope, current_inventory, scoped_client
from backend.tests.test_world_imports import item

ACTOR, OWNER, INV, FOREIGN, SPACE, OTHER_SPACE = [str(uuid4()) for _ in range(6)]


class Query:
    def __init__(self, rows):
        self.rows, self.filters = rows, []
        self.start, self.end = 0, 499

    def select(self, *_args, **_kwargs):
        return self

    def eq(self, key, value):
        self.filters.append((key, value))
        return self

    def order(self, *_args, **_kwargs):
        return self

    def range(self, start, end):
        self.start, self.end = start, end
        return self

    def execute(self):
        rows = [r for r in self.rows if all(r.get(k) == v for k, v in self.filters)]
        return SimpleNamespace(data=deepcopy(rows[self.start:self.end + 1]))


class DB:
    def __init__(self, rows):
        self.rows = rows

    def table(self, table):
        assert table == 'items'
        return Query(self.rows)


def row(order='0012', status='CANCELLED', inventory=INV, space=SPACE, user=OWNER):
    return {**item(order, status), 'inventory_id': inventory, 'space_id': space, 'user_id': user}


def run(rows, arguments=None, scoped=True, space=None):
    token = current_inventory.set(InventoryScope(INV, ACTOR, OWNER, None, 'viewer') if scoped else None)
    try:
        with patch('app.services.supabase_client.get_supabase_admin', return_value=scoped_client(DB(rows))):
            return ai_agent._execute_tool_call(user_id=OWNER, tool_name='inventory_query', args={
                'terms': [], 'spreadsheet': arguments or {}, 'filters': {'space_id': space} if space else {}})
    finally:
        current_inventory.reset(token)


def test_inventory_query_counts_orders_and_preserves_original_cells():
    result = run([row(), row(), row('0013'), row('0014', 'DELIVERED')], {
        'filters': [{'field': 'Order status', 'value': 'cancelled'}], 'distinct_field': 'Order #'})
    assert result['complete'] and result['record_count'] == 3 and result['distinct_count'] == 2
    safe = provider_data(result)
    assert safe['items'][0]['fields'][0]['value'] == '0012'
    assert safe['items'][0]['fields'][1]['value'] == 'CANCELLED'
    assert safe['items'][0]['fields'][3]['value'] == '2'
    assert safe['items'][0]['quantity'] == 0


def test_inventory_and_space_boundaries_are_preserved_for_viewer():
    result = run([row(), row('0022', inventory=FOREIGN), row('0033', space=OTHER_SPACE)], space=SPACE)
    assert result['record_count'] == 1
    assert result['scope']['space_id'] == SPACE
    assert result['items'][0]['fields'][0]['value'] == '0012'


def test_legacy_personal_read_remains_owner_filtered():
    assert run([row(), row(user=ACTOR)], scoped=False)['record_count'] == 1


def test_pagination_counts_beyond_first_database_page():
    result = run([row(str(n)) for n in range(703)], {'distinct_field': 'Order #', 'offset': 700})
    assert result['complete'] and result['record_count'] == result['distinct_count'] == 703
    assert len(result['items']) == 3 and result['next_offset'] is None


def test_scanning_limit_reports_incomplete():
    result = run([row()] * 10001)
    assert not result['complete'] and result['scanned_item_count'] == 10000


def test_unknown_fields_and_missing_ids_do_not_become_complete_order_counts():
    result = run([row(), row('')], {'distinct_field': 'Order #'})
    assert result['distinct_count'] == 1 and result['records_missing_distinct_value'] == 1
    assert run([row()], {'filters': [{'field': 'Unknown', 'value': 'cancelled'}]})['record_count'] is None


@pytest.mark.parametrize('arguments', [{'inventory_id': FOREIGN}, {'offset': -1}, {'field_offset': 1001}])
def test_rejects_cross_inventory_selection_and_invalid_pagination(arguments):
    with pytest.raises(ValueError):
        run([], arguments)


def test_schema_exposes_read_path_and_validates_filters():
    args = {'terms': [], 'spreadsheet': {'filters': [{'field': 'Order status', 'value': 'CANCELLED'}], 'distinct_field': 'Order #'}}
    assert rejection(tool_name='inventory_query', args=args, definitions=ai_agent._TOOLS,
                     enabled=True, message='Which orders were cancelled?', trace=[]) is None
    args['spreadsheet']['inventory_id'] = FOREIGN
    assert rejection(tool_name='inventory_query', args=args, definitions=ai_agent._TOOLS,
                     enabled=True, message='Which orders were cancelled?', trace=[])


def test_database_failure_is_not_empty_import_evidence():
    with patch('app.services.supabase_client.get_supabase_admin', side_effect=RuntimeError('offline')):
        with pytest.raises(RuntimeError):
            world_imports.read_scoped(OWNER, {})


def test_does_not_silently_ignore_standard_inventory_filters():
    with pytest.raises(ValueError):
        ai_agent._execute_tool_call(user_id=OWNER, tool_name='inventory_query', args={
            'terms': [], 'spreadsheet': {}, 'filters': {'quantity_op': 'above', 'quantity_value': 1}})
