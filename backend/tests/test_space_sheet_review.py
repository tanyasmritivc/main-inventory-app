import pytest

from app.services.direct_spreadsheet import automatic_rows
from app.services.space_sheet_review import make_plan, review_digest

SPACE = {'name': 'Fastener DB', 'id': '03151759-820c-497e-8cc0-23f27142e752'}
SAVED = {'item_id': 'a', 'part_number': 'PN-F99', 'name': 'Bolt', 'quantity': 8,
         'brand': 'Old', 'category': 'Fasteners', 'image_url': 'my-photo', 'notes': 'Keep',
         'import_data': {'fields': [{'name': 'Finish', 'value': 'Black'}]}}


def rows(*values, headers=('SKU', 'Name', 'Quantity', 'Brand', 'Notes')):
    return automatic_rows([{'name': 'Stock', 'source_headers': list(headers), 'source_rows': values}],
                          filename='revised.xlsx', destination=SPACE)


@pytest.mark.parametrize('quantity', [0, 2, 25])
def test_count_replaces_and_preserves_other_properties(quantity):
    source = rows(['PN-F99', 'New name', quantity, 'New brand', ''])
    plan = make_plan(source, [SAVED], 'update')
    line, = plan
    assert line['status'] == 'update'
    assert line['before']['quantity'] == 8
    assert line['patch']['quantity'] == quantity
    saved = {**SAVED, **line['patch']}
    assert (saved['name'], saved['brand'], saved['notes'], saved['image_url']) == ('New name', 'New brand', 'Keep', 'my-photo')
    assert saved['import_data']['fields'][0] == {'name':'Finish', 'value':'Black'}
    assert make_plan(source, [saved], 'update')[0]['status'] == 'same'
    assert make_plan(source, [SAVED], 'receive')[0]['patch'] == ({'quantity': 8 + quantity} if quantity else {})
    assert make_plan(source, [SAVED], 'separate')[0]['status'] == 'new'
    assert review_digest('session','update',plan) != review_digest('session','receive',plan)


@pytest.mark.parametrize('quantity', ['', '50+', 'N/A'])
def test_inexact_count(quantity):
    source = rows(['PN-F99', '', quantity, 'New', ''], ['PN-F100', 'Washer', quantity, '', ''])
    matched, new = make_plan(source, [SAVED], 'update')
    assert 'quantity' not in matched['patch']
    assert new['status'] == 'review'


def test_conflicts_held_and_unrelated_stock_preserved():
    source = rows(['PN-F99', '', 2], ['pn-f99', '', 6], ['XX', 'Bolt', 1], ['NEW', 'New', 0])
    result = make_plan(source, [SAVED], 'update')
    assert [r['status'] for r in result] == ['review','review','review','new']
    result = make_plan(rows(['', 'Bolt', 3]), [SAVED, {**SAVED,'item_id':'b'}], 'update')
    assert result[0]['status'] == 'review'


def test_part_number_in_name_matches_without_renaming():
    source = rows(['pn-f99', 2], headers=('Name','Quantity'))
    line, = make_plan(source, [SAVED], 'update')
    assert line['item_id'] == 'a' and line['patch']['quantity'] == 2
    assert 'name' not in line['patch']
    collision = {**SAVED, 'item_id':'b', 'part_number':'OTHER', 'name':'PN-F99'}
    assert make_plan(source, [SAVED, collision], 'update')[0]['status'] == 'review'


def test_headerless_revision_restores_first_row_and_checks_another_identity():
    from app.services.space_sheet_review import prepare_review_rows
    labels = ['Old code','Description','Quantity']
    existing = [{**SAVED, 'item_id':name,'name':name,'part_number':part,
                 'import_data':{'sheet':'Stock','fields':[{'name':h,'value':v} for h,v in zip(labels,[part,name,8])]}}
                for part,name in [('A01','Bolt'),('A02','Nut')]]
    table = {'name':'Stock', 'source_headers':['A01','Bolt','0'], 'source_rows':[['A02','Nut',3]],'row_numbers':[2]}
    source = prepare_review_rows([table],'new.xlsx',SPACE,existing)
    assert [r['source_row'] for r in source] == [1,2]
    assert [r['patch']['quantity'] for r in make_plan(source,existing,'update')] == [0,3]
    with pytest.raises(ValueError,match='header row'):
        prepare_review_rows([{**table,'source_rows':[['X','Something else',1]]}],'new.xlsx',SPACE,existing)
