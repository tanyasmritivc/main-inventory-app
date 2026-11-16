from uuid import uuid4
from copy import deepcopy
import pytest
from pydantic import ValidationError
from app.schemas.world_game import Layout, Event, SaveLayout, Placement
from app.services import world_rules as rules, world_game as game


@pytest.mark.parametrize('threshold,index', list(enumerate(rules.LEVELS)))
def test_levels_at_boundaries(threshold, index):
    assert rules.level(index) == threshold + 1
    if index:
        assert rules.level(index - 1) == threshold


def test_unlocks_survive_a_season_reset():
    assert rules.level(0) == 1
    assert 15 in rules.unlocks(6)['styles']
    assert 'robot' in rules.unlocks(6)['pieces']
    assert 'robot' not in rules.unlocks(2)['pieces']


@pytest.mark.parametrize('bad', [
    {'floor': 16}, {'floor': True}, {'v': 1}, {'places': {'item:not-a-uuid': {'x': 0, 'z': 0}}},
    {'pieces': [{'id': str(uuid4()), 't': 'unknown', 'x': 0, 'z': 0}]},
    {'pieces': [{'id': str(uuid4()), 't': 'table', 'x': float('nan'), 'z': 0}]},
    {'pieces': [{'id': str(uuid4()), 't': 'table', 'x': 6, 'z': 0}]},
    {'items': [{'name': 'Forged item'}]},
])
def test_layout_rejects_invalid_metadata(bad):
    with pytest.raises(ValidationError):
        Layout.model_validate(bad)


def test_duplicate_piece_ids_do_not_farm_build_xp():
    piece = {'id': str(uuid4()), 't': 'table', 'x': 0, 'z': 0}
    with pytest.raises(ValidationError):
        Layout(pieces=[piece, piece])


def test_event_never_accepts_client_xp_or_arbitrary_results():
    ref = str(uuid4())
    for payload in [dict(kind='scan', ref=ref, xp=100), dict(kind='game', ref=ref),
                    dict(kind='game', ref=ref, value={'game': 'count', 'right': 6}),
                    dict(kind='game', ref=ref, value={'game': 'count', 'right': True})]:
        with pytest.raises(ValidationError):
            Event.model_validate(payload)


def test_low_stock_needs_a_saved_enabled_threshold():
    item = {'item_id': 'item', 'space_id': 'space', 'name': 'M3 screws', 'quantity': 0,
            'location': 'Lab', 'reorder_enabled': False, 'reorder_threshold': 4}
    assert not game.clean_item(item, {}, {}, {})['running_low']
    item['reorder_enabled'] = True
    assert game.clean_item(item, {}, {}, {})['running_low']
    item['reorder_threshold'] = None
    assert not game.clean_item(item, {}, {}, {})['running_low']


def test_public_projection_hides_identity_counts_location_and_photos():
    ident = str(uuid4())
    room = {'name': 'Private lab', 'layout': {'v': 2, 'floor': 0, 'pieces': [],
            'places': {'item:' + ident: {'x': 1, 'z': 1}}}, 'capped': False,
            'items': [{'id': ident, 'name': 'M3 screws', 'quantity': 7, 'running_low': True,
                       'location': 'Private lab', 'bin': 'Drawer 3', 'container': 'Cabinet', 'photo': 'private-image'}]}
    share = {'token': 'x' * 32, 'show_counts': False, 'show_locations': False, 'show_photos': False}
    before = deepcopy(room)
    result = game.public_projection(room, share)
    assert result['name'] == 'Shared space'
    assert set(result['items'][0]) == {'id', 'name'}
    assert ident not in str(result)
    assert 'Private lab' not in str(result)
    assert 'private-image' not in str(result)
    assert room == before
    share.update(show_counts=True, show_locations=True)
    result = game.public_projection(room, share)
    assert result['items'][0]['quantity'] == 7
    assert result['items'][0]['bin'] == 'Drawer 3'
    assert 'photo' not in result['items'][0]


def test_shared_storage_keeps_geometry_without_identity_or_location_labels():
    ident = str(uuid4())
    data = {'name': 'Private lab', 'layout': {'v': 2, 'floor': 0, 'pieces': [],
            'places': {'area:' + ident: {'x': 1, 'z': 2}}}, 'capped': False, 'items': [],
            'storage_areas': [{'id': ident, 'kind': 'shelf', 'name': 'Secret cabinet'}]}
    share = {'token': 'x' * 32, 'show_counts': False, 'show_locations': False, 'show_photos': False}
    result = game.public_projection(data, share)
    storage = result['storage'][0]
    assert set(storage) == {'id', 'kind'}
    assert storage['kind'] == 'shelf'
    assert result['layout']['places'][storage['id']] == {'x': 1, 'z': 2}
    assert ident not in str(result) and 'Secret cabinet' not in str(result)
    share['show_locations'] = True
    assert game.public_projection(data, share)['storage'][0]['name'] == 'Secret cabinet'


