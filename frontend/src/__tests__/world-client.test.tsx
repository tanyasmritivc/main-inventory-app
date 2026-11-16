/** @jest-environment jsdom */
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { WorldClient } from '@/components/world/world-client';
import { accountRequest } from '@/lib/account-request';
import type { SceneCallbacks } from '@/components/world/scene';
import type { Layout, Progress, Room } from '@/components/world/types';
let callbacks: SceneCallbacks;
const engine = { load: jest.fn(), setMode: jest.fn(), setPlacing: jest.fn(), rotate: jest.fn(), duplicate: jest.fn(), remove: jest.fn(), undo: jest.fn(), redo: jest.fn(), setFloor: jest.fn(), clearScan: jest.fn(), scan: jest.fn(), pop: jest.fn(), setMuted: jest.fn(), dispose: jest.fn() };
jest.mock('@/components/world/scene', () => ({ createWorldScene: (_root: unknown, value: SceneCallbacks) => { callbacks = value; value.onReady({ categories: [], pieces: [], themes: [], bolt: '', samples: ['lab', 'garage', 'kitchen', 'desk', 'workshop'].map(id => ({ id, name: id })) }); return engine; } }));
jest.mock('@/lib/account-request', () => ({ accountRequest: jest.fn() }));
jest.mock('@/lib/supabase/browser', () => ({ createSupabaseBrowserClient: () => ({ auth: { getSession: async () => ({ data: { session: { user: { id: 'actor' }, access_token: 'test-only-token' } }, error: null }) } }) }));
jest.mock('next/navigation', () => ({ useRouter: () => ({ push: jest.fn() }) }));
const request = jest.mocked(accountRequest);
const layout: Layout = { v: 2, floor: 0, pieces: [], places: { 'item:item': { x: 1, z: 1, r: 0, y: 0 }, 'bin:bin': { x: 2, z: 2, y: 0, r: 0 } } };
const room: Room = { id: 'space', name: 'Workshop', inventory_id: 'inventory', items: [{ id: 'item', name: 'Screws', quantity: 3, location: 'Workshop' }], bins: [{ id: 'bin', name: 'Bin 4' }], storage_areas: [], can_edit: true, revision: 2, layout, item_count: 1, capped: false };
const progress: Progress = { xp: 0, level: 1, xp_to_next_level: 100, lifetime_xp: 0, lifetime_rank: 1, best_level: 1, streak: 0, tour_done: true, season: { id: 'season', name: 'Season' }, quests: [], unlocks: { pieces: [], styles: [] }, rules: { levels: [0,100], locks: {}, styles: [], xp: {}, caps: {} } };
beforeEach(() => { jest.clearAllMocks(); Object.defineProperty(globalThis, 'structuredClone', { configurable: true, value: <T,>(v: T): T => JSON.parse(JSON.stringify(v)) }); });
test('Space buttons load each selected real room', async () => {
  const spaces = ['Test Party', 'Web Auto Extract QA', 'Fastener DB'].map((name, i) => ({ ...room, id: `space-${i}`, name, can_edit: false }));
  request.mockImplementation(async (_account, path) => path === '/world/me' ? progress : { spaces, scopes: [] });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  for (const target of [spaces[1], spaces[2], spaces[0]]) {
    fireEvent.click(screen.getByRole('button', { name: target.name }));
    await waitFor(() => expect(engine.load.mock.lastCall?.[0].id).toBe(target.id));
    expect(screen.getByRole('button', { name: target.name }).getAttribute('aria-pressed')).toBe('true');
  }
  expect(request.mock.calls.every(([, , options]) => !options?.method)).toBe(true);
});
test('sample and My spaces switches load a matching room and every sample is selectable', async () => {
  request.mockImplementation(async (_account, path) => path === '/world/me' ? progress : { spaces: [{ ...room, can_edit: false }], scopes: [] });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  fireEvent.click(screen.getByRole('button', { name: 'Sample spaces' }));
  await waitFor(() => expect(engine.load.mock.lastCall?.[0].sample).toBe('lab'));
  for (const name of ['garage', 'kitchen', 'desk', 'workshop', 'lab']) {
    fireEvent.click(screen.getByRole('button', { name }));
    await waitFor(() => expect(engine.load.mock.lastCall?.[0].sample).toBe(name));
    expect(screen.getByRole('button', { name }).getAttribute('aria-pressed')).toBe('true');
  }
  fireEvent.click(screen.getByRole('button', { name: 'My spaces' }));
  await waitFor(() => expect(engine.load.mock.lastCall?.[0].id).toBe(room.id));
  expect(screen.getByRole('button', { name: room.name }).getAttribute('aria-pressed')).toBe('true');
  expect(request.mock.calls.every(([, , options]) => !options?.method)).toBe(true);
});
test('a failed layout flush keeps the real room and buttons together when switching to samples', async () => {
  request.mockImplementation(async (_account, path) => {
    if (path === '/world/me') return progress;
    if (path === '/world/spaces') return { spaces: [{ ...room, layout: null, revision: 0 }], scopes: [] };
    throw new Error('Layout save failed');
  });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  fireEvent.click(screen.getByRole('button', { name: 'Sample spaces' }));
  expect(await screen.findByRole('alert')).toBeTruthy();
  expect(engine.load.mock.lastCall?.[0].id).toBe(room.id);
  expect(screen.getByRole('button', { name: room.name }).getAttribute('aria-pressed')).toBe('true');
  expect(screen.queryByRole('button', { name: 'My spaces' })).toBeNull();
});
test('initial World layout reaches the real transport as JSON with its content type', async () => {
  const originalFetch = global.fetch;
  const transport = jest.fn(async (url: string, options: RequestInit) => {
    const body = url.endsWith('/world/me') ? progress : url.endsWith('/world/spaces') ? { spaces: [{ ...room, layout: null, revision: 0 }], scopes: [] } : { revision: 1 };
    if (options.method === 'PUT') expect(new Headers(options.headers).get('Content-Type')).toBe('application/json');
    return { ok: true, status: 200, text: async () => JSON.stringify(body) } as Response;
  });
  global.fetch = transport as unknown as typeof fetch;
  request.mockImplementation(jest.requireActual('@/lib/account-request').accountRequest);
  try {
    render(<WorldClient accountId="actor" embedded={false} />);
    await screen.findByText('Saved');
    const write = transport.mock.calls.find(([, options]) => options.method === 'PUT');
    expect(write?.[0]).toContain('/world/layouts/space');
    expect(JSON.parse(write![1].body as string)).toMatchObject({ revision: 0, layout: { v: 2 } });
  } finally { global.fetch = originalFetch; }
});
test('viewers get Explore without automatic layout or inventory writes', async () => {
  request.mockImplementation(async (_account, path) => path === '/world/me' ? progress : { spaces: [{ ...room, can_edit: false }], scopes: [] });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  expect(screen.queryByRole('button', { name: 'Build' })).toBeNull();
  expect(screen.queryByRole('button', { name: '+ Add item' })).toBeNull();
  expect(request.mock.calls.every(([, , options]) => !options?.method)).toBe(true);
});
test('public scan renders only projected fields and performs no authenticated requests', async () => {
  render(<WorldClient embedded={false} publicData={{ name: 'Shared space', items: [{ id: 'opaque', name: 'Screws' }], layout: { ...layout, places: { opaque: layout.places['item:item'] } }, capped: false }} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  act(() => callbacks.onScan({ id: 'opaque', name: 'Screws' }));
  expect(screen.getByRole('heading', { name: 'Screws' })).toBeTruthy();
  expect(screen.queryByText('Quantity')).toBeNull(); expect(screen.queryByText('Place')).toBeNull();
  expect(request).not.toHaveBeenCalled();
});
test('a committed storage move remains undoable when its visual layout save fails', async () => {
  request.mockImplementation(async (_account, path, options) => {
    if (path === '/world/me') return progress;
    if (path === '/world/spaces') return { spaces: [structuredClone(room)], scopes: [] };
    if (path.startsWith('/world/layouts')) throw new Error('Conflict');
    if (path.startsWith('/world/placements') && options?.method === 'PUT') return { ok: true };
    throw new Error('Unexpected request: ' + path);
  });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  const next = { ...layout, places: { ...layout.places, 'item:item': { x: 2, z: 2, y: .5, r: 0 } } };
  act(() => callbacks.onMove(room.items[0], { id: 'bin', name: 'Bin 4', kind: 'bin' }, next, layout));
  expect(request.mock.calls.some(([, path]) => path.startsWith('/world/placements'))).toBe(false);
  fireEvent.click(screen.getByRole('button', { name: 'Move' }));
  expect(await screen.findByText(/storage assignment was moved, but the visual layout/)).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Undo' }));
  await waitFor(() => expect(request.mock.calls.filter(([, path]) => path.startsWith('/world/placements'))).toHaveLength(2));
  const writes = request.mock.calls.filter(([, path]) => path.startsWith('/world/placements'));
  expect(writes[1][2]!.body).toEqual({ area_id: null, bin_id: null, expected_area_id: null, expected_bin_id: 'bin' });
  expect(await screen.findByText(/storage assignment was restored/)).toBeTruthy();
});
