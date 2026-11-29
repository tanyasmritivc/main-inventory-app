import asyncio
import json
from types import SimpleNamespace as NS
from unittest.mock import Mock, patch
import pytest
from fastapi import HTTPException
from app.services.enrichment import classification as c, photos as p, worker
from app.api.routes import enrichment as api


def test_classification_ignores_quantity_and_never_sets_stock_policy():
    reply = NS(choices=[NS(message=NS(content=json.dumps({'role':'personal_asset','confidence':'low','reason':'A personal phone unless marked for sale.'})))])
    with patch('app.services.agent_gateway_client.gateway_completion', return_value=reply) as gateway:
        result = c.infer({'name':'iPhone','quantity':1})
    assert result['role']=='personal_asset' and result['alerts_changed'] is False
    assert 'quantity' not in gateway.call_args.kwargs['messages'][1]['content']
    assert gateway.call_args.kwargs['conversation_id'].startswith('classify-')


@pytest.mark.parametrize('role', c.ROLES)
def test_role_never_invents_a_threshold(role):
    item={'inventory_role':role,'quantity':1,'reorder_enabled':False}
    assert not c.is_low_stock(item)
    assert c.is_low_stock({**item,'reorder_enabled':True,'reorder_threshold':2})
    assert not c.is_low_stock({**item,'reorder_enabled':True,'reorder_threshold':0})
    assert not c.is_low_stock({**item,'quantity':0})


@pytest.mark.parametrize('url', ['http://example.com/a.jpg','https://127.0.0.1/a','https://10.0.0.1/a','https://localhost/a','https://metadata.internal/a','https://user:pass@example.com/a','https://example.com:8080/a','data:image/svg+xml,x'])
def test_non_public_image_url_rejected(url):
    assert not p.public_https(url)


def catalog(rows):
    q=Mock()
    for method in ('select','eq','in_','limit'): getattr(q,method).return_value=q
    q.execute.return_value.data=rows
    db=Mock();db.table.return_value=q
    return db,q


def test_exact_part_match_returns_real_provenance_not_generic_picture():
    db,q=catalog([{'canonical_name':'M4 screw 8mm','brand':'ACME','part_number':'M4-8','image_url':'https://cdn.example.com/m4.jpg','source_url':'https://example.com/m4'}])
    with patch.object(p,'get_supabase_raw',return_value=db):
        result=asyncio.run(p.suggest({'name':'Screw','brand':'acme','part_number':'M4-8'}))
    assert result['real_product_photo'] is True and result['match_basis']=='brand_and_part_number'
    assert ('part_number','M4-8') in [x.args for x in q.eq.call_args_list]


def test_multiple_name_matches_are_not_silently_selected():
    db,_=catalog([{},{}])
    with patch.object(p,'get_supabase_raw',return_value=db):
        result=asyncio.run(p.suggest({'name':'iPhone'}))
    assert 'image_url' not in result


def test_existing_photo_skips_before_provider_lookup():
    db,q=catalog([{'item_id':'i','image_url':'already-present'}])
    job={'item_id':'i','inventory_id':'inv','kind':'image','identity':{'name':'iPhone'}}
    with patch.object(worker,'photo_candidates') as search:
        status,result,path=asyncio.run(worker.process(job,db))
    assert status=='skipped' and path is None
    search.assert_not_called()


def test_viewer_cannot_decide_or_override_classification():
    with patch('app.core.config.get_settings',return_value=NS(findez_inventory_intelligence_enabled=True)), patch.object(api,'_inventory',return_value={'can_edit':False}):
        with pytest.raises(HTTPException) as error: api.access('i',NS(user_id='u'),True)
    assert error.value.status_code==403


def test_gate_precedes_database_calls():
    with patch('app.core.config.get_settings',return_value=NS(findez_inventory_intelligence_enabled=False)), patch.object(api,'_inventory') as read:
        with pytest.raises(HTTPException) as error: api.access('i',NS(user_id='u'))
    assert error.value.status_code==503
    read.assert_not_called()


