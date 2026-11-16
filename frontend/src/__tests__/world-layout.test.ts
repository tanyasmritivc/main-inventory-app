import { reconcileLayout } from '@/components/world/layout';
import { LayoutWriter } from '@/components/world/layout-writer';
import { quizQuestions } from '@/components/world/games';
import type { Layout, Room } from '@/components/world/types';

const room = (changes: Partial<Room> = {}): Room => ({ id: 'space', name: 'Workshop', items: [], bins: [], storage_areas: [], can_edit: true, revision: 0, item_count: 0, capped: false, layout: null, ...changes });
const empty = (): Layout => ({ v: 2, floor: 0, pieces: [], places: {} });
test('reconciliation retains saved canonical positions and removes only missing inventory IDs', () => {
  const saved = { x: 2, z: 3, y: 1, r: 45 };
  const value = room({ items: [{ id: 'kept', name: 'Bolts', location: 'Workshop' }, { id: 'new', name: 'Nut' }], layout: { ...empty(), floor: 3, places: { 'item:kept': saved, 'item:removed': saved } } });
  const result = reconcileLayout(value);
  expect(result.places['item:kept']).toEqual(saved);
  expect(result.places['item:new']).toBeDefined();
  expect(result.places['item:removed']).toBeUndefined();
  expect(result.floor).toBe(3);
  expect(value.items[0].location).toBe('Workshop');
});
test('a dense real Space stays within layout limits and has stable positions on reopening', () => {
  const value = room({ items: Array.from({ length: 400 }, (_, i) => ({ id: `item${i}`, name: 'Item' })), storage_areas: Array.from({ length: 100 }, (_, i) => ({ id: `area${i}`, name: 'Area', kind: 'shelf' })) });
  const result = reconcileLayout(value, () => '00000000-0000-4000-8000-000000000001');
  for (const position of Object.values(result.places)) { expect(Math.abs(position.x)).toBeLessThanOrEqual(5); expect(Math.abs(position.z)).toBeLessThanOrEqual(5); expect(position.y).toBeLessThanOrEqual(5); }
  expect(Object.keys(result.places)).toHaveLength(500);
  expect(reconcileLayout({ ...value, layout: result })).toEqual(result);
});
test('quiz does not invent unknown quantities or expose a place with no alternative', () => {
  const value = room({ items: [{ id: 'one', name: 'Screws', quantity: null, location: 'Workshop' }, { id: 'two', name: 'Bolts', quantity: 0, location: 'Workshop' }] });
  expect(quizQuestions(value, 'count').map(q => q.answer)).toEqual(['0']);
  expect(quizQuestions(value, 'where')).toEqual([]);
  expect(quizQuestions({ ...value, sample: 'lab' }, 'count')).toEqual([]);
});
test('layout saves serialize revisions and coalesce unsent positions', async () => {
  let finish!: (value: { revision: number }) => void;
  const first = new Promise<{ revision: number }>(resolve => { finish = resolve; });
  const send = jest.fn().mockReturnValueOnce(first).mockResolvedValue({ revision: 9 });
  const state = jest.fn(), writer = new LayoutWriter(7, send, state);
  writer.queue(empty()); const pending = writer.flush();
  writer.queue({ ...empty(), floor: 1 }); writer.queue({ ...empty(), floor: 2 });
  expect(send).toHaveBeenCalledTimes(1);
  finish({ revision: 8 }); await pending;
  expect(send).toHaveBeenNthCalledWith(2, { ...empty(), floor: 2 }, 8);
  expect(state).toHaveBeenLastCalledWith('saved'); writer.dispose();
});
test('conflicting saves stop further writes until the Space is reloaded', async () => {
  const failure = new Error('Conflict'); const send = jest.fn().mockRejectedValue(failure), state = jest.fn();
  const writer = new LayoutWriter(2, send, state); writer.queue(empty());
  await expect(writer.flush()).rejects.toThrow('Conflict'); writer.queue({ ...empty(), floor: 1 });
  await expect(writer.flush()).rejects.toThrow('Conflict');
  expect(send).toHaveBeenCalledTimes(1); expect(state).toHaveBeenLastCalledWith('error', failure); writer.dispose();
});

test('quiz questions and place choices reject items belonging to another Space', () => {
  const value = room({ items: [
    { id: 'local-a', name: 'Screw', quantity: 2, space_id: 'space', location: 'Workshop', bin: 'Drawer' },
    { id: 'local-b', name: 'Bolt', quantity: 4, space_id: 'space', location: 'Workshop', bin: 'Shelf' },
    { id: 'foreign', name: 'Other item', quantity: 99, space_id: 'other', location: 'Other room', bin: 'Cabinet' },
  ] });
  for (const game of ['count', 'where'] as const) {
    const questions = quizQuestions(value, game);
    expect(questions).toHaveLength(2);
    expect(questions.every(q => q.item.space_id === 'space')).toBe(true);
    expect(questions.flatMap(q => q.options).some(option => option.includes('Other room') || option.includes('Cabinet') || option === '99')).toBe(false);
  }
});
