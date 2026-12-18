"""Read saved user turns and direct search receipts for the private operator view."""

from hashlib import sha256
import json
import logging
import re

from search_comparison_report import live_events

from compare_recent_searches import sql


def linked_traces():
    """Only join by saved receipt. An adjacent timestamp can belong to another user."""
    try:
        traces = live_events()
    except (OSError, RuntimeError):
        logging.getLogger(__name__).warning("Prompt journal unavailable for this report")
        return {}
    fields = {
        'inventory_access': ('ms','ok'), 'inventory_load': ('ms','ok'), 'keyword_rank': ('ms','ok'),
        'ranking_context': ('ms','ok'), 'merge_matches': ('ms','ok'),
        'authenticated': (), 'headers': ('ms',), 'query_embedding': ('ms','ok'),
        'vector_scoring': ('ms','ok'),
        'authorize_world': ('ms','ok'), 'resolve_sources': ('ms','ok'),
        'load_draft': ('ms','ok'), 'photo_upload': ('ms','ok'), 'check_quota': ('ms','ok'), 'load_conversation': ('ms','ok'),
        'save_answer': ('ms','ok'), 'search_results': ('hits',),
        'model': ('glm_parts','requested_model','reported_model','ms','ok','prompt_tokens','completion_tokens'),
        'tool': ('operation','ms','ok'),
        'lookup': ('live_ms','ok','baseline_ms','extra_ms','fallback_calls','keyword_hits','related_hits'),
        'complete': ('ms','first_answer_ms','outcome'),
    }
    indexed = {}
    for events in traces:
        stages = [dict(stage=e['stage'], **{k:e[k] for k in fields[e['stage']] if k in e})
                  for e in events if e.get('stage') in fields]
        for kind in ('user_receipt','receipt'):
            keys = {e['key'] for e in events if e.get('stage')==kind and e.get('key')}
            if len(keys)==1:
                key=keys.pop()
                indexed[key] = None if key in indexed else stages
    return indexed


def load_history(probe_dir=None):
    # Join by conversation and the explicit request ID. An automatic assistant
    # notice or the next turn in a busy thread is not a reply to this prompt.
    chat = sql("""
        SELECT json_build_object(
            'at', u.created_at, 'text', u.content, 'route', 'ask',
            'user_id_key', u.id, 'reply_id', a.id, 'model',a.answer_context->'response_metadata'->>'model_version',
            'answer',left(a.content,650), 'reply_ms',
            round(extract(epoch FROM a.created_at - u.created_at) * 1000),
            'steps', ARRAY(
                SELECT step->>'operation'
                FROM jsonb_array_elements(CASE
                    WHEN jsonb_typeof(a.answer_context->'operation_diagnostics')='array'
                    THEN a.answer_context->'operation_diagnostics' ELSE '[]'::jsonb END
                ) WITH ORDINALITY AS ops(step, ord)
                WHERE step->>'operation' IS NOT NULL ORDER BY ord
            )
        ) FROM messages u
        LEFT JOIN LATERAL (
            SELECT a.id, a.created_at, a.answer_context, a.content
            FROM messages a
            WHERE a.conversation_id=u.conversation_id AND a.role='assistant'
                AND a.answer_context->>'request_message_id'=u.id::text
                AND a.created_at>=u.created_at
            ORDER BY a.created_at, a.id LIMIT 1
        ) a ON TRUE
        WHERE u.role='user' AND u.created_at>=now()-interval '30 days'
        ORDER BY u.created_at,u.id
    """)
    direct = sql("""
        SELECT json_build_object('at',created_at,'text',metadata->>'query',
            'route','direct','reply_id',activity_id,'hits',metadata->'results')
        FROM activity_log WHERE event_type='search_items'
            AND created_at>=now()-interval '30 days'
            AND nullif(trim(metadata->>'query'),'') IS NOT NULL
        ORDER BY created_at,activity_id
    """)
    history = chat + direct
    traces = linked_traces()
    for row in history:
        receipt = row.pop('reply_id')
        digest = sha256(str(receipt).encode()).hexdigest() if receipt else ''
        row['case'] = digest[:20] or None
        user_key=row.pop('user_id_key',None)
        user_digest=sha256(str(user_key).encode()).hexdigest()[:24] if user_key else ''
        row['trace'] = traces.get(digest[:24]) or traces.get(user_digest)
        if row.get('answer'):
            row['answer'] = re.sub(r'\[([^\]]+)\]\(findez://[^)]*(?:\)|$)', r'\1',row['answer'])
        if digest and probe_dir:
            file = probe_dir / (digest[:20] + '.json')
            if file.is_file():
                sample = json.loads(file.read_text())
                if sample.get('case')==row['case']:
                    row['probe'] = sample
    return sorted(history, key=lambda row: row['at'], reverse=True)
