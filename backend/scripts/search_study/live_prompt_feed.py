"""Read the operator's journal over SSH. Resolve only saved prompt receipts for display."""
import json
import re
import subprocess
import sys

MARKER = "findez_prompt_v1 "
SAFE = {"trace", "stage", "at", "endpoint", "ms", "ok", "operation", "outcome", "status",
        "glm_parts", "requested_model", "reported_model", "prompt_tokens", "completion_tokens",
        "first_answer_ms", "live_ms", "baseline_ms", "extra_ms", "fallback_calls",
        "hits", "is_query", "kind", "elapsed_ms"}


def label(stage, key):
    if not re.fullmatch(r"[0-9a-f]{24}", key):
        return None
    # The columns and table names below are constants. Only a validated digest enters SQL.
    def match(column):
        return f"left(encode(sha256(convert_to({column}::text,'UTF8')),'hex'),24)='{key}'"
    recent = "created_at >= now()-interval '30 days'"
    if stage == 'user_receipt':
        query = f"SELECT content FROM messages WHERE {recent} AND role='user' AND {match('id')}"
    elif stage == 'activity_receipt':
        query = f"SELECT metadata->>'message' FROM activity_log WHERE {recent} AND event_type='ai_chat' AND {match('activity_id')}"
    else:
        query = f"""SELECT metadata->>'query' FROM activity_log WHERE {recent} AND event_type='search_items' AND {match('activity_id')}
                    UNION ALL SELECT u.content FROM messages a JOIN messages u
                    ON u.id::text=a.answer_context->>'request_message_id' AND u.conversation_id=a.conversation_id
                    WHERE a.{recent} AND u.role='user' AND a.role='assistant' AND {match('a.id')}"""
    raw = subprocess.check_output(['docker','exec','supabase-db','psql','-XAtq','-v','ON_ERROR_STOP=1',
            '-U','postgres','-d','postgres','-c',f'SELECT to_json(t.*) FROM ({query}) AS t(body) LIMIT 2'],
            timeout=5, stderr=subprocess.DEVNULL)
    rows = raw.splitlines()
    return json.loads(rows[0])['body'] if len(rows)==1 else None


def recent_labels():
    # One indexed time-window scan for the replayed journal prefix, avoiding a
    # separate psql launch for each old receipt when a viewer opens the report.
    query = """WITH recent AS (
        SELECT id, conversation_id, role, content, answer_context FROM messages
        WHERE created_at>=now()-interval '30 days'
    ), names(kind,id,body) AS (
        SELECT 'user_receipt',id,content FROM recent WHERE role='user'
        UNION ALL SELECT 'receipt',a.id,u.content FROM recent a JOIN recent u
        ON u.id::text=a.answer_context->>'request_message_id' AND a.conversation_id=u.conversation_id
        WHERE a.role='assistant' AND u.role='user'
        UNION ALL SELECT CASE WHEN event_type='ai_chat' THEN 'activity_receipt' ELSE 'receipt' END,
        activity_id, CASE WHEN event_type='ai_chat' THEN metadata->>'message' ELSE metadata->>'query' END
        FROM activity_log WHERE created_at>=now()-interval '30 days' AND event_type IN ('ai_chat','search_items')
    ) SELECT json_build_array(kind,left(encode(sha256(convert_to(id::text,'UTF8')),'hex'),24),body) FROM names"""
    raw=subprocess.check_output(['docker','exec','supabase-db','psql','-XAtq','-v','ON_ERROR_STOP=1',
           '-U','postgres','-d','postgres','-c',query],timeout=12,stderr=subprocess.DEVNULL)
    names={}
    for line in raw.splitlines():
        kind,key,text=json.loads(line)
        names[kind,key]=None if (kind,key) in names else text
    return names


def main(cursor=None):
    args=['journalctl','-u','findez','--no-pager','--no-tail','--follow','-o','json',
          '--output-fields=MESSAGE','--grep',MARKER]
    if cursor and re.fullmatch(r'[A-Za-z0-9_:;=.\-]{1,512}',cursor):
        args+=['--after-cursor',cursor]
    else:
        args+=['--since','30 days ago']
    try:
        names=recent_labels()
    except (OSError,subprocess.SubprocessError):
        names={}
    with subprocess.Popen(args,stdout=subprocess.PIPE,text=True) as journal:
        try:
            for line in journal.stdout:
                row=json.loads(line)
                raw=json.loads(row['MESSAGE'].split(MARKER,1)[1])
                if not re.fullmatch(r'[0-9a-f]{32}',str(raw.get('trace',''))):
                    continue
                event={k:v for k,v in raw.items() if k in SAFE}
                if raw.get('stage') in ('user_receipt','activity_receipt','receipt'):
                    try:
                        pair=(raw['stage'],raw.get('key',''))
                        if pair not in names:
                            names[pair]=label(*pair)
                        event['text']=names[pair]
                    except (subprocess.SubprocessError,OSError):
                        pass  # Stage data remains usable during a database outage.
                print(json.dumps([row['__CURSOR'],event],separators=(',',':')),flush=True)
        finally:
            journal.terminate()


if __name__=='__main__':
    main(sys.stdin.readline(514).strip() if sys.argv[1:] == ['--stdin'] else None)
