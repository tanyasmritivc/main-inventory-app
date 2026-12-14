"""Small, labeled inventory lookup benchmark. Uses synthetic inventory only."""
import hashlib,json,sys,time,statistics,logging,os
from pathlib import Path
from uuid import uuid4
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from app.services.personalization.scoring import rank_rows
from app.services.agent_gateway_client import gateway_completion
from app.core.config import get_settings
from app.services import semantic_search as sem
logging.disable(logging.CRITICAL)
key=os.environ['QWEN_EMBEDDING_KEY']
parts=[('PN-F305','10 mm deep socket'),('PN-F099','Vernier caliper'),('PN-F088','Digital multimeter'),('PN-F040','Safety glasses'),('PN-F022','Radial ball bearing'),('PN-F077','Adjustable wrench'),('PN-F010','Cable ties'),('PN-F021','Threadlocker compound')]
queries=[('PN-F305',0),('Vernier caliper',1),('Digital multimeter',2),('how can I protect my eyes from flying chips',3),('hold a bundle of loose wires together',6),('stop a bolt from rattling loose',7),('check electrical continuity',2),('measure the outside diameter of this shaft precisely',1),('support a spinning axle with low friction',4),('measure the pH of water',None),('PN-F304',None),('which tool can cut glass',None)]
rows=[dict(item_id=str(i),part_number=p,name=n) for i,(p,n) in enumerate(parts)]
docs=[sem.document(x) for x in rows]
sem._store(zip([hashlib.sha256(d.encode()).digest() for d in docs],sem.vectors(docs,key,45)))
stats={k:dict(top1=0,answer=0,latency=[]) for k in ('baseline','hybrid')}
for query,expected in queries:
    for arm in stats:
        t=time.perf_counter()
        lex=rank_rows(rows,query,[],{})
        ranked=lex if lex or arm=='baseline' else [r for _,r in sem.related(query,rows,key)]
        ids=[int(r['item_id']) for r in ranked[:5]]
        stats[arm]['top1']+= (ids[0] if ids else None)==expected
        shortlist=[dict(id=i,name=rows[i]['name'],part=rows[i]['part_number']) for i in ids]
        res=gateway_completion(messages=[dict(role='system',content='Choose the inventory candidate that directly meets the user request. Return only its integer id. If none meet the need or an exact identifier differs, return -1.'),dict(role='user',content=json.dumps(dict(query=query,candidates=shortlist)))],model=get_settings().findez_chat_vision_model,conversation_id=str(uuid4()),max_tokens=20,request_timeout_seconds=25,temperature=0)
        answer=(res.choices[0].message.content or '').strip()
        stats[arm]['answer']+=answer==str(expected if expected is not None else -1)
        stats[arm]['latency'].append(time.perf_counter()-t)
for arm,s in stats.items():
    s['median_seconds']=round(statistics.median(s.pop('latency')),3)
print(json.dumps(dict(cases=len(queries),results=stats)))