def test_numeric_model_confidence_is_not_misrepresented_as_calibrated_score():
    with pytest.raises(ValueError): c.Classification.model_validate({'role':'retail_stock','confidence':.99,'reason':'Phone'})

@pytest.mark.parametrize('url', ['https://example.com:invalid/a', 'https://[invalid/a'])
def test_malformed_image_urls_are_not_worker_errors(url):
    assert p.public_https(url) is False


def test_generic_exact_catalog_name_is_not_an_exact_product_match():
    db,_=catalog([{'canonical_name':'Screws','image_url':'https://cdn.example.com/a.jpg','source_url':'https://example.com/screws'}])
    with patch.object(p,'get_supabase_raw',return_value=db):
        result=asyncio.run(p.suggest({'name':'Screws'}))
    assert 'image_url' not in result and 'exact model' in result['reason']


def test_imported_identifiers_are_used_but_conflicting_columns_are_not_guessed():
    evidence=p.product_evidence({'import_data':{'fields':[{'name':'Manufacturer','value':'Acme'},{'name':'MPN','value':'M4-8'},{'name':'UPC','value':'001122334455'},{'name':'Barcode','value':'other'}]}})
    assert evidence['brand']=='Acme' and evidence['part_number']=='M4-8'
    assert 'barcode' not in evidence


def test_photo_dns_private_address_is_rejected_before_connect():
    from app.services.enrichment import download
    with patch.object(download.socket,'getaddrinfo',return_value=[(2,1,6,'',('169.254.169.254',443))]), patch.object(download.socket,'create_connection') as connect:
        with pytest.raises(ValueError): download.download_photo('https://cdn.example.com/photo.jpg')
    connect.assert_not_called()


def test_photo_redirect_to_private_host_is_rejected():
    from app.services.enrichment import download
    response=Mock(status=302); response.getheader.return_value='https://127.0.0.1/private'
    with patch.object(download.socket,'getaddrinfo',return_value=[(2,1,6,'',('93.184.216.34',443))]), patch.object(download.http.client.HTTPSConnection,'request'), patch.object(download.http.client.HTTPSConnection,'getresponse',return_value=response):
        with pytest.raises(ValueError): download.download_photo('https://cdn.example.com/photo.jpg')


def test_real_photo_is_normalized_and_size_limited():
    import io
    from PIL import Image
    from app.services.enrichment import download
    original=io.BytesIO(); Image.new('RGBA',(32,20),'white').save(original,'PNG')
    response=Mock(status=200); response.getheader.return_value='image/png'; response.read1.side_effect=[original.getvalue(),b'']
    with patch.object(download.socket,'getaddrinfo',return_value=[(2,1,6,'',('93.184.216.34',443))]), patch.object(download.http.client.HTTPSConnection,'request'), patch.object(download.http.client.HTTPSConnection,'getresponse',return_value=response):
        result=download.download_photo('https://cdn.example.com/photo.png')
        assert Image.open(io.BytesIO(result)).format=='JPEG'
        response.read1.side_effect=[b'x'*(download.MAX_BYTES+1)]
        with pytest.raises(ValueError): download.download_photo('https://cdn.example.com/photo.png')


def test_worker_stale_lease_removes_only_its_unattached_photo():
    from unittest.mock import AsyncMock
    db=Mock(); db.rpc.return_value.execute.side_effect=[NS(data={'id':'job','lease_token':'old'}),NS(data={'saved':False})]
    with patch('app.services.supabase_client.get_supabase_raw',return_value=db), patch.object(worker,'process',new=AsyncMock(return_value=('ready',{},'owner/new-photo.jpg'))), patch('app.services.storage.delete_image') as delete:
        assert asyncio.run(worker.run_once()) is True
    delete.assert_called_once_with(path='owner/new-photo.jpg')


def test_uncertain_worker_commit_preserves_photo_for_reconciliation():
    from unittest.mock import AsyncMock
    db=Mock(); db.rpc.return_value.execute.side_effect=[NS(data={'id':'job','lease_token':'token'}),RuntimeError('network')]
    with patch('app.services.supabase_client.get_supabase_raw',return_value=db), patch.object(worker,'process',new=AsyncMock(return_value=('ready',{},'owner/new-photo.jpg'))), patch('app.services.storage.delete_image') as delete:
        assert asyncio.run(worker.run_once()) is True
    delete.assert_not_called()


