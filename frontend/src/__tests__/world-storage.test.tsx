/** @jest-environment jsdom */
import { fireEvent, render, screen } from '@testing-library/react';
import { storageGroups } from '@/components/world/storage-groups';
import { StorageBrowser } from '@/components/world/storage-browser';
import type { Room } from '@/components/world/types';

const room: Room = { id: 'space', name: 'Lab', can_edit: false, layout: null, revision: 0, item_count: 40, capped: false,
  bins: [{ id: 'b', name: 'Small parts' }], storage_areas: [{ id: 'a', name: 'Drawer', kind: 'drawer' }],
  items: Array.from({ length: 40 }, (_, n) => ({ id: String(n), name: `Part ${n}`, category: n % 2 ? 'Tools' : 'Parts', location: 'Lab', quantity: n })) };

test('grouping uses existing bins/areas exactly once and never infers storage from location or category', () => {
  const source = { ...room, items: [
    { ...room.items[0], bin_id: 'b', area_id: 'a' },
    { ...room.items[1], area_id: 'a' },
    { ...room.items[2], bin_id: 'missing', location: 'Cabinet 9' },
  ] };
  const before = JSON.stringify(source);
  const groups = storageGroups(source);
  expect(groups.map(g => [g.key, g.items.map(i => i.id)])).toEqual([['area:a', ['1']], ['bin:b', ['0']], ['unplaced', ['2']]]);
  expect(JSON.stringify(source)).toBe(before);
  expect(storageGroups({ ...source, public: true })).toEqual([]);
  expect(storageGroups({ ...source, sample: 'lab' })).toEqual([]);
});

test('contents pages bound rendered items, search all records, filter categories and select the actual item', () => {
  const onPage = jest.fn(), onItem = jest.fn();
  render(<StorageBrowser group={storageGroups(room).at(-1)!} capped={false} playing={false} onPage={onPage} onItem={onItem} close={jest.fn()} />);
  expect(onPage.mock.lastCall?.[0]).toHaveLength(12);
  fireEvent.click(screen.getByRole('button', { name: 'Next' }));
  expect(onPage.mock.lastCall?.[0]).toEqual(room.items.slice(12, 24).map(i => i.id));
  fireEvent.change(screen.getByRole('textbox', { name: 'Search contents' }), { target: { value: 'Part 39' } });
  expect(onPage.mock.lastCall?.[0]).toEqual(['39']);
  fireEvent.click(screen.getByRole('button', { name: /Part 39/ }));
  expect(onItem).toHaveBeenCalledWith(room.items[39]);
  fireEvent.change(screen.getByRole('combobox', { name: 'Category' }), { target: { value: 'Parts' } });
  expect(screen.getByText('No matching items.')).toBeTruthy();
  expect(onPage.mock.lastCall?.[0]).toEqual([]);
});
