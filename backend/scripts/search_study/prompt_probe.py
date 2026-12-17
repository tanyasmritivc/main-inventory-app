"""Re-run just the lookup for one saved read-only Ask turn in its current scope."""
import argparse
import os
import re
from collections import Counter
from datetime import datetime, timezone
from hashlib import sha256
from pathlib import Path
from time import perf_counter

from app.services import semantic_search as sem
from app.services.items_repo import list_items
from app.services.personalization.repository import search_context
from app.services.personalization.scoring import rank_rows
from app.services.resource_access import begin_actor
from app.services.world_chat import directory, in_inventory
from compare_recent_searches import glm, sql
from snapshot import save


def measured(fn):
    start = perf_counter()
    value = fn()
    return value, round((perf_counter() - start) * 1000, 2)


def probe(case, output):
    if not re.fullmatch('[0-9a-f]{20}', case):
        raise ValueError('Expected a private dashboard case key.')
    rows = sql(f"""
        SELECT json_build_object('actor',c.user_id,'world',c.world_key,'prompt',u.content,
            'links',a.answer_context->'resource_links','ops',a.answer_context->'operation_diagnostics')
        FROM messages a JOIN conversations c ON c.id=a.conversation_id
        JOIN messages u ON u.id::text=a.answer_context->>'request_message_id' AND u.conversation_id=c.id
        WHERE a.role='assistant' AND u.role='user' AND c.world_key IS NOT NULL
          AND a.created_at>=now()-interval '30 days'
          AND NOT(coalesce(a.answer_context,'{{}}') ? 'space_chat' OR coalesce(u.answer_context,'{{}}') ? 'space_chat')
          AND left(encode(sha256(convert_to(a.id::text,'UTF8')),'hex'),20)='{case}'
    """)
    if len(rows) != 1:
        raise ValueError('No eligible saved turn.')
    turn = rows[0]
    if not turn['ops'] or not all(o.get('read_only') is True for o in turn['ops']):
        raise ValueError('Probe requires read-only operations.')
    actor, world = turn['actor'], turn['world']
    begin_actor(actor)
    items, aliases, scores = [], [], {}
    for inv in directory(actor, world)['inventories']:
        with in_inventory(actor, world, inv['inventory_id']) as scope:
            items.extend(list_items(user_id=scope['owner_user_id']))
            ctx = search_context() or {}
            aliases.extend(ctx.get('aliases', []))
            scores.update(ctx.get('scores', {}))
    if not items:
        raise ValueError('No currently accessible records to compare.')
    refs = {link['id'] for link in turn['links'] or [] if link.get('kind')=='item'}
    def outcome(found):
        return {'returned':len(found), 'reference_rank':next((i for i,r in enumerate(found,1) if r['item_id'] in refs),None)}
    q = turn['prompt']
    key = os.environ['QWEN_EMBEDDING_KEY']
    docs = sorted({sem.document(r) for r in items} - {''})
    def prepare():
        for i in range(0,len(docs),24):
            batch=docs[i:i+24]
            sem._store(zip((sha256(text.encode()).digest() for text in batch),sem.vectors(batch,key,30)))
    _, index_ms=measured(prepare)
    def semantic(query):
        stats=Counter()
        token=sem.metrics.set(stats)
        try:
            ranked,ms=measured(lambda:sem.related(query,items,key,limit=5,min_score=0.50))
        finally:
            sem.metrics.reset(token)
        return dict(outcome([r for _,r in ranked]),ms=ms,counters=dict(stats),
                    top_cosine=round(ranked[0][0],4) if ranked else None)
    raw=semantic(q)
    phrase,glm_ms=measured(lambda:glm('Return only a concise inventory item lookup phrase. Preserve identifying words and sizes.',q))
    phrase=phrase.strip()[:200]
    lexical,word_ms=measured(lambda:rank_rows(items,phrase,aliases,scores))
    combined=semantic(phrase)
    save(output,dict(case=case, at=datetime.now(timezone.utc).isoformat(),items=len(items),
        documents=len(docs),index_ms=index_ms,reference_count=len(refs),qwen=raw,phrase=phrase,
        glm_ms=glm_ms,word_ms=word_ms,words=outcome(lexical[:5]),combined=combined))


if __name__=='__main__':
    os.umask(0o077)
    p=argparse.ArgumentParser()
    p.add_argument('case')
    p.add_argument('output',type=Path)
    args=p.parse_args()
    probe(args.case,args.output)
