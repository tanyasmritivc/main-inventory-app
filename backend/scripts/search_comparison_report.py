"""Build the private, downloadable operator report from paired replays and live traces."""
import argparse
import csv
import io
import json
import math
import subprocess
from collections import defaultdict
from datetime import datetime, timezone
from html import escape
from pathlib import Path
from statistics import median

ARMS = ('keyword','existing','optimized')
NAMES = {'keyword':'Keyword','existing':'Previous production search','optimized':'Optimized Qwen + GLM'}
GROUPS = {'recent':'Ask searches','direct':'Direct searches','labeled':'Labeled checks'}
MARKER = 'findez_prompt_v1 '


def live_events():
    process = subprocess.run(['journalctl','--unit=findez','--no-pager','-o','cat','--since','30 days ago',
                              '--grep',MARKER], capture_output=True, text=True)
    if process.returncode not in (0,1) or process.stderr.strip():
        raise RuntimeError('The FindEZ prompt journal is unavailable')
    traces = defaultdict(list)
    for line in process.stdout.splitlines():
        try:
            event = json.loads(line.split(MARKER,1)[1])
        except (IndexError,ValueError):
            continue
        traces[event['trace']].append(event)
    return list(traces.values())


def table(headers, rows):
    def cells(tag, entries):
        return ''.join('<'+tag+'>'+escape(str(x))+'</'+tag+'>' for x in entries)
    body = ''.join('<tr>'+cells('td',r)+'</tr>' for r in rows)
    if not body:
        body = '<tr><td colspan="'+str(len(headers))+'">No observations in this window.</td></tr>'
    return '<div class="scroll"><table><thead><tr>'+cells('th', headers)+'</tr></thead><tbody>'+body+'</tbody></table></div>'


def percentiles(values):
    if not values:
        return '—'
    values = sorted(values)
    return f'{median(values):,.2f} / {values[math.ceil(.95*len(values))-1]:,.2f}'


def fraction(rows, key, denominator=None):
    valid = [r for r in rows if key in r]
    total = len(valid) if denominator is None else denominator
    return f'{sum(bool(r[key]) for r in valid)} / {total}' if total else '—'


def csv_text(rows, fields):
    out = io.StringIO()
    writer = csv.DictWriter(out, fieldnames=fields, extrasaction='ignore')
    writer.writeheader()
    writer.writerows(rows)
    return out.getvalue()


def write_file(directory, filename, content):
    tmp = directory/(filename+'.tmp')
    tmp.write_text(content)
    tmp.replace(directory/filename)


