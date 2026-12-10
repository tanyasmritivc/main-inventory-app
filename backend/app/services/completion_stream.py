"""Normalize model chunks without inventing text or exposing tool arguments."""
import re
from types import SimpleNamespace
from time import monotonic
from app.services.chat_response_style import format_chat_reply

MAX_TOOL_CALLS = 16


class CompletionStreamError(RuntimeError):
    """A fixed parser reason safe to log; never contains provider text or arguments."""
    def __init__(self, code, message):
        super().__init__(message)
        self.code = code



# Provider control tokens occasionally arrive in the text channel instead of
# native tool_calls. Never interpret that text as permission to execute tools.
_CONTROL_TAGS = ('tool_call', 'tool_calls', 'arg_key', 'arg_value', 'think', 'thinking')
_CONTROL_MARKUP = re.compile(r'<\s*/?\s*(?:' + '|'.join(_CONTROL_TAGS) + r')(?:[\s>/])|<\|(?:tool_call|tool_calls|function_call|analysis)(?:[\s|>])', re.I)
_CONTROL_STARTS = tuple(prefix + tag for tag in _CONTROL_TAGS for prefix in ('<', '</')) + (
    '<|tool_call', '<|tool_calls', '<|function_call', '<|analysis')


def public_text_prefix(text, *, final=False):
    """Hold ambiguous token prefixes across chunks; reject control markup."""
    if _CONTROL_MARKUP.search(text):
        raise CompletionStreamError('control_markup', 'The model returned invalid response formatting')
    # Only an unfinished trailing tag is held. Ordinary comparisons and HTML
    # remain text, and final plain '<' is allowed. Control prefixes at EOF fail
    # closed rather than exposing a truncated protocol token.
    start = text.rfind('<')
    if start >= 0:
        tail = re.sub(r'\s+', '', text[start:]).lower()
        if tail and any(marker.startswith(tail) for marker in _CONTROL_STARTS):
            if final and len(tail) > 2:
                raise CompletionStreamError('control_markup', 'The model returned invalid response formatting')
            if not final:
                return text[:start]
    return text


