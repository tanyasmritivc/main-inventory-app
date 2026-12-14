from unittest.mock import patch

from app.services.part_numbers import next_number
from app.services import semantic_search as sem


def test_part_sequences_consider_existing_codes_and_legacy_names():
    rows = [{'name': 'PN-F305'}, {'part_number': 'PN-F99'}, {'part_number': 'X-950'}]
    assert next_number(rows) == 'PN-F306'
    assert next_number([{'part_number': 'KIT-009'}]) == 'KIT-010'
    assert next_number([]) == 'PN-001'


def test_vectors_cannot_expose_an_item_from_another_scope():
    rows = [{'name': 'bearing', 'item_id': 'first'}, {'name': 'wrench', 'item_id': 'second'}]
    sem._cache.clear()
    with patch.object(sem, 'vectors', side_effect=lambda texts, *_: [[1, 0] if 'wrench' not in x else [0, 1] for x in texts]):
        assert sem.related('rotating shaft', rows, 'test') == []
        sem._worker.submit(lambda: None).result()
        assert sem.related('rotating shaft', rows[:1], 'test')[0][1]['item_id'] == 'first'
        assert sem.related('rotating shaft', rows[1:], 'test') == []
        assert sem.related('PN-F305', rows, 'test') == []
        assert sem.related('rotating shaft', [], 'test') == []
    sem._cache.clear()


def test_case_variants_share_one_sequence_and_wildcards_are_literal():
    from unittest.mock import MagicMock
    from app.services.part_numbers import suggest
    client = MagicMock()
    query = client.table.return_value.select.return_value.eq.return_value
    query.ilike.return_value.order.return_value.range.return_value.execute.return_value.data = [
        {'location': 'DB_Lab', 'part_number': 'PN-F296'},
        {'location': 'db_lab', 'part_number': 'PN-F305'},
        {'location': 'dbXlab', 'part_number': 'PN-F900'},
    ]
    with patch('app.services.part_numbers.get_supabase_admin', return_value=client):
        assert suggest('owner', 'DB_Lab') == 'PN-F306'
    query.ilike.assert_called_once_with('location', r'DB\_Lab')
