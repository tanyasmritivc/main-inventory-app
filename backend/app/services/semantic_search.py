"""Related-item discovery for GLM, using only the caller's authorized item rows."""
from array import array
from contextvars import ContextVar
from collections import OrderedDict
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from math import isfinite, sqrt
from operator import mul
import logging
import re
from threading import Lock
from time import monotonic

import httpx

MODEL = 'Qwen/Qwen3-Embedding-8B'
URL = 'https://llm.ftctools.com/embedding/v1/embeddings'
INSTRUCTION = 'Instruct: Retrieve inventory items that meet the described need.\nQuery: '
log = logging.getLogger(__name__)
_client = httpx.Client(timeout=httpx.Timeout(3, connect=1))
metrics = ContextVar('embedding_metrics', default=None)
_cache = OrderedDict()
_lock = Lock()
_worker = ThreadPoolExecutor(max_workers=1, thread_name_prefix='inventory-embeddings')
_busy = False
_retry_at = 0.0


def document_v1(item):
    return '\n'.join(f'{field}: {item[field]}' for field in
                     ('name', 'part_number', 'brand', 'category', 'subcategory') if item.get(field))[:600]


def document(item):
    identity = document_v1(item)
    description = item.get('description')
    if identity and isinstance(description, str) and description.strip():
        return (identity + '\ndescription: ' + description.strip()[:240])[:800]
    return identity


def identifier(query):
    return bool(re.fullmatch(r'(?=[\w./-]*[0-9])[\w./-]+', query.strip()))


def vectors(texts, key, timeout):
    started = monotonic()
    stat = metrics.get()
    try:
        response = _client.post(URL, headers={'Authorization': 'Bearer ' + key}, json={'model': MODEL, 'input': texts}, timeout=timeout)
        response.raise_for_status()
    finally:
        if stat is not None:
            stat['embedding_calls'] += 1
            stat['embedding_ms'] += 1000*(monotonic()-started)
    entries = sorted(response.json()['data'], key=lambda entry: entry['index'])
    if [e['index'] for e in entries] != list(range(len(texts))):
        raise ValueError('Unexpected embedding count')
    result = []
    for entry in entries:
        raw = entry['embedding']
        if len(raw) != 4096:
            raise ValueError('Unexpected embedding size')
        length = sqrt(sum(x*x for x in raw))
        if not isfinite(length) or length == 0:
            raise ValueError('Invalid embedding')
        result.append(array('f', (x/length for x in raw)))
    return result


def _store(entries):
    with _lock:
        for digest, vec in entries:
            _cache[digest] = vec
            _cache.move_to_end(digest)
        while len(_cache) > 4096:
            _cache.popitem(last=False)


def _index(missing, key):
    global _busy, _retry_at
    try:
        for offset in range(0, len(missing), 32):
            batch = missing[offset:offset+32]
            _store(zip((k for k, _ in batch), vectors([s for _, s in batch], key, 15)))
    except (httpx.HTTPError, ValueError, KeyError, TypeError, OverflowError):
        with _lock:
            _retry_at = monotonic() + 30
        log.info('inventory_embedding_index_unavailable')
    finally:
        with _lock:
            _busy = False


def related(query, rows, key, limit=5, *, describe=document, min_score=0.54):
    """Cold indexes fill in the background. Cached vectors never confer item access."""
    global _busy, _retry_at
    if not key or not query.strip() or identifier(query):
        return []
    candidates = []
    missing = {}
    for row in rows:
        text = describe(row)
        if text:
            digest = sha256(text.encode()).digest()
            candidates.append((row, digest))
            missing[digest] = text
    prompt = INSTRUCTION + query.strip()[:500]
    query_key = sha256(prompt.encode()).digest()
    with _lock:
        if monotonic() < _retry_at:
            return []
        available = {digest: _cache[digest] for digest in missing if digest in _cache}
        for digest in available:
            del missing[digest]
            _cache.move_to_end(digest)
        if missing and not _busy:
            _busy = True
            _worker.submit(_index, list(missing.items())[:4096], key)
        query_vector = _cache.get(query_key)
    stat = metrics.get()
    if stat is not None:
        stat['cached_documents'] += len(available)
        stat['requested_documents'] += len(available) + len(missing)
        stat['query_cache_hits'] += int(query_vector is not None)
        stat['query_cache_checks'] += 1
    if not available:
        return []
    if query_vector is None:
        try:
            from app.services.prompt_timing import measurement
            with measurement("query_embedding"):
                query_vector = vectors([prompt], key, 2)[0]
            _store([(query_key, query_vector)])
        except (httpx.HTTPError, ValueError, KeyError, TypeError, OverflowError) as exc:
            if stat is not None:
                stat["embedding_failures"] += 1
                stat["embedding_timeouts"] += int(isinstance(exc,httpx.TimeoutException))
            with _lock:
                _retry_at = monotonic() + 15
            return []
    started = monotonic()
    from app.services.prompt_timing import measurement
    with measurement("vector_scoring"):
        scores = {digest: sum(map(mul, query_vector, vector)) for digest, vector in available.items()}
    if stat is not None:
        stat['vector_ms'] += 1000*(monotonic()-started)
    ranked = [(scores[digest], row) for row, digest in candidates if scores.get(digest, 0) >= min_score]
    return sorted(ranked, key=lambda pair: -pair[0])[:limit]
