import asyncio
import json
from types import SimpleNamespace as NS
from unittest.mock import AsyncMock, patch

import pytest

from app.services.enrichment import photos, product_sources as sources, visual_review


@pytest.mark.parametrize('title,brand,model', [
    ('Logitech Pebble Mouse 2', 'Logitech', 'M350s'),
    ('Cotton Sateen Twin Sheet Blue', 'Example Linen', 'TS-BL'),
    ('Stainless Steel Balloon Whisk', 'Example Kitchen', 'WK-12'),
    ('Matilda Paperback Illustrated Edition', 'Puffin', 'Paperback'),
])
def test_retail_products_match_without_category_rules(title, brand, model):
    listing = {'title': title, 'brand': brand, 'model': model, 'images': ['https://example.com/item.jpg'],
               'ean': '0123456789012'}
    for item, basis in [({'barcode': '123456789012'}, 'barcode'),
                        ({'brand': brand, 'part_number': model}, 'brand_and_model'),
                        ({'product_title': title}, 'product_title')]:
        result = sources.retail_match(item, listing)
        assert result['match_basis'] == basis and result['product_name'] == title
    for item in [{'barcode': '123456789013'}, {'brand': brand, 'part_number': model+'XL'},
                 {'product_title': title+' Red'}, {'brand':'Other', 'barcode':'123456789012'}]:
        assert sources.retail_match(item, listing) is None


def test_original_row_photo_uses_original_title_and_no_external_search():
    item = {'name':'F52', 'import_data': {'fields': [
        {'name':'Product name','value':'Handmade ceramic bowl'},
        {'name':'Product image URL','value':'https://example.com/bowl.jpg'}]}}
    with patch.object(photos, 'get_supabase_raw'), patch.object(sources, 'retail_photo') as search:
        result = asyncio.run(photos.suggest(item))
    search.assert_not_called()
    assert result['product_name'] == 'Handmade ceramic bowl'
    assert result['match_basis'] == 'imported_product_photo'


@pytest.mark.parametrize('verdict,expected', [('consistent',True),('different',False),('unclear',False)])
def test_verifier_receives_pixels_and_original_identity(verdict, expected):
    reply = NS(choices=[NS(message=NS(content=json.dumps({'verdict':verdict})))])
    with patch.object(visual_review, 'gateway_completion', return_value=reply) as gate, patch.object(visual_review,'get_settings',return_value=NS(findez_chat_vision_model='vision')):
        assert visual_review.depicts_item({'name':'Bowl','notes':'private'}, {'product_name':'Blue bowl'}, b'pixels') is expected
    message=gate.call_args.kwargs['messages'][1]['content']
    assert 'Bowl' in message[0]['text'] and 'private' not in message[0]['text']
    assert message[1]['image_url']['url'].startswith('data:image/jpeg;')


def test_ambiguous_retail_listings_are_not_ranked_as_exact():
    listing = {'title':'Sharpie Fine Black Marker','ean':'0123456789012','images':['https://example.com/marker.jpg']}
    class Response:
        status_code = 200
        def raise_for_status(self): pass
        def json(self): return {'total':2, 'items':[listing,dict(listing,ean='0123456789013')]}
    with patch.object(sources.httpx,'AsyncClient') as client, patch.object(sources,'get_settings',return_value=NS(upcitemdb_user_key=None)):
        get=AsyncMock(return_value=Response())
        client.return_value.__aenter__.return_value.get=get
        result=asyncio.run(sources.retail_photo({'product_title':listing['title'],'notes':'private'}))
    assert result is None
    assert get.call_args.kwargs['params']=={'s':listing['title'],'match_mode':1}


def test_linked_product_uses_matching_product_image_instead_of_page_banner():
    item = {'name': 'Blue stoneware bowl', 'product_url':'https://store.example.com/bowl'}
    graph = {'@graph': [
        {'@type':'WebPage', 'image':'/banner.jpg'},
        {'@type':'Product','name':'White stoneware bowl','image':'/white.jpg'},
        {'@type':'Product','name':item['name'], 'image':{'contentUrl':'/blue.jpg'}}]}
    html = ('<script type="application/ld+json">'+json.dumps(graph)+'</script>').encode()
    with patch('app.services.enrichment.download.download_product_page',return_value=(html,item['product_url'])):
        result=asyncio.run(sources.linked_product_photo(item))
    assert result['image_url']=='https://store.example.com/blue.jpg'
    assert result['match_basis']=='title_on_product_page'
    assert sources.structured_photo(dict(item, barcode='123456789012'),dict(graph['@graph'][2],gtin='123456789013'),item['product_url']) is None