def test_review_is_inventory_bound_paginated_and_does_not_expose_storage_paths():
    from uuid import uuid4
    inventory=uuid4(); db,q=catalog([])
    for method in ('in_','order','range'): getattr(q,method).return_value=q
    rows=[{'id':str(i),'item_id':'item','kind':'image','status':'ready','due_at':'now','identity':{'name':'M4 screw'},'result':{'storage_path':'private','image_url':'private-url','source_image_url':'third-party','source_url':'https://example.com/product'}} for i in range(21)]
    q.execute.side_effect=[NS(data=rows),NS(data=[])]
    with patch.object(api,'access',return_value={'can_edit':True}), patch.object(api,'get_supabase_raw',return_value=db):
        result=api.review(inventory,offset=0,kind='image',user=NS(user_id='u'))
    assert len(result['items'])==20 and result['next_offset']==20
    assert ('inventory_id',str(inventory)) in [c.args for c in q.eq.call_args_list]
    assert ('kind','image') in [c.args for c in q.eq.call_args_list]
    assert result['items'][0]['has_preview'] is True
    assert result['items'][0]['result']=={'source_url':'https://example.com/product'}


def test_cleanup_preserves_a_photo_referenced_by_another_record():
    path='20000000-0000-0000-0000-000000000001/review.jpg'
    db,q=catalog([{'path':path}]);q.order.return_value=q
    with patch('app.services.supabase_client.get_supabase_raw',return_value=db), patch('app.services.deletion_cleanup._references',return_value=({path},set(),set())), patch('app.services.storage.delete_image') as delete:
        asyncio.run(worker.cleanup_once())
    delete.assert_not_called()


@pytest.mark.parametrize('vendor', ['goBILDA', 'GoBuilda'])
def test_vendor_reference_finds_exact_model_despite_local_stock_number(vendor):
    db, q = catalog([])
    row = {'canonical_name': 'Gear', 'brand': 'goBILDA', 'part_number': 'V-123',
           'image_url': 'https://cdn.example.com/gear.jpg', 'source_url': 'https://example.com/gear'}
    q.execute.side_effect = [NS(data=[]), NS(data=[row])]
    item = {'name': 'Internal gear', 'part_number': 'PN-F77', 'import_data': {'fields': [
        {'name': 'Vendor Name', 'value': vendor}, {'name': 'Vendor Part #', 'value': 'V-123'}]}}
    with patch.object(p, 'get_supabase_raw', return_value=db):
        result = asyncio.run(p.suggest(item))
    assert result['match_basis'] == 'vendor_and_part_number'
    assert result['identity']['part_number'] == 'V-123'
    assert ('part_number', 'V-123') in [call.args for call in q.eq.call_args_list]


@pytest.mark.parametrize('extra, vendor, vendor_parts, maker', [
    ({'brand': 'Other'}, 'ACME', ['A'], 'ACME'),
    ({}, 'Distributor', ['A'], 'ACME'),
    ({}, 'ACME', ['A', 'B'], 'ACME'),
    ({'barcode': 'explicit-id'}, 'ACME', ['A'], 'ACME'),
])
def test_vendor_reference_requires_consistent_identity(extra, vendor, vendor_parts, maker):
    db, q = catalog([])
    q.execute.side_effect = [NS(data=[]), NS(data=[{'brand': maker, 'part_number': 'A',
        'source_url': 'https://example.com/a', 'image_url': 'https://cdn.example.com/a.jpg'}])]
    fields = [{'name': 'Vendor Part #', 'value': part} for part in vendor_parts]
    fields.append({'name': 'Vendor Name', 'value': vendor})
    with patch.object(p, 'get_supabase_raw', return_value=db):
        result = asyncio.run(p.suggest({'name': 'Part', **extra, 'import_data': {'fields': fields}}))
    assert 'image_url' not in result
