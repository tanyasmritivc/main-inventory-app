"""Server-side prompt telemetry. Content, account IDs and tool arguments stay out of logs."""
from hashlib import sha256
import json
import logging
from contextlib import contextmanager
from contextvars import ContextVar
from datetime import datetime, timezone
from time import perf_counter
from uuid import uuid4

trace_id = ContextVar('findez_prompt_trace', default=None)
request_start = ContextVar('findez_prompt_start', default=None)
logger = logging.getLogger('uvicorn.error')
ENDPOINTS = {'ai_command', 'ai_photo_question', 'ai_upload', 'search_items'}


def receipt_key(value):
    return sha256(str(value).encode()).hexdigest()[:24]


def record(stage, **metrics):
    trace = trace_id.get()
    if trace:
        start = request_start.get()
        if start is not None:
            metrics['elapsed_ms'] = round((perf_counter()-start)*1000, 2)
        logger.info('findez_prompt_v1 %s', json.dumps({'trace': trace, 'stage': stage,
            'at': datetime.now(timezone.utc).isoformat(), **metrics}, separators=(',', ':')))


def saved_user(result, known_id=None):
    rows = getattr(result, 'data', None)
    identifier = known_id or (rows[0].get('id') if isinstance(rows, list) and rows and isinstance(rows[0], dict) else None)
    if identifier:
        record('user_receipt', key=receipt_key(identifier))


@contextmanager
def measurement(stage, **fields):
    if not trace_id.get():
        yield
        return
    started = perf_counter()
    record('begin', kind=stage, **fields)
    ok = False
    try:
        yield
        ok = True
    finally:
        record(stage, ms=round(1000*(perf_counter()-started), 2), ok=ok, **fields)


class PromptTimingMiddleware:
    def __init__(self, app):
        self.app = app

    async def __call__(self, scope, receive, send):
        endpoint = scope.get('path', '').rstrip('/').rsplit('/', 1)[-1]
        if scope.get('path','').rstrip('/').endswith('/eezy/chat'):
            endpoint = 'eezy_chat'
        if scope['type'] != 'http' or scope.get('method') != 'POST' or endpoint not in ENDPOINTS | {'eezy_chat'}:
            return await self.app(scope, receive, send)

        token = trace_id.set(uuid4().hex)
        start = perf_counter()
        clock_token = request_start.set(start)
        status, first, complete, stream, failed, receipt = 0, None, False, False, False, False
        buffer = bytearray()
        reset_count = 0
        record('request', endpoint=endpoint)

        async def observe(message):
            nonlocal status, first, complete, stream, failed, receipt, reset_count
            await send(message)
            if message['type'] == 'http.response.start':
                status = message['status']
                stream = any(k.lower() == b'content-type' and b'text/event-stream' in v
                             for k,v in message.get('headers', []))
                record('headers', ms=round(1000*(perf_counter()-start), 2), status=status)
            elif message['type'] == 'http.response.body':
                if stream:
                    buffer.extend(message.get('body', b''))
                    while (end := buffer.find(b'\n\n')) >= 0:
                        frame = bytes(buffer[:end])
                        del buffer[:end+2]
                        if not frame.startswith(b'data:') or len(frame) > 2_000_000:
                            continue
                        try:
                            event = json.loads(frame[5:])
                        except (ValueError, UnicodeError, RecursionError):
                            continue
                        if not isinstance(event, dict):
                            continue
                        kind = event.get('type')
                        if kind == 'done' and event.get('message_id'):
                            record('receipt', key=receipt_key(event['message_id']))
                        failed |= kind == 'error'
                        receipt |= kind == 'done'
                        reset_count += kind == 'reset'
                        if first is None and (event.get('delta') or event.get('content') or kind in ('done','capture')):
                            first = round(1000*(perf_counter()-start), 2)
                            record('first_answer', ms=first)
                    if len(buffer) > 2_000_000:
                        buffer.clear()
                if not message.get('more_body', False):
                    complete = True
                    if not stream and status < 400 and first is None:
                        first = round(1000*(perf_counter()-start), 2)

        try:
            await self.app(scope, receive, observe)
        finally:
            record('complete', ms=round(1000*(perf_counter()-start), 2), first_answer_ms=first,
                   status=status, endpoint=endpoint, resets=reset_count,
                   outcome=('interrupted' if not complete else 'failed' if failed or status>=400
                            else 'unconfirmed_stream' if stream and not receipt else 'complete'))
            request_start.reset(clock_token)
            trace_id.reset(token)