def test_placement_cannot_change_inventory_identity_or_quantity():
    for key in ('location', 'space_id', 'name', 'quantity', 'inventory_id'):
        with pytest.raises(ValidationError):
            Placement.model_validate({key: 'other'})


def test_layout_write_uses_revision_and_server_rules(monkeypatch):
    calls = []
    monkeypatch.setattr(game, 'rpc', lambda name, **kw: calls.append((name, kw)) or {'saved': True})
    game.save_layout('actor', uuid4(), SaveLayout(layout=Layout(), revision=2))
    name, params = calls[0]
    assert name == 'findez_world_save_layout'
    assert params['p_revision'] == 2
    assert params['p_rules'] == rules.transaction_rules()


def test_world_routes_require_auth_before_accessing_data(monkeypatch):
    from fastapi import FastAPI
    from fastapi.testclient import TestClient
    from app.api.routes.world_game import router
    app = FastAPI()
    app.include_router(router)
    monkeypatch.setattr(game, 'get_supabase_raw', lambda: pytest.fail('Anonymous database access'))
    client = TestClient(app)
    for path in ('/world/me', '/world/spaces', '/world/daily', '/world/shares?space=' + str(uuid4())):
        assert client.get(path).status_code in (401, 403)


def test_unknown_or_revoked_public_share_is_not_loaded(monkeypatch):
    from fastapi import HTTPException
    from unittest.mock import MagicMock
    raw = MagicMock()
    raw.table.return_value.select.return_value.eq.return_value.is_.return_value.limit.return_value.execute.return_value.data = []
    monkeypatch.setattr(game, 'get_supabase_raw', lambda: raw)
    monkeypatch.setattr(game, 'room', lambda *args: pytest.fail('Missing share loaded inventory'))
    with pytest.raises(HTTPException) as exc:
        game.public_room('x' * 32)
    assert exc.value.status_code == 404
    raw.table.return_value.select.return_value.eq.return_value.is_.assert_called_once_with('revoked_at', 'null')


def test_public_share_stops_working_after_creator_loses_access(monkeypatch):
    from fastapi import HTTPException
    from unittest.mock import MagicMock
    raw = MagicMock()
    raw.table.return_value.select.return_value.eq.return_value.is_.return_value.limit.return_value.execute.return_value.data = [
        {'created_by': 'former-editor', 'space_id': 'space'}]
    monkeypatch.setattr(game, 'get_supabase_raw', lambda: raw)
    monkeypatch.setattr(game, 'rpc', lambda *args, **kw: 'viewer')
    monkeypatch.setattr(game, 'room', lambda *args: pytest.fail('Revoked editor loaded public inventory'))
    with pytest.raises(HTTPException) as exc:
        game.public_room('x' * 32)
    assert exc.value.status_code == 404


def test_shared_photos_use_authorized_paths_short_expiry_and_public_origin(monkeypatch):
    from types import SimpleNamespace
    from unittest.mock import MagicMock
    from app.core import config
    from storage3.utils import StorageException
    owner = str(uuid4())
    raw = MagicMock()
    bucket = raw.storage.from_.return_value
    bucket.create_signed_url.return_value = {'signedURL': 'http://storage.internal/storage/v1/object/sign/photos/' + owner + '/photo.jpg?token=example'}
    monkeypatch.setattr(game, 'get_supabase_raw', lambda: raw)
    monkeypatch.setattr(game, 'rpc', lambda *args, **kw: True)
    monkeypatch.setattr(config, 'get_settings', lambda: SimpleNamespace(
        supabase_url='http://storage.internal', supabase_public_url='https://files.example.invalid', supabase_storage_bucket='photos'))
    item = {'id': str(uuid4()), 'name': 'Test item', 'photo': 'https://files.example.invalid/storage/v1/object/public/photos/' + owner + '/photo.jpg'}
    data = {'name': 'Private space', 'layout': None, 'capped': False, 'items': [item]}
    share = {'token': 'x' * 32, 'created_by': owner, 'show_counts': False, 'show_locations': False, 'show_photos': True}
    result = game.public_projection(data, share)
    assert result['items'][0]['photo'].startswith('https://files.example.invalid/')
    bucket.create_signed_url.assert_called_once_with(owner + '/photo.jpg', 60)
    bucket.create_signed_url.side_effect = StorageException('Unavailable')
    assert 'photo' not in game.public_projection(data, share)['items'][0]
    bucket.reset_mock()
    item['photo'] = 'https://untrusted.example.invalid/storage/v1/object/public/photos/' + owner + '/photo.jpg'
    assert 'photo' not in game.public_projection(data, share)['items'][0]
    bucket.create_signed_url.assert_not_called()
