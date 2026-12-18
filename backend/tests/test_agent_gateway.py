import asyncio
from types import SimpleNamespace
from unittest.mock import MagicMock, Mock, patch
from app.services import ai_agent
from app.services.agent_gateway_client import AgentGatewayClient, gateway_completion
from app.services.ai_memory import extract_and_save_memory

def _settings(**overrides):
    values = {'findez_agent_key': 'gateway-test-key', 'findez_agent_base_url': 'https://agent.ftctools.com/v1', 'findez_agent_model': 'deepseek-v4-flash-agent', 'findez_agent_timezone': 'America/Los_Angeles'}
    values.update(overrides)
    return SimpleNamespace(**values)

def test_gateway_client_posts_directly_to_configured_endpoint():
    response = Mock()
    response.json.return_value = {'choices': [{'message': {'content': 'Ready', 'tool_calls': []}}]}
    http = MagicMock()
    http.__enter__.return_value = http
    http.__exit__.return_value = False
    http.post.return_value = response
    with patch('app.services.agent_gateway_client.get_settings', return_value=_settings()), patch('app.services.agent_gateway_client._connection', return_value=http):
        client = AgentGatewayClient()
        result = client.chat.completions.create(model='deepseek-v4-flash-agent', messages=[{'role': 'user', 'content': 'Hello'}], stream=False, extra_headers={'X-Agent-Conversation-ID': 'conversation-123'})
    response.raise_for_status.assert_called_once_with()
    request = http.post.call_args
    assert request.args[0] == 'https://agent.ftctools.com/v1/chat/completions'
    assert request.kwargs['headers']['Authorization'] == 'Bearer gateway-test-key'
    assert request.kwargs['headers']['X-Agent-Conversation-ID'] == 'conversation-123'
    assert request.kwargs['json']['stream'] is False
    assert result.choices[0].message.content == 'Ready'
    http.__exit__.assert_called_once()

def test_bounded_photo_timeout_is_local_and_does_not_change_normal_gateway_timeout():
    response = Mock()
    response.json.return_value = {'choices': [{'message': {'content': '{"indices": [0]}'}}]}
    http = MagicMock()
    http.__enter__.return_value = http
    http.post.return_value = response
    with patch('app.services.agent_gateway_client.get_settings', return_value=_settings()), patch('app.services.agent_gateway_client._connection', return_value=http) as client:
        gateway_completion(messages=[{'role': 'user', 'content': 'labels'}], conversation_id='photo', request_timeout_seconds=12)
        assert AgentGatewayClient().timeout.read == 180
    timeout = http.post.call_args.kwargs['timeout']
    assert timeout.read == timeout.connect == timeout.write == timeout.pool == 12
    assert 'request_timeout_seconds' not in http.post.call_args.kwargs['json']

def test_gateway_provider_uses_dedicated_key_endpoint_and_conversation_headers():
    client = Mock()
    with patch.object(ai_agent, 'get_settings', return_value=_settings()), patch.object(ai_agent, 'AgentGatewayClient', return_value=client) as gateway:
        provider = ai_agent._get_chat_provider('conversation-123')
    gateway.assert_called_once_with()
    assert provider.client is client
    assert provider.model == 'deepseek-v4-flash-agent'
    kwargs = ai_agent._completion_kwargs(provider, messages=[{'role': 'user', 'content': 'Where are the M4 screws?'}], stream=False, allow_tools=True)
    assert kwargs['max_tokens'] == 500
    assert 'max_completion_tokens' not in kwargs
    assert kwargs['parallel_tool_calls'] is False
    assert kwargs['extra_headers'] == {'X-Agent-Conversation-ID': 'conversation-123', 'X-Agent-Timezone': 'America/Los_Angeles'}

