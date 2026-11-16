from unittest.mock import patch
from uuid import uuid4
import pytest
from fastapi import HTTPException
from app.services import world_chat as world, world_tasks as tasks, chat_sources

ACTOR, ORG, INV = [str(uuid4()) for _ in range(3)]
KNOWN = {'hierarchy': 'organization_spaces', 'can_create_space': True,
         'organization': {'name': 'Lab'}, 'inventories': []}

def test_space_plan_needs_no_workspace_or_inventory_choice():
    with patch.object(world, 'directory', return_value=KNOWN), patch.object(world, 'spaces', return_value={'spaces': []}):
        result = tasks.propose(ACTOR, ORG, {'spaces': [{'name': 'Shelf', 'items': [], 'moves': []}]})['world_action']
    assert result['plan'] == {'hierarchy': 'organization_spaces', 'inventories': [{'name': 'Shelf', 'spaces': ['Shelf'], 'items': [], 'moves': []}]}
    assert result['status'] == 'pending'

@pytest.mark.parametrize('existing', [
    [{'name': 'Shelf', 'can_edit': False}],
    [{'name': 'Shelf', 'can_edit': True}, {'name': 'Shelf', 'can_edit': True}],
])
def test_ambiguous_or_read_only_space_cannot_be_repurposed(existing):
    with patch.object(world, 'directory', return_value=KNOWN), patch.object(world, 'spaces', return_value={'spaces': existing}):
        with pytest.raises((ValueError, HTTPException)):
            world.propose_structure(ACTOR, ORG, {'spaces': ['Shelf']})

def test_org_member_view_does_not_enable_creation():
    with patch.object(world, 'directory', return_value={**KNOWN, 'can_create_space': False}):
        with pytest.raises(HTTPException) as error:
            world.propose_structure(ACTOR, ORG, {'spaces': ['Shelf']})
    assert error.value.status_code == 403

def test_source_pagination_crosses_internal_containers_without_duplicates():
    directory = {'inventories': [{'inventory_id': 'one'}, {'inventory_id': 'two'}]}
    def search(actor, key, inventory, kind, query, offset):
        rows = [{'name': f'{inventory}-{n}'} for n in range(35)]
        return {'sources': rows[offset:offset + 30], 'next_offset': offset + 30 if offset + 30 < len(rows) else None}
    with patch.object(world, 'directory', return_value=directory), patch.object(chat_sources, 'search', side_effect=search):
        pages = [chat_sources.search_organization(ACTOR, ORG, 'item', offset=n) for n in (0,30,60)]
    names = [row['name'] for page in pages for row in page['sources']]
    assert len(names) == len(set(names)) == 70
    assert pages[-1]['next_offset'] is None