def completion_events(response, *, report_activity=False, thinking_message='Thinking through your request...'):
    """Yield text deltas then the assembled model message.

    The gateway can deliver a whole model message in one event. Support that
    representation as well as incremental delta/tool-call fragments.
    """
    chunks = (response,) if hasattr(response, 'choices') else response
    parts, calls = [], {}
    emitted = ""
    activity = None
    activity_started = monotonic()
    still_reported = False
    last_update = None
    try:
        for chunk in chunks:
            choices = getattr(chunk, 'choices', None) or []
            if not choices:
                continue
            choice = choices[0]
            # A final `message` is a complete snapshot, not another delta. Some
            # gateways emit both; concatenating them repeats the answer/tools.
            delta = getattr(choice, 'delta', None)
            snapshot = delta is None
            if snapshot:
                delta = getattr(choice, 'message', None)
            if getattr(choice, 'finish_reason', None) in ('length', 'content_filter'):
                raise CompletionStreamError('output_limit' if choice.finish_reason == 'length' else 'content_filter', 'The model answer was interrupted')
            if delta is None:
                continue
            # Liveness is evidence of a received model chunk, not a timer claiming
            # that a stalled provider is still working. No content leaves here.
            if report_activity and any(getattr(delta, key, None) for key in ('reasoning_content', 'content', 'tool_calls')):
                now = monotonic()
                if last_update is None or now - last_update >= 5:
                    last_update = now
                    yield {'type': 'activity', 'source': 'model'}
            # Only fixed activity labels leave this boundary. Never expose or
            # summarize reasoning text, tool arguments, or arbitrary tool names.
            if report_activity and not activity and getattr(delta, 'reasoning_content', None):
                activity = thinking_message
                activity_started = monotonic()
                yield {'type': 'status', 'message': activity}
            completed_calls = getattr(delta, 'tool_calls', None) or []
            if snapshot and completed_calls:
                if len(completed_calls) < len(calls):
                    raise CompletionStreamError('snapshot_mismatch', 'The model removed a completed tool call')
                # Compare a final full array against prior deltas by order, even
                # if the gateway used nonzero stream indices. Do not duplicate.
                calls = {i: value for i, (_, value) in enumerate(sorted(calls.items()))}
            for fallback_index, call in enumerate(completed_calls):
                # Full messages use array position; `index` belongs to delta
                # chunks. Some gateways repeat index=0 on every completed call.
                index = None if snapshot else getattr(call, 'index', None)
                index = fallback_index if index is None else index
                # Five legitimate lookups previously failed at index 4 and
                # restarted generation. Bound the batch, not a four-item task.
                if type(index) is not int or not 0 <= index < MAX_TOOL_CALLS:
                    raise CompletionStreamError('tool_index', 'Invalid model tool index')
                entry = calls.setdefault(index, {'id': '', 'name': '', 'arguments': ''})
                function = getattr(call, 'function', None)
                for key, fragment in (('id', getattr(call, 'id', None)),
                                      ('name', getattr(function, 'name', None)),
                                      ('arguments', getattr(function, 'arguments', None))):
                    if not fragment:
                        continue
                    if not isinstance(fragment, str):
                        raise CompletionStreamError('tool_type', 'Invalid model tool fragment')
                    if snapshot:
                        if not fragment.startswith(entry[key]):
                            raise CompletionStreamError('snapshot_mismatch', 'The model changed its completed tool call')
                        entry[key] = fragment
                    elif key != 'arguments' and fragment == entry[key]:
                        # Tool identity may be repeated on each argument delta.
                        continue
                    else:
                        entry[key] += fragment
                if len(entry['arguments']) > 8000 or len(entry['name']) > 200 or len(entry['id']) > 300:
                    raise CompletionStreamError('tool_size', 'Model tool call is too large')
            if report_activity and calls:
                from app.services.chat_progress import planning_status
                label = planning_status(next(iter(calls.values()))['name'])
                if activity != label:
                    activity = label
                    activity_started = monotonic()
                    still_reported = False
                    yield {'type': 'status', 'message': label}
            if report_activity and activity and not still_reported and monotonic() - activity_started >= 15:
                still_reported = True
                yield {'type': 'status', 'message': 'Still ' + activity[0].lower() + activity[1:]}
            content = getattr(delta, 'content', None)
            if content:
                if not isinstance(content, str):
                    raise CompletionStreamError('text_type', 'Invalid model text')
                if snapshot:
                    if not content.startswith(''.join(parts)):
                        raise CompletionStreamError('snapshot_mismatch', 'The model changed its completed answer')
                    parts = [content]
                else:
                    parts.append(content)
                if not calls:
                    # Keep punctuation identical to the saved answer, even when
                    # whitespace around an em dash spans several network chunks.
                    safe = format_chat_reply(public_text_prefix(''.join(parts))).rstrip(' \t')
                    delta = safe[len(emitted):]
                    emitted = safe
                    if delta:
                        yield {'type': 'delta', 'delta': delta}
        normalized = format_chat_reply(public_text_prefix(''.join(parts), final=True))
        # Some gateways attach an empty tool slot to an ordinary text answer.
        # Inspect fully assembled slots so late identity fragments still work.
        complete_calls = []
        ids = set()
        for _, entry in sorted(calls.items()):
            call_id, name = entry['id'], entry['name']
            if not call_id and not name and entry['arguments'].strip() in ('', '{}'):
                continue
            if not call_id.strip() or not name.strip() or call_id in ids:
                raise CompletionStreamError('invalid_tool_call', 'Incomplete or duplicate model tool identity')
            ids.add(call_id)
            complete_calls.append(SimpleNamespace(id=call_id, function=SimpleNamespace(
                name=name, arguments=entry['arguments'])))
        if calls and not complete_calls and not normalized.strip():
            raise CompletionStreamError('invalid_tool_call', 'The model returned an empty tool request')
        if not complete_calls and len(normalized) > len(emitted):
            yield {'type': 'delta', 'delta': normalized[len(emitted):]}
        yield {'type': 'completion', 'content': normalized, 'tool_calls': complete_calls}
    finally:
        close = getattr(response, 'close', None)
        if close:
            close()


async def async_completion_events(response):
    """Read blocking HTTP chunks off the event loop, one at a time."""
    async for event in async_iterate(completion_events(response)):
        yield event


async def async_iterate(iterator):
    import asyncio
    sentinel = object()
    try:
        while True:
            # Shield the read so cancellation never closes an executing generator.
            pending = asyncio.create_task(asyncio.to_thread(next, iterator, sentinel))
            try:
                event = await asyncio.shield(pending)
            except asyncio.CancelledError:
                def close_after_read(task):
                    try:
                        task.result()
                    except BaseException:
                        pass
                    iterator.close()
                pending.add_done_callback(close_after_read)
                raise
            if event is sentinel:
                return
            yield event
    finally:
        if pending.done():
            iterator.close()