def test_unrelated_photo_falls_through_to_next_source_before_storage():
    from unittest.mock import Mock
    from app.services.enrichment import worker
    async def candidates(_):
        for name in ('wrong', 'right'):
            yield {'image_url': 'https://example.com/'+name, 'product_name':name}
    db=Mock()
    query=db.table.return_value.select.return_value.eq.return_value
    query.eq.return_value.execute.return_value.data=[{'item_id':'a', 'user_id':'b'}]
    query.execute.return_value.data=[{'images_enabled':True}]
    job={'identity':{'name':'Bowl'},'item_id':'a','inventory_id':'c','kind':'image'}
    with patch.object(worker,'photo_candidates', candidates), patch.object(worker,'download_photo',return_value=b'photo'), patch.object(worker,'depicts_item',side_effect=[False,True]), patch.object(worker,'store_candidate',new=AsyncMock(return_value=('ready',{},'path'))) as store:
        assert asyncio.run(worker.process(job,db))[0]=='ready'
    assert store.await_count==1 and store.await_args.args[3]['product_name']=='right'


def test_visual_gateway_json_followed_by_explanation():
    reply=NS(choices=[NS(message=NS(content='{"verdict":"different"}\nThe objects differ.'))])
    with patch.object(visual_review,'gateway_completion',return_value=reply), patch.object(visual_review,'get_settings',return_value=NS(findez_chat_vision_model='vision')):
        assert not visual_review.depicts_item({'name':'Blue bowl'}, {}, b'pixels')


@pytest.mark.parametrize('model_title,expected', [('Logitech Pebble Mouse','Logitech Pebble Mouse'),
    ('Invented Fancy Mouse',None),(None,None),('private@example.com Mouse',None)])
def test_manual_item_sends_only_extracted_product_terms(model_title, expected):
    reply=NS(choices=[NS(message=NS(content=json.dumps({'title':model_title})))])
    with patch('app.services.agent_gateway_client.gateway_completion', return_value=reply):
        assert sources.public_product_terms('Studio desk Logitech Pebble Mouse') == expected


def test_next_supplier_photo_is_tried_before_another_directory():
    item = {'name':'Bowl','import_data':{'fields':[]}}
    result={'image_url':'https://example.com/front.jpg','alternate_photos':['https://example.com/side.jpg']}
    async def first_two():
        candidates=photos.photo_candidates(item)
        return [await anext(candidates), await anext(candidates)]
    with patch.object(photos,'catalog_photo',return_value=None), patch.object(sources,'linked_product_photo',new=AsyncMock(return_value=result)), patch.object(sources,'retail_photo') as retail:
        pair=asyncio.run(first_two())
    assert [r['image_url'] for r in pair]==['https://example.com/front.jpg','https://example.com/side.jpg']
    assert all('alternate_photos' not in r for r in pair)
    retail.assert_not_called()


def test_retail_title_with_extra_wording_keeps_numeric_variants_distinct():
    item={'product_title':'Acme cotton towel 2 pack'}
    row={'brand':'Acme', 'title':'Acme soft cotton bath towel 2 pack', 'ean':'0123456789012',
         'images':['https://example.com/towels.jpg']}
    assert sources.retail_match(item,row)['confidence']=='low'
    assert sources.retail_match(item,dict(row,title='Acme soft cotton bath towel 12 pack')) is None


def test_invalid_visual_reply_can_fall_through_to_another_photo():
    from unittest.mock import Mock
    from app.services.enrichment import worker
    async def sources_for_item(_):
        for url in ('first', 'second'):
            yield {'image_url':url}
    db=Mock()
    db.table.return_value.select.return_value.eq.return_value.eq.return_value.execute.return_value.data=[{'user_id':'u'}]
    db.table.return_value.select.return_value.eq.return_value.execute.return_value.data=[]
    job={'kind':'image','identity':{},'inventory_id':'i','item_id':'t'}
    with patch.object(worker,'photo_candidates',sources_for_item),patch.object(worker,'download_photo',return_value=b'x'),patch.object(worker,'depicts_item',side_effect=[ValueError(), True]),patch.object(worker,'store_candidate',new=AsyncMock(return_value=('ready',{},'path'))) as save:
        assert asyncio.run(worker.process(job,db))[0]=='ready'
    assert save.await_args.args[3]['image_url']=='second'
