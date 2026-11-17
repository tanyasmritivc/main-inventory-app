/** @jest-environment jsdom */
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { WorldClient } from '@/components/world/world-client';
import { accountRequest } from '@/lib/account-request';
import type { SceneCallbacks } from '@/components/world/scene';
import type { Layout, Progress, Room } from '@/components/world/types';
let callbacks: SceneCallbacks;
const engine = { focusItems: jest.fn(), load: jest.fn(), setMode: jest.fn(), setPlacing: jest.fn(), rotate: jest.fn(), duplicate: jest.fn(), remove: jest.fn(), undo: jest.fn(), redo: jest.fn(), setFloor: jest.fn(), clearScan: jest.fn(), scan: jest.fn(), pop: jest.fn(), setMuted: jest.fn(), dispose: jest.fn() };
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
    fireEvent.click(screen.getByRole('button', { name: /^Spaces:/ }));
    fireEvent.click(screen.getByRole('button', { name: target.name }));
    await waitFor(() => expect(engine.load.mock.lastCall?.[0].id).toBe(target.id));
    expect(screen.getByRole('button', { name: `Spaces: ${target.name}` })).toBeTruthy();
  }
  expect(request.mock.calls.every(([, , options]) => !options?.method)).toBe(true);
});
test('sample and My spaces switches load a matching room and every sample is selectable', async () => {
  request.mockImplementation(async (_account, path) => path === '/world/me' ? progress : { spaces: [{ ...room, can_edit: false }], scopes: [] });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  fireEvent.click(screen.getByRole('button', { name: /^Spaces:/ }));
  fireEvent.click(screen.getByRole('button', { name: 'Sample spaces' }));
  await waitFor(() => expect(engine.load.mock.lastCall?.[0].sample).toBe('lab'));
  for (const name of ['garage', 'kitchen', 'desk', 'workshop', 'lab']) {
    fireEvent.click(screen.getByRole('button', { name: /^Spaces:/ }));
    fireEvent.click(screen.getByRole('button', { name }));
    await waitFor(() => expect(engine.load.mock.lastCall?.[0].sample).toBe(name));
    expect(screen.getByRole('button', { name: `Spaces: ${name}` })).toBeTruthy();
  }
  fireEvent.click(screen.getByRole('button', { name: /^Spaces:/ }));
  fireEvent.click(screen.getByRole('button', { name: 'My spaces' }));
  await waitFor(() => expect(engine.load.mock.lastCall?.[0].id).toBe(room.id));
  expect(screen.getByRole('button', { name: `Spaces: ${room.name}` })).toBeTruthy();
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
  fireEvent.click(screen.getByRole('button', { name: /^Spaces:/ }));
  fireEvent.click(screen.getByRole('button', { name: 'Sample spaces' }));
  expect(await screen.findByRole('alert')).toBeTruthy();
  expect(engine.load.mock.lastCall?.[0].id).toBe(room.id);
  expect(screen.getByRole('button', { name: `Spaces: ${room.name}` })).toBeTruthy();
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
    await waitFor(() => expect(transport.mock.calls.some(([, options]) => options.method === 'PUT')).toBe(true));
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

test('Find it targets and leaderboard use the selected Space and lock switching during a round', async () => {
  const items = Array.from({ length: 5 }, (_, n) => ({ id: `part-${n}`, name: `Part ${n}`, space_id: 'space-two', location: 'Second Space' }));
  const spaces = [{ ...room, can_edit: false }, { ...room, id: 'space-two', name: 'Second Space', can_edit: false, items }];
  const daily = { scope_id: 'space-two', day: '2026-11-16', available: true, targets: items, score: null };
  request.mockImplementation(async (_account, path) => {
    if (path === '/world/me') return progress;
    if (path === '/world/spaces') return { spaces, scopes: ['organization'] };
    if (path === '/world/daily?scope_id=space-two') return daily;
    if (path === '/world/daily/leaderboard?scope_id=space-two') return { scores: [] };
    throw new Error('Unexpected request: ' + path);
  });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  fireEvent.click(screen.getByRole('button', { name: /^Spaces:/ }));
  fireEvent.click(screen.getByRole('button', { name: 'Second Space' }));
  await waitFor(() => expect(engine.load.mock.lastCall?.[0].id).toBe('space-two'));
  fireEvent.click(screen.getByRole('button', { name: 'Find it' }));
  fireEvent.click(screen.getByRole('button', { name: /Find it Five things/ }));
  fireEvent.click(await screen.findByRole('button', { name: 'Let’s find them' }));
  expect(request).toHaveBeenCalledWith('actor', '/world/daily?scope_id=space-two', {});
  expect(request).toHaveBeenCalledWith('actor', '/world/daily/leaderboard?scope_id=space-two', {});
  expect((screen.getByRole('button', { name: 'Spaces: Second Space' }) as HTMLButtonElement).disabled).toBe(true);
  if (!screen.queryByRole('dialog', { name: 'Storage in this Space' })) fireEvent.click(screen.getByRole('button', { name: 'Storage' }));
  fireEvent.click(screen.getByRole('button', { name: /Unplaced items/ }));
  fireEvent.click(screen.getByRole('button', { name: /Part 0 Item/ }));
  expect(screen.getByText('2/5')).toBeTruthy();
  expect(request.mock.calls.every(([, , options]) => !options?.method)).toBe(true);
});

test('opening storage and returning to overview changes rendering without inventory writes', async () => {
  request.mockImplementation(async (_account, path) => path === '/world/me' ? progress : { spaces: [{ ...room, can_edit: false }], scopes: [] });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  act(() => callbacks.onStorage('bin:bin'));
  expect(screen.getByRole('complementary', { name: 'Bin 4 contents' })).toBeTruthy();
  if (!screen.queryByRole('dialog', { name: 'Storage in this Space' })) fireEvent.click(screen.getByRole('button', { name: 'Storage' }));
  fireEvent.click(screen.getByRole('button', { name: /Unplaced items/ }));
  expect(engine.focusItems).toHaveBeenCalledWith(['item'], 'unplaced');
  fireEvent.click(screen.getByRole('button', { name: 'Explore' }));
  expect(engine.focusItems).toHaveBeenLastCalledWith([], null);
  expect(screen.queryByRole('complementary', { name: 'Unplaced items contents' })).toBeNull();
  expect(request.mock.calls.every(([, , options]) => !options?.method)).toBe(true);
});

test('Find it refuses a round containing targets from another Space', async () => {
  request.mockImplementation(async (_account, path) => {
    if (path === '/world/me') return progress;
    if (path === '/world/spaces') return { spaces: [{ ...room, can_edit: false }], scopes: ['organization'] };
    if (path.includes('/leaderboard')) return { scores: [] };
    return { scope_id: room.id, available: true, score: null, targets: Array.from({ length: 5 }, () => ({ id: 'item', space_id: 'another-space' })) };
  });
  render(<WorldClient accountId="actor" embedded={false} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  fireEvent.click(screen.getByRole('button', { name: 'Find it' }));
  fireEvent.click(screen.getByRole('button', { name: /Find it Five things/ }));
  expect(await screen.findByText(/five visible items in this Space/)).toBeTruthy();
  expect(screen.queryByRole('button', { name: 'Let’s find them' })).toBeNull();
});

test.each([true, false])('World keeps features reachable through its compact dock, menu and Space picker (embedded=%s)', async embedded => {
  const mobileRoom = { ...room, layout: structuredClone(layout), item_count: 40, items: Array.from({ length: 40 }, (_, i) => ({ id: `mobile-item-${i}`, name: `Precision workshop component with a long descriptive name ${i + 1}`, category: i % 2 ? 'Tools' : 'Parts', quantity: 25, location: 'Workshop' })) };
  request.mockImplementation(async (_account, path) => path === '/world/me' ? progress : path === '/world/spaces' ? { spaces: [mobileRoom], scopes: [] } : path.includes('/leaderboard') ? { scores: [] } : path.startsWith('/world/daily?') ? { scope_id: mobileRoom.id, available: true, score: null, targets: mobileRoom.items.slice(0, 5).map(item => ({ ...item, space_id: mobileRoom.id })) } : { revision: 3 });
  render(<WorldClient accountId="actor" embedded={embedded} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  // Optional HTML fixtures use actual component markup/CSS for viewport inspection.
  const output = (globalThis as { WORLD_VISUAL_OUTPUT?: string }).WORLD_VISUAL_OUTPUT;
  const capture = (name: string) => {
    if (!output) return;
    const fs = jest.requireActual<typeof import('fs')>('fs');
    fs.mkdirSync(output, { recursive: true });
    const css = fs.readFileSync('src/components/world/world.css', 'utf8') + fs.readFileSync('src/components/world/world-mobile.css', 'utf8');
    fs.writeFileSync(`${output}/${embedded ? '' : 'web-'}${name}.html`, `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><style>html,body{margin:0;padding:0}:root{--font-world-inter:Arial;--font-world-mono:monospace;--font-world-serif:Georgia}${css}</style></head><body>${document.body.innerHTML}<script>const r=document.querySelector('.fz-world');const size=()=>{r.style.setProperty('--tb',r.querySelector('[data-world-top]').offsetHeight+'px');r.style.setProperty('--bb',r.querySelector('[data-world-bottom]').offsetHeight+'px');};size();new ResizeObserver(size).observe(r);</script></body></html>`);
  };
  act(() => callbacks.onReady({ categories: [['furniture', 'Furniture'], ['tools', 'Tools']], pieces: Array.from({ length: 24 }, (_, i) => ({ id: `piece-${i}`, name: `Workbench ${i + 1}`, category: 'furniture', image: '' })), themes: [], bolt: '', samples: [] }));
  capture('explore');
  expect(screen.getByRole('button', { name: 'Start Find it' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Start Find it' }));
  await screen.findByRole('button', { name: 'Let’s find them' });
  expect(request).toHaveBeenCalledWith('actor', '/world/daily?scope_id=space', {});
  capture('daily');
  fireEvent.click(screen.getByRole('button', { name: 'Close' }));
  fireEvent.click(screen.getByRole('button', { name: 'Hide mission' }));
  expect(screen.queryByRole('complementary', { name: 'Your Space mission' })).toBeNull();
  expect(screen.queryByRole('button', { name: /Level/ })).toBeNull();
  expect(screen.getByRole('navigation', { name: 'World tools' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Menu' }));
  capture('menu');
  expect(screen.getByRole('button', { name: /Level 1/ })).toBeTruthy();
  expect(screen.getByRole('button', { name: 'Quests' })).toBeTruthy();
  expect(screen.getByRole('button', { name: 'Help & tour' })).toBeTruthy();
  expect(screen.getByRole('button', { name: 'Share Space' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Space mission' }));
  expect(screen.getByRole('button', { name: 'Start Find it' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Spaces: Workshop' }));
  capture('spaces');
  fireEvent.click(screen.getByRole('button', { name: 'Workshop' }));
  await waitFor(() => expect(screen.queryByRole('dialog')).toBeNull());
  fireEvent.click(screen.getByRole('button', { name: 'Storage' }));
  capture('storage');
  if (!screen.queryByRole('dialog', { name: 'Storage in this Space' })) fireEvent.click(screen.getByRole('button', { name: 'Storage' }));
  fireEvent.click(screen.getByRole('button', { name: /Unplaced items/ }));
  capture('contents');
  expect(screen.getByRole('complementary', { name: 'Unplaced items contents' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Explore' }));
  expect(screen.queryByRole('complementary', { name: 'Unplaced items contents' })).toBeNull();
  expect(screen.getByRole('complementary', { name: 'Your Space mission' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Build' }));
  capture('build');
  act(() => callbacks.onStorage('unplaced'));
  expect(screen.getByRole('complementary', { name: 'Unplaced items contents' })).toBeTruthy();
  expect(screen.queryByRole('button', { name: 'Cursor' })).toBeNull();
  fireEvent.click(screen.getByRole('button', { name: 'Build' }));
  expect(screen.queryByRole('complementary', { name: 'Unplaced items contents' })).toBeNull();
  fireEvent.click(screen.getByText('Edit & room tools'));
  capture('build-tools');
  expect(screen.getByRole('button', { name: 'Storage area' })).toBeTruthy();
  expect(screen.getByRole('button', { name: 'Share' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: '+ Item' }));
  capture('add');
  expect(screen.getByRole('textbox', { name: 'Name' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Close' }));
  fireEvent.click(screen.getByRole('button', { name: 'Find it' }));
  capture('games');
  fireEvent.click(screen.getByRole('button', { name: /Find it Five things/ }));
  fireEvent.click(await screen.findByRole('button', { name: 'Let’s find them' }));
  fireEvent.click(screen.getByRole('button', { name: 'Storage' }));
  if (!screen.queryByRole('dialog', { name: 'Storage in this Space' })) fireEvent.click(screen.getByRole('button', { name: 'Storage' }));
  fireEvent.click(screen.getByRole('button', { name: /Unplaced items/ }));
  capture('race');
  expect(screen.getByRole('button', { name: 'End this round' })).toBeTruthy();
  expect(screen.getByRole('complementary', { name: 'Unplaced items contents' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'End this round' }));
});

test.each([true, false])('quizzes use the chosen Space and explain when a round cannot start (embedded=%s)', async embedded => {
  const own = { ...room, items: [{ id: 'own', name: 'Local screw', quantity: 3, location: 'Workshop' }] };
  const other = { ...room, id: 'other', name: 'Other Space', items: [{ id: 'outside', name: 'Outside part', quantity: 900, location: 'Other Space' }] };
  request.mockImplementation(async (_account, path) => path === '/world/me' ? progress : { spaces: [own, other], scopes: [] });
  render(<WorldClient accountId="actor" embedded={embedded} />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  if (embedded) expect((screen.getByRole('button', { name: 'Start Find it' }) as HTMLButtonElement).disabled).toBe(true);
  fireEvent.click(screen.getByRole('button', { name: 'Find it' }));
  fireEvent.click(screen.getByRole('button', { name: /Count it How many/ }));
  expect(screen.getByRole('heading', { name: 'How many Local screw do you have?' })).toBeTruthy();
  expect(screen.queryByText(/Outside part/)).toBeNull();
  fireEvent.click(screen.getByRole('button', { name: 'Close' }));
  fireEvent.click(screen.getByRole('button', { name: 'Find it' }));
  fireEvent.click(screen.getByRole('button', { name: /Where is it\? Pick/ }));
  expect(screen.getByRole('dialog', { name: 'Get this Space ready' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Close' }));
  fireEvent.click(screen.getByRole('button', { name: 'Spaces: Workshop' }));
  fireEvent.click(screen.getByRole('button', { name: 'Other Space' }));
  await waitFor(() => expect(engine.load.mock.lastCall?.[0].id).toBe('other'));
  fireEvent.click(screen.getByRole('button', { name: 'Find it' }));
  fireEvent.click(screen.getByRole('button', { name: /Count it How many/ }));
  expect(screen.getByRole('heading', { name: 'How many Outside part do you have?' })).toBeTruthy();
  expect(screen.queryByText(/Local screw/)).toBeNull();
  expect(screen.getByText('Other Space · 1/1')).toBeTruthy();
});

test('Find it rejects a response scoped to another room before loading its leaderboard', async () => {
  request.mockImplementation(async (_account, path) => path === '/world/me' ? progress : path === '/world/spaces' ? { spaces: [room], scopes: [] } : { scope_id: 'foreign', available: true, targets: [], score: null });
  render(<WorldClient accountId="actor" embedded />);
  await waitFor(() => expect(engine.load).toHaveBeenCalled());
  fireEvent.click(screen.getByRole('button', { name: 'Find it' }));
  fireEvent.click(screen.getByRole('button', { name: /Find it Five things/ }));
  expect(await screen.findByText('This round does not belong to the open Space. Please try again.')).toBeTruthy();
  expect(request.mock.calls.some(([, path]) => path.includes('/leaderboard'))).toBe(false);
  expect(screen.queryByRole('button', { name: 'Let’s find them' })).toBeNull();
});