def test_gateway_tool_loop_is_sequential_and_returns_tool_result_to_model():
    tool_call = SimpleNamespace(id='tool-call-1', function=SimpleNamespace(name='inventory_search', arguments='{"query":"M4"}'))
    first = SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(content='', tool_calls=[tool_call]))])
    second = SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(content='M4 screws are in Cabinet.', tool_calls=[]))])
    create = Mock(side_effect=[first, second])
    provider = ai_agent._ChatProvider(client=SimpleNamespace(chat=SimpleNamespace(completions=SimpleNamespace(create=create))), model='deepseek-v4-flash-agent', conversation_id='conversation-123', timezone='America/Los_Angeles')
    state = ai_agent._SessionState()
    with patch.object(ai_agent, '_get_chat_provider', return_value=provider), patch.object(ai_agent, '_load_context', return_value={}), patch.object(ai_agent, '_get_state', return_value=state), patch.object(ai_agent, '_execute_tool_call', return_value={'items': [{'name': 'M4 screw'}]}) as execute, patch.object(ai_agent, '_persist_state'), patch.object(ai_agent, '_update_memory_from_trace'):
        events = list(ai_agent._iter_agent_streaming(user_id='user-1', message='Where are the M4 screws?', first_name='Tanya', conversation_id='conversation-123'))
    execute.assert_called_once_with(user_id='user-1', tool_name='inventory_search', args={'query': 'M4'})
    assert create.call_count == 2
    assert create.call_args_list[0].kwargs['stream'] is True
    assert create.call_args_list[0].kwargs['parallel_tool_calls'] is False
    returned_messages = create.call_args_list[1].kwargs['messages']
    assert returned_messages[-2]['tool_calls'][0]['id'] == 'tool-call-1'
    assert returned_messages[-1]['tool_call_id'] == 'tool-call-1'
    assert events[0] == {'type': 'delta', 'delta': 'M4 screws are in Cabinet.'}
    assert events[-1]['type'] == 'done'
    assert events[-1]['assistant_message'] == 'M4 screws are in Cabinet.'

def test_legacy_memory_extraction_does_not_promote_answers_or_call_gateway():
    with patch('app.services.agent_gateway_client.AgentGatewayClient') as gateway, patch('app.services.supabase_client.create_supabase_admin') as database:
        asyncio.run(extract_and_save_memory('user-1', 'Where are the M4 screws?', 'Invented fact'))
    gateway.assert_not_called()
    database.assert_not_called()


def test_connection_pool_reuses_connections_without_sharing_request_identity():
    import httpx
    from app.services import agent_gateway_client as gateway
    gateway._close_transport()
    seen=[]
    def respond(request):
        seen.append(request)
        return httpx.Response(200,json={'choices':[{'message':{'content':'ok'}}]},headers={'set-cookie':'session=other-user'})
    real=httpx.Client(transport=httpx.MockTransport(respond),event_hooks={'request':[gateway._without_cookies]})
    try:
        with patch.object(gateway.httpx,'Client',return_value=real) as create, patch.object(gateway,'get_settings',return_value=_settings()):
            for thread in ['first','second']:
                gateway.gateway_completion(messages=[],conversation_id=thread)
        assert create.call_count==1 and not real.is_closed
        assert [r.headers['X-Agent-Conversation-ID'] for r in seen]==['first','second']
        assert all('cookie' not in r.headers for r in seen)
        assert all(r.extensions['timeout']['read']==180 for r in seen)
    finally:
        gateway._close_transport()
    assert real.is_closed


def test_traced_glm_request_reports_boundaries_without_logging_content(caplog):
    import httpx
    import json
    import logging
    from app.services import agent_gateway_client as gateway
    from app.services.prompt_timing import trace_id

    def respond(req):
        assert 'extensions' not in json.loads(req.content)
        trace = req.extensions['trace']
        for event in ('send_request_headers.started','send_request_body.complete',
                      'receive_response_headers.complete','receive_response_body.complete'):
            trace('http11.'+event,{})
        return httpx.Response(200,json={'model':'glm-5.3-flash-agent','choices':[]})
    token=trace_id.set('test')
    try:
        with httpx.Client(transport=httpx.MockTransport(respond),event_hooks={'request':[gateway._without_cookies]}) as client:
            from contextlib import nullcontext
            with patch.object(gateway,'_connection',return_value=nullcontext(client)), patch.object(gateway,'get_settings',return_value=_settings()),caplog.at_level(logging.INFO,logger='uvicorn.error'):
                gateway.gateway_completion(conversation_id='test',messages=[{'role':'user','content':'private-phrase'}],model='glm-5.3-flash-agent')
        event=json.loads(next(m.split('findez_prompt_v1 ')[1] for m in caplog.messages if '"stage":"model"' in m))
        parts=event['glm_parts']
        assert set(parts)=={'prepare','connect','send','wait','read','decode'}
        assert abs(sum(parts.values())-event['ms'])<0.02
        assert 'private-phrase' not in caplog.text
    finally:
        trace_id.reset(token)


def test_glm_stream_milestones_measure_each_first_event_once():
    from app.services.agent_gateway_client import _GLMTiming
    with patch('app.services.agent_gateway_client.perf_counter',side_effect=[1,2,3,4]):
        profile=_GLMTiming(0)
        for delta in [SimpleNamespace(reasoning_content='x'),SimpleNamespace(tool_calls=[
                SimpleNamespace(function=SimpleNamespace(arguments='y'))]),SimpleNamespace(content='z')]:
            profile.output(SimpleNamespace(choices=[SimpleNamespace(delta=delta)]))
        assert profile.measurements(5)=={'to_first_output_ms':1000,'first_output_to_args_ms':1000,'after_first_args_ms':3000}