def generate(benchmark, traces, target):
    target.mkdir(mode=0o700,parents=True,exist_ok=True)
    now = datetime.now(timezone.utc).isoformat(timespec='seconds')
    coverage = {e['kind'].split('.')[-1]:e['count'] for e in benchmark['events']}
    scores, pairs, examples = [], [], []
    by_key = {}
    for group, label in GROUPS.items():
        cases = benchmark[group]
        for arm in ARMS:
            values = [c['arms'][arm] for c in cases]
            eligible = sum('reference_at_5' in v for v in values)
            scores.append([label,NAMES[arm],len(values),fraction(values,'returned'),fraction(values,'reference_at_5'),
                fraction(values,'answer_match',eligible),sum('answer_error' in v for v in values),
                percentiles([v['retrieval_ms'] for v in values]),percentiles([v['answer_ms'] for v in values])])
        for c in cases:
            if c.get('receipt'):
                by_key[c['receipt']] = (group,c['case'])
            rating = benchmark.get('ratings_by_receipt',{}).get(c.get('receipt'))
            for arm, row in c['arms'].items():
                pairs.append({'cohort':group,'case':c['case'],'arm':arm,**row,'human_rating':rating,
                              'index_and_query_warmup_ms':c['index_and_query_warmup_ms'], 'original_reply_ms':c.get('original_reply_ms'),
                              'shared_query_planning_ms':c.get('shared_query_planning_ms')})
            def cell(arm):
                row = c['arms'][arm]
                grade = ('error' if row.get('answer_error') else 'match' if row.get('answer_match')
                         else 'miss' if 'answer_match' in row else 'ungraded')
                return f"{row['retrieval_ms']:.2f} + {row['answer_ms']:.0f} ms · {grade}"
            examples.append([label,c['case'],cell('existing'),cell('optimized'),c.get('original_reply_ms') if c.get('original_reply_ms') is not None else '—',rating if rating is not None else '—'])
    turns = []
    timelines = {}
    for stages in traces:
        if any(e['stage']=='search_results' and e.get('is_query') is False for e in stages):
            continue
        finished = next((e for e in stages if e['stage']=='complete'),{})
        first = next((e for e in stages if e['stage']=='request'),stages[0])
        models = [e for e in stages if e['stage']=='model']
        lookups = [e for e in stages if e['stage']=='lookup']
        receipt = next((e['key'] for e in stages if e['stage']=='receipt'),None)
        timelines[first['trace']] = [[e['at'][11:23],e['stage'],e.get('operation') or e.get('reported_model') or e.get('requested_model') or '—',
                    e.get('ms',e.get('live_ms','—'))] for e in stages]
        turns.append({'at':first['at'],'trace':first['trace'],'route':first.get('endpoint',finished.get('endpoint')),
                      'outcome':finished.get('outcome','unfinished'),'http_status':finished.get('status'),
                      'first_answer_ms':finished.get('first_answer_ms'),'total_ms':finished.get('ms'),
                      'model_calls':len(models),'model_ms':round(sum(e['ms'] for e in models),2),
                      'lookups':len(lookups),'fallback_ms':round(sum(e['extra_ms'] for e in lookups),2),
                      'replay':str(by_key[receipt]) if receipt in by_key else '',
                      'human_rating':benchmark.get('ratings_by_receipt',{}).get(receipt)})
    turns.sort(key=lambda t:t['at'], reverse=True)
    write_file(target,'comparison.csv',csv_text(pairs,['cohort','case','arm','returned','retrieval_ms','answer_ms',
        'reference_at_5','answer_match','abstained','answer_error','human_rating','shared_query_planning_ms',
        'index_and_query_warmup_ms','original_reply_ms']))
    write_file(target,'responses.csv',csv_text(turns,['at','trace','route','outcome','http_status','first_answer_ms','total_ms',
        'model_calls','model_ms','lookups','fallback_ms','replay','human_rating']))
    write_file(target,'report.json',json.dumps({'generated_at':now,'benchmark':benchmark,'responses':turns,'stages':traces}))
    html = ['''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>FindEZ search comparison</title><style>
:root{color-scheme:light dark;font:16px/1.55 system-ui}body{max-width:1250px;margin:3rem auto;padding:0 1rem}
h1,h2{line-height:1.2;font-weight:550}h2{margin-top:2.3rem}p{max-width:90ch}
nav{display:flex;gap:12px;flex-wrap:wrap}a{color:LinkText;text-underline-offset:3px}
nav a{padding:.45rem .8rem;border:1px solid #8888;border-radius:10px;text-decoration:none}
.scroll{overflow:auto}table{border-collapse:collapse;font-size:.9rem;width:100%}th,td{padding:8px;text-align:left;border-bottom:1px solid #8885}th{white-space:nowrap}summary{cursor:pointer}
</style><h1>FindEZ search comparison</h1>''',
        f'<p>Updated {escape(now)}. Replay window ends {escape(benchmark["as_of_utc"][:19])} UTC.</p>',
        '<nav><a download href="comparison.csv">Download paired searches</a><a download href="responses.csv">Download live responses</a><a download href="report.json">Download full JSON</a></nav>',
        '<h2>Last 30 days</h2>',f'<p>{coverage.get("search_performed",0)} logged inventory searches · '
        f'{coverage.get("search_succeeded",0)} returned results · {coverage.get("search_failed",0)} empty. '
        f'Replayed {len(benchmark["recent"])} of {benchmark["search_turns"]} Ask search turns and '
        f'{len(benchmark["direct"])} of {benchmark["direct_events"]} direct activities. These sources can overlap.</p>',
        '<h2>Retrieval and answer quality</h2>',
        '<p>Each arm gives the same GLM model up to five candidates. Previous production search used keyword matching with a per-inventory Qwen fallback in Ask, and keyword matching for direct searches. The optimized arm includes item descriptions and runs one Qwen ranking after a global keyword miss. Exact identifiers keep their keyword behavior.</p>',
        table(['Cohort','Search','Cases','Returned','Top 5 or correct empty','GLM selection correct','Answer errors','Retrieval p50 / p95 (ms)','GLM p50 / p95 (ms)'],scores),
        '<p>Labeled checks have a known item or a known correct abstention. Ask scores use links in the original answer as a proxy. Direct searches have no correctness label. An invalid GLM selection counts against correctness when a reference exists. Human ratings refer only to the original response.</p>',
        '<p>Replay uses a current authorized inventory snapshot, warmed embeddings and the recorded direct-search filters. Retrieval timings cover in-memory ranking. GLM timings cover a separate candidate-selection call. Database access, shared query planning and index preparation are outside those two timings.</p>',
        '<h2>Paired searches</h2>',table(['Cohort','Case','Previous retrieval + GLM','Optimized retrieval + GLM','Original saved reply (ms)','Human rating'],examples),
        '<h2>Live responses</h2>',f'<p>{len(turns)} requests observed since instrumentation started within this 30-day window. '
        'First answer measures the first text or answer card sent by the server. The JSON export includes the observed sequence of gateway calls, search operations and response events.</p>',
        table(['UTC','Route','Outcome','First answer (ms)','Total (ms)','Model calls','Search calls','Replay'],[
            [t['at'][:19],t['route'],t['outcome'],t['first_answer_ms'] if t['first_answer_ms'] is not None else '—',
             t['total_ms'] if t['total_ms'] is not None else '—',t['model_calls'],t['lookups'],t['replay'] or '—'] for t in turns[:100]]),
        '<p>The response CSV includes all requests in the window. The latest 100 appear above.</p>',
        '<h2>Response timelines</h2>', ''.join('<details><summary>'+escape(t['at'][:19]+' UTC · '+str(t['route'])+' · '+t['trace'][:8])+
            '</summary>'+table(['UTC','Stage','Operation or model','Milliseconds'],timelines[t['trace']])+'</details>' for t in turns[:100]),
        '</html>']
    write_file(target,'index.html','\n'.join(html))


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('benchmark',type=Path)
    parser.add_argument('target',type=Path)
    opts=parser.parse_args()
    generate(json.loads(opts.benchmark.read_text()),live_events(),opts.target)
