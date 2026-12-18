"""Small client for the self-hosted FTCTools Agent Gateway.

FindEZ talks to the gateway directly so no external model client, key, model,
or fallback is present in the app.
"""

from __future__ import annotations

from types import SimpleNamespace
from typing import Any
import json
import atexit
from contextlib import contextmanager
from threading import Lock
from time import perf_counter

import httpx

from app.core.config import get_settings


# Connections are shared, never credentials/conversations/cookies. Reuse removes
# a DNS/TCP/TLS setup from each model/tool turn and each parallel crop batch.
_transport_lock = Lock()
_transport_client = None


def _without_cookies(request):
    request.headers.pop('cookie', None)
    profile = request.extensions.pop('findez_glm_profile', None)
    if profile is not None:
        profile.mark('built')


@contextmanager
def _connection():
    global _transport_client
    with _transport_lock:
        if _transport_client is None or _transport_client.is_closed:
            _transport_client = httpx.Client(
                limits=httpx.Limits(max_connections=64, max_keepalive_connections=16, keepalive_expiry=30),
                event_hooks={'request': [_without_cookies]},
            )
        client = _transport_client
    yield client


def _close_transport():
    global _transport_client
    with _transport_lock:
        if _transport_client is not None:
            _transport_client.close()
            _transport_client = None


atexit.register(_close_transport)


def _as_namespace(value: Any) -> Any:
    if isinstance(value, dict):
        return SimpleNamespace(**{key: _as_namespace(item) for key, item in value.items()})
    if isinstance(value, list):
        return [_as_namespace(item) for item in value]
    return value


class _GLMTiming:
    """Monotonic boundaries for a single gateway request. Only durations leave this object."""

    def __init__(self, start):
        self.at = {'start': start}

    def mark(self, key):
        if key not in self.at:
            self.at[key] = perf_counter()

    def transport(self, name, info):
        event = name.partition('.')[2]
        boundary = {
            'send_request_headers.started': 'send',
            'send_request_body.complete': 'sent',
            'receive_response_headers.complete': 'headers',
            'receive_response_body.complete': 'received',
        }.get(event)
        if boundary:
            self.mark(boundary)

    def output(self, chunk):
        for choice in getattr(chunk, 'choices', None) or ():
            delta = getattr(choice, 'delta', None)
            args = any(getattr(getattr(call, 'function', None), 'arguments', None)
                       for call in getattr(delta, 'tool_calls', None) or ())
            if args or any(getattr(delta, k, None) for k in ('content', 'reasoning_content', 'reasoning')):
                self.mark('first_output')
            if args:
                self.mark('first_args')

    def measurements(self, end):
        marks = dict(self.at, end=end)
        spans = [
            ('prepare', 'start', 'built'), ('connect', 'built', 'send'),
            ('send', 'send', 'sent'), ('wait', 'sent', 'headers'),
            ('read', 'headers', 'received'), ('decode', 'received', 'end'),
            ('to_first_output_ms', 'start', 'first_output'),
            ('first_output_to_args_ms', 'first_output', 'first_args'),
            ('after_first_args_ms', 'first_args', 'end'),
        ]
        return {label: round((marks[b]-marks[a])*1000, 3) for label,a,b in spans
                if a in marks and b in marks and marks[b]>=marks[a]}


