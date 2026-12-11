from types import SimpleNamespace
from unittest.mock import patch

import pytest

from app.services import spreadsheet_stocktake as stock
from app.services.spreadsheet_import import build_import_items, parse_import_tables


def sheet(contents, filename='counts.csv'):
    return build_import_items(parse_import_tables(contents.encode(), filename), filename=filename, location='Garage')


class Store:
    def __init__(self, rows):
        self.rows = rows

    def table(self, table):
        assert table == 'items'
        self.matches = list(self.rows)
        self.writes = None
        self.new = None
        return self

    def select(self, *_): return self
    def order(self, *_): return self
    def range(self, start, end):
        self.matches = self.matches[start:end + 1]
        return self

    def eq(self, field, value):
        self.matches = [r for r in self.matches if r.get(field) == value]
        return self

    def is_(self, field, value):
        assert value == 'null'
        return self.eq(field, None)

    def in_(self, field, values):
        self.matches = [r for r in self.matches if r[field] in values]
        return self

    def insert(self, rows):
        self.new = rows
        return self

    def update(self, changes):
        self.writes = changes
        return self

    def execute(self):
        if self.new:
            self.rows.extend(self.new)
            return SimpleNamespace(data=self.new)
        if self.writes:
            for row in self.matches:
                row.update(self.writes)
        return SimpleNamespace(data=self.matches)


def test_reimport_syncs_counts_only_in_destination_and_keeps_blanks_and_missing_items():
    data = sheet('Name,SKU,Qty\nBolt,M3,12\nNut,N1,5\nWasher,W1,1\nPin,P1,7\nClip,C1,4')
    rows = [{**r, 'item_id': str(i), 'user_id': 'me', 'space_id': 'garage'} for i, r in enumerate(data)]
    rows.extend([{**rows[0], 'item_id': 'other-space', 'space_id': 'bench'},
                 {**rows[0], 'item_id': 'other-owner', 'user_id': 'someone-else'}])
    store = Store(rows)
    counts = 'Name,SKU,Qty\nBolt,M3,3\nNut,N1,10\nWasher,W1,0\nPin,P1,\nNew Screw,S2,8'
    with (patch.object(stock, 'get_supabase_admin', return_value=store),
          patch.object(stock, 'get_or_create_space', return_value={'id': 'garage'}),
          patch.object(stock, 'verified_catalog_id_for_identity', return_value=None)):
        for filename in ['first.csv', 'renamed.csv']:
            assert stock.apply_stocktake(user_id='me', location='Garage', items=sheet(counts, filename))[0] == 5
            assert [row['quantity'] for row in rows] == [3, 10, 0, 7, 4, 12, 12, 8]


def test_source_dimensions_distinguish_variants_with_same_name_and_no_part_number():
    source = sheet('Name,Thread,Qty\nBolt,M2,8\nBolt,M3,6')
    additions, counts = stock._plan(source, [], 'garage')
    assert len(additions) == 2
    again = sheet('Name,Thread,Qty\nBolt,M3,1\nBolt,M2,9', 'new.csv')
    additions2, counts2 = stock._plan(again, list(additions.values()), 'garage')
    assert not additions2
    assert list(counts2.values()) == [1, 9]
    assert set(counts) == set(counts2)


@pytest.mark.parametrize('value', ['-1', 'cats', '1.5', 'NaN', '2147483648'])
def test_invalid_stock_count_does_not_overwrite_existing_counts(value):
    with pytest.raises(ValueError, match='nonnegative whole number'):
        stock._plan(sheet(f'Name,Qty\nBolt,{value}'), [], 'garage')


def test_ambiguous_existing_items_and_conflicting_sheet_rows_are_rejected():
    items = sheet('Name,Qty\nBolt,5\nBolt,3')
    with pytest.raises(ValueError, match='conflicting counts'):
        stock._plan(items, [], 'garage')
    existing = [{'item_id': str(i), 'name': 'Bolt'} for i in range(2)]
    with pytest.raises(ValueError, match='Multiple items'):
        stock._plan(items, existing, 'garage')


def test_stocktake_endpoint_reads_explicit_zero_and_returns_verified_receipt(monkeypatch):
    from fastapi import FastAPI
    from fastapi.testclient import TestClient
    from unittest.mock import AsyncMock, Mock
    from app.api.routes import imports
    from app.core.auth import AuthenticatedUser, get_current_user
    app = FastAPI()
    app.include_router(imports.router)
    app.dependency_overrides[get_current_user] = lambda: AuthenticatedUser(user_id='me')
    store = Store([{'item_id': 'bolt', 'name': 'Bolt', 'quantity': 14,
                    'space_id': 'garage', 'location': 'Garage', 'user_id': 'me'}])
    monkeypatch.setattr(stock, 'get_supabase_admin', lambda: store)
    monkeypatch.setattr(stock, 'get_or_create_space', lambda **kw: {'id': 'garage'})
    monkeypatch.setattr(imports, 'check_and_increment_import', Mock())
    monkeypatch.setattr(imports, 'check_limit', AsyncMock(return_value={'allowed': True}))
    monkeypatch.setattr(imports, 'increment_usage', AsyncMock())
    monkeypatch.setattr(imports, 'create_activity', Mock())
    client = TestClient(app)
    response = client.post('/import/spreadsheet/stocktake', data={'location': 'Garage'},
                           files={'file': ('counts.csv', 'Name,Qty\nBolt,0')})
    assert response.status_code == 200, response.text
    assert imports.create_activity.call_args.kwargs['metadata']['space_id'] == 'garage'
    assert response.json()['inserted'] == 1
    assert store.rows[0]['quantity'] == 0


def test_missing_and_lower_bound_counts_preserve_observations_and_distinct_records_for_reused_sku():
    items = sheet('Name,SKU,Qty\nBearing,S1,30\nSpare,S1,(missing)\nWasher,W1,50+\nPin,P1,(N/A)')
    created, counts = stock._plan(items, [], 'garage')
    assert [r['quantity'] for r in created.values()] == [30, 1, 50, 1]
    assert list(counts.values()) == [30, None, None, None]
    second, next_counts = stock._plan(items, list(created.values()), 'garage')
    assert not second
    assert next_counts == counts
    partial, replacements = stock._plan(sheet('Name,SKU,Qty\nSpare,S1,5'), list(created.values()), 'garage')
    assert not partial
    assert replacements == {list(created)[1]: 5}
