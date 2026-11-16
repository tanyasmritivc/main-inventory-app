/** @jest-environment jsdom */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { ItemForm } from '@/components/world/item-form';
import { accountRequest } from '@/lib/account-request';
import type { Room } from '@/components/world/types';
jest.mock('@/lib/account-request', () => ({ accountRequest: jest.fn() }));
const request = jest.mocked(accountRequest);
const room: Room = { id: 'space', name: 'Workshop', inventory_id: 'inventory', items: [{ id: 'existing', name: 'Bolts' }], bins: [{ id: 'bin', name: 'Bin 4' }], storage_areas: [], can_edit: true, revision: 0, layout: null, item_count: 1, capped: false };
beforeEach(() => jest.clearAllMocks());
function fill() { fireEvent.change(screen.getByLabelText('Name'), { target: { value: 'Bolts' } }); fireEvent.change(screen.getByLabelText('Where in this Space?'), { target: { value: 'bin:bin' } }); fireEvent.click(screen.getByRole('button', { name: 'Add item' })); }
test('an existing merged record keeps its storage and uses the canonical Space location', async () => {
  request.mockResolvedValueOnce({ spaces: [room] }).mockResolvedValueOnce({ item: { item_id: 'existing', bin_id: 'old-bin' } });
  const saved = jest.fn().mockResolvedValue(undefined); render(<ItemForm accountId="actor" room={room} saved={saved} onBusy={jest.fn()} />); fill();
  await waitFor(() => expect(saved).toHaveBeenCalledWith('existing', false));
  const create = request.mock.calls.find(([, path]) => path.endsWith('/add_item'))!;
  expect(create[1]).toBe('/inventories/inventory/add_item');
  expect(create[2]!.body).toMatchObject({ location: 'Workshop', quantity: 1, category: 'Other' });
  expect(request.mock.calls.some(([, path]) => path.startsWith('/world/placements'))).toBe(false);
});
test('a lost create response cannot be blindly retried and increment stock twice', async () => {
  request.mockResolvedValueOnce({ spaces: [room] }).mockRejectedValueOnce(new Error('Connection interrupted'));
  render(<ItemForm accountId="actor" room={room} saved={jest.fn()} onBusy={jest.fn()} />); fill();
  expect(await screen.findByText(/Check your inventory before adding again/)).toBeTruthy();
  expect(screen.queryByRole('button', { name: 'Add item' })).toBeNull();
  expect(request.mock.calls.filter(([, path]) => path.endsWith('/add_item'))).toHaveLength(1);
});
