import asyncio
from unittest.mock import AsyncMock, MagicMock

import pytest

from app.services import storage, supabase_client
from app.services.enrichment import worker


@pytest.mark.parametrize('kind, prepared, outcome, keep', [
    ('image', 'ready', 'approved', True),
    ('image', 'ready', 'ready', True),
    ('image', 'ready', 'skipped', False),
    ('image', 'ready', 'no_match', False),
    ('image', 'no_match', 'no_match', False),
    ('classification', 'ready', 'ready', False),
])
def test_job_completion_keeps_referenced_uploads(monkeypatch, kind, prepared, outcome, keep):
    db = MagicMock()
    job = {'id': 'job', 'lease_token': 'lease', 'kind': kind}
    filename = 'stored-photo' if kind == 'image' and prepared == 'ready' else None
    calls = []

    def rpc(name, params):
        calls.append((name, params))
        query = MagicMock()
        query.execute.return_value.data = job if name == 'findez_enrichment_claim' else {'saved': True, 'status': outcome}
        return query

    db.rpc.side_effect = rpc
    monkeypatch.setattr(supabase_client, 'get_supabase_raw', lambda: db)
    monkeypatch.setattr(worker, 'process', AsyncMock(return_value=(prepared, {}, filename)))
    delete = MagicMock()
    monkeypatch.setattr(storage, 'delete_image', delete)
    assert asyncio.run(worker.run_once())
    name, params = calls[-1]
    if filename:
        assert name == 'findez_finish_product_photo'
        assert 'p_status' not in params
    else:
        assert name == 'findez_enrichment_finish'
        assert params['p_status'] == prepared
    if filename and not keep:
        delete.assert_called_once_with(path=filename)
    else:
        delete.assert_not_called()
