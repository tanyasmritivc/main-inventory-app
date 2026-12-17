import asyncio
import json
from contextlib import contextmanager
from unittest.mock import patch

from app.services.prompt_timing import PromptTimingMiddleware, record
from app.services import world_chat


def test_trace_measures_visible_content_and_errors_without_recording_prompts(caplog):
    async def app(scope, receive, send):
        await send({'type':'http.response.start','status':200,'headers':[(b'content-type',b'text/event-stream')]})
        record('model', ms=2)
        for part in (b'data: {"type":"status"}\n\n', b'data: {"type":"delta",',
                     b'"delta":"private answer"}\n\ndata: {"type":"error"}\n\n'):
            await send({'type':'http.response.body','body':part,'more_body':True})
        await send({'type':'http.response.body','body':b''})
    async def send(_):
        pass
    caplog.set_level('INFO',logger='uvicorn.error')
    asyncio.run(PromptTimingMiddleware(app)({'type':'http','method':'POST','path':'/worlds/private/ai_command'},None,send))
    events = [json.loads(r.getMessage().split(' ',1)[1]) for r in caplog.records if r.getMessage().startswith('findez_prompt_v1')]
    assert [e['stage'] for e in events] == ['request','headers','model','first_answer','complete']
    assert len({e['trace'] for e in events}) == 1
    assert events[-1]['first_answer_ms'] is not None and events[-1]['outcome']=='failed'
    assert 'private' not in caplog.text


def test_later_exact_hit_skips_all_semantic_fetches():
    @contextmanager
    def scope(actor, world, inv):
        yield {'name':inv,'owner_user_id':inv,'inventory_id':inv,'workspace':{'name':'group'}}
    choices = [{'inventory_id':'a'},{'inventory_id':'b'}]
    with patch.object(world_chat,'authorize'), patch.object(world_chat,'directory',return_value={'inventories':choices}), \
         patch.object(world_chat,'in_inventory',side_effect=scope), \
         patch('app.services.ai_agent._current_items',side_effect=[[],[{'name':'wrench'}]]), \
         patch('app.services.items_repo.list_items') as fetch:
        result = world_chat.execute('actor','world','world_search',{'query':'wrench'})
    assert result['items'][0]['inventory_name']=='b'
    fetch.assert_not_called()


def test_stream_model_timing_records_usage_without_response_text(caplog):
    from types import SimpleNamespace
    from app.services.agent_gateway_client import _Completions
    from app.services.prompt_timing import trace_id
    event = SimpleNamespace(model='glm-5.3-flash-agent', choices=[], usage=SimpleNamespace(prompt_tokens=3, completion_tokens=2))
    client = _Completions(None)
    token = trace_id.set('test-trace')
    caplog.set_level('INFO',logger='uvicorn.error')
    try:
        with patch.object(client,'_create',return_value=iter([event])):
            assert list(client.create(model='glm-5.3-flash-agent',stream=True)) == [event]
    finally:
        trace_id.reset(token)
    data = json.loads(caplog.records[-1].getMessage().split(' ',1)[1])
    assert data['stage']=='model' and data['ok']
    assert data['reported_model']=='glm-5.3-flash-agent' and data['completion_tokens']==2

def test_unfinished_prompt_can_be_linked_before_a_reply(caplog):
    from types import SimpleNamespace
    from app.services.prompt_timing import measurement, receipt_key, saved_user
    async def interrupted(scope, receive, send):
        with measurement('load_conversation'):
            saved_user(SimpleNamespace(data=[{'id':'example-id','content':'private-example'}]))
        raise asyncio.CancelledError
    caplog.set_level('INFO',logger='uvicorn.error')
    try:
        asyncio.run(PromptTimingMiddleware(interrupted)(
            {'type':'http','method':'POST','path':'/eezy/chat'},None,None))
    except asyncio.CancelledError:
        pass
    events=[json.loads(r.getMessage().split(' ',1)[1]) for r in caplog.records]
    assert [e['stage'] for e in events]==['request','begin','user_receipt','load_conversation','complete']
    assert events[2]['key']==receipt_key('example-id')
    assert events[-1]['outcome']=='interrupted'
    assert all(e['elapsed_ms']>=0 for e in events)
    assert 'private-example' not in caplog.text and 'example-id' not in caplog.text