class _Completions:
    def __init__(self, owner: "AgentGatewayClient") -> None:
        self._owner = owner

    def create(self, **kwargs: Any):
        from app.services.prompt_timing import record, trace_id
        if not trace_id.get():
            return self._create(**kwargs)
        start = perf_counter()
        known = {'glm-5.3-flash-agent', 'deepseek-v4-flash-agent'}
        requested = kwargs.get('model')
        metrics = {'requested_model': requested if requested in known else 'other'}
        record('begin', kind='model', **metrics)
        def usage(chunk):
            model = getattr(chunk, 'model', None)
            if isinstance(model, str) and model in known:
                metrics['reported_model'] = model
            counts = getattr(chunk, 'usage', None)
            for field in ('prompt_tokens','completion_tokens'):
                count = getattr(counts, field, None)
                if type(count) is int and count >= 0:
                    metrics[field] = count
        profile = _GLMTiming(start) if requested == 'glm-5.3-flash-agent' else None
        def finish(ok):
            end = perf_counter()
            if profile is not None:
                metrics['glm_parts'] = profile.measurements(end)
            record('model', ms=round(1000*(end-start), 2), ok=ok, **metrics)
        try:
            result = self._create(_profile=profile, **kwargs)
        except BaseException:
            finish(False)
            raise
        if not kwargs.get('stream'):
            usage(result)
            finish(True)
            return result
        def observed():
            ok = False
            try:
                for chunk in result:
                    usage(chunk)
                    if profile is not None:
                        profile.output(chunk)
                    yield chunk
                ok = True
            finally:
                close = getattr(result, "close", None)
                if close:
                    close()
                finish(ok)
        return observed()

    def _create(self, _profile=None, **kwargs: Any):
        options = {'extensions': {'trace': _profile.transport, 'findez_glm_profile': _profile}} if _profile else {}
        extra_headers = dict(kwargs.pop("extra_headers", None) or {})
        from app.services.inventory_scope import current_inventory
        scope = current_inventory.get()
        if scope:
            # The gateway also retains conversation state. Namespace at its
            # transport boundary, including callers that bypass the helper.
            import hashlib
            thread = str(extra_headers.get('X-Agent-Conversation-ID', 'default'))
            identity = f'{scope.inventory_id}:{scope.actor_id}:{thread}'
            extra_headers['X-Agent-Conversation-ID'] = 'inventory-' + hashlib.sha256(identity.encode()).hexdigest()
        payload = dict(kwargs)
        payload["stream"] = bool(payload.get("stream"))
        if payload["stream"]:
            # Omitted tools selects the gateway's managed-agent mode, which
            # buffers its final action. An explicit empty list requests a raw
            # streamed completion with no tools; supplied tool schemas stay intact.
            payload.setdefault("tools", [])
            return self._stream(payload, extra_headers, options)
        with _connection() as client:
            response = client.post(
                self._owner.url,
                headers={**self._owner.headers, **extra_headers},
                json=payload, timeout=self._owner.timeout, **options,
            )
        response.raise_for_status()
        return _as_namespace(response.json())

    def _stream(self, payload: dict, extra_headers: dict, options: dict):
        with _connection() as client:
            with client.stream("POST", self._owner.url,
                    headers={**self._owner.headers, **extra_headers}, json=payload, timeout=self._owner.timeout, **options) as response:
                response.raise_for_status()
                if 'text/event-stream' not in response.headers.get('content-type', ''):
                    raise RuntimeError('The model gateway did not return an event stream')
                data = []
                for line in response.iter_lines():
                    if line.startswith('data:'):
                        data.append(line[5:].lstrip(' '))
                    elif not line and data:
                        value = '\n'.join(data)
                        data = []
                        if value == '[DONE]':
                            return
                        event = json.loads(value)
                        if not isinstance(event, dict) or event.get('error'):
                            raise RuntimeError('The model stream failed')
                        yield _as_namespace(event)
                raise RuntimeError('The model stream ended without completion')


class AgentGatewayClient:
    def __init__(self, *, request_timeout_seconds: float | None = None) -> None:
        settings = get_settings()
        self.url = (
            str(settings.findez_agent_base_url).rstrip("/") + "/chat/completions"
        )
        self.headers = {
            "Authorization": f"Bearer {settings.findez_agent_key}",
            "Content-Type": "application/json",
        }
        self.timeout = (httpx.Timeout(request_timeout_seconds) if request_timeout_seconds is not None
                        else httpx.Timeout(connect=15.0, read=180.0, write=30.0, pool=15.0))
        self.chat = SimpleNamespace(completions=_Completions(self))

    def close(self) -> None:
        return None


def gateway_completion(
    *,
    messages: list[dict[str, Any]],
    conversation_id: str,
    max_tokens: int = 500,
    request_timeout_seconds: float | None = None,
    **kwargs: Any,
) -> SimpleNamespace:
    settings = get_settings()
    client = (AgentGatewayClient() if request_timeout_seconds is None
              else AgentGatewayClient(request_timeout_seconds=request_timeout_seconds))
    try:
        return client.chat.completions.create(
            model=kwargs.pop("model", settings.findez_agent_model),
            messages=messages,
            max_tokens=max_tokens,
            extra_headers={
                "X-Agent-Conversation-ID": conversation_id,
                "X-Agent-Timezone": settings.findez_agent_timezone,
            },
            **kwargs,
        )
    finally:
        client.close()
