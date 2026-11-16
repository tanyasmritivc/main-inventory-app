/** @jest-environment jsdom */
import { act, render, screen, waitFor } from '@testing-library/react';
import { WorldGate } from '@/components/world/world-gate';
const replace = jest.fn(), setSession = jest.fn();
let embedded = true;
let session: { user: { id: string } } | null = { user: { id: 'previous-webview-account' } };
const client = { auth: { getSession: jest.fn(async () => ({ data: { session }, error: null })), setSession,
  onAuthStateChange: jest.fn(() => ({ data: { subscription: { unsubscribe: jest.fn() } } })) } };
jest.mock('next/navigation', () => ({ useRouter: () => ({ replace }), useSearchParams: () => new URLSearchParams(embedded ? 'embed=1' : '') }));
jest.mock('@/lib/supabase/browser', () => ({ createSupabaseBrowserClient: () => client }));
jest.mock('@/components/world/world-client', () => ({ WorldClient: ({ accountId }: { accountId: string }) => <div>World for {accountId}</div> }));
beforeEach(() => { jest.clearAllMocks(); embedded = true; session = { user: { id: 'previous-webview-account' } }; window.FindEZApp = { postMessage: jest.fn() }; });
afterEach(() => { delete window.FindEZApp; });
test('embedded World waits for the native account and rejects foreign message sources', async () => {
  render(<WorldGate />);
  await waitFor(() => expect(window.FindEZApp?.postMessage).toHaveBeenCalledWith('ready'));
  expect(screen.queryByText('World for previous-webview-account')).toBeNull();
  const data = { type: 'fz-session', access_token: 'test-access', refresh_token: 'test-refresh' };
  await act(async () => { window.dispatchEvent(new MessageEvent('message', { data, origin: 'https://foreign.invalid', source: window })); window.dispatchEvent(new MessageEvent('message', { data, origin: location.origin, source: null })); });
  expect(setSession).not.toHaveBeenCalled();
  setSession.mockImplementation(async () => { session = { user: { id: 'native-account' } }; return { error: null }; });
  await act(async () => { window.dispatchEvent(new MessageEvent('message', { data, origin: location.origin, source: window })); });
  expect(await screen.findByText('World for native-account')).toBeTruthy();
  expect(replace).not.toHaveBeenCalled();
});
test('normal web sign-in cannot receive a native session injection', async () => {
  embedded = false; session = null; render(<WorldGate />);
  await waitFor(() => expect(replace).toHaveBeenCalledWith('/signin?redirect=%2Fworld'));
  await act(async () => { window.dispatchEvent(new MessageEvent('message', { data: { type: 'fz-session', access_token: 'test', refresh_token: 'test' }, origin: location.origin, source: window })); });
  expect(setSession).not.toHaveBeenCalled();
});
