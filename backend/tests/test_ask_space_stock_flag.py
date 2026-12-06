from unittest.mock import patch

import pytest
from pydantic import ValidationError

from app.services import world_chat as world


def test_organization_space_plan_keeps_flag_on_only_the_requested_item():
    rows = [
        {'name': 'jumper wires', 'quantity': 10, 'location': 'Shelf 4'},
        {'name': 'servos', 'quantity': 4, 'low_stock_below': 2},
        {'name': 'Arduino', 'quantity': 1, 'location': 'Shelf 4'},
    ]
    args = {'spaces': [{'name': 'Shelf 4', 'items': rows}]}
    known = {'hierarchy': 'organization_spaces', 'can_create_space': True, 'organization': {'name': 'QA'}}
    with patch.object(world, 'authorize'), patch.object(world, 'directory', return_value=known), patch.object(world, 'spaces', return_value={'spaces': []}):
        result = world.execute('actor', 'org', 'world_create_task', args)
        with pytest.raises(ValidationError):
            world.execute('actor', 'org', 'world_create_task', {'spaces': [], 'inventories': []})
    target, = result['world_action']['plan']['inventories']
    assert not result['saved'] and target['spaces'] == ['Shelf 4']
    assert [(r['name'], r['quantity'], r.get('low_stock_below')) for r in target['items']] == [
        ('jumper wires', 10, None), ('servos', 4, 2), ('Arduino', 1, None)]
