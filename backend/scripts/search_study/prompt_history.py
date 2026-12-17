"""Read saved user turns and direct search receipts for the private operator view."""

from hashlib import sha256

from compare_recent_searches import sql


def load_history():
    # Join by conversation and the explicit request ID. An automatic assistant
    # notice or the next turn in a busy thread is not a reply to this prompt.
    chat = sql("""
        SELECT json_build_object(
            'at', u.created_at, 'text', u.content, 'route', 'ask',
            'reply_id', a.id, 'reply_ms',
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
            SELECT a.id, a.created_at, a.answer_context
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
    for row in history:
        receipt = row.pop('reply_id')
        row['case'] = sha256(str(receipt).encode()).hexdigest()[:20] if receipt else None
    return sorted(history, key=lambda row: row['at'], reverse=True)
