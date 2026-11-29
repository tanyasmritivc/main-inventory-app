/** @jest-environment jsdom */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { AssistClient } from '@/components/site/assist-client';
import { accountRequest } from '@/lib/account-request';

jest.mock('next/navigation', () => ({ useRouter: () => ({ push: jest.fn(), refresh: jest.fn() }) }));
jest.mock('@/lib/use-api-session', () => ({ useApiSession: () => ({ accountId: 'fixture-account', error: null }) }));
jest.mock('@/lib/account-request', () => ({ accountRequest: jest.fn() }));
jest.mock('@/components/site/app-dialog-provider', () => ({ useAppDialog: () => ({ confirmAction: jest.fn() }) }));
jest.mock('@/lib/ask-stream', () => ({ askQuestion: jest.fn() }));

beforeEach(() => {
  localStorage.clear();
  jest.mocked(accountRequest).mockImplementation(async (_account, path) => {
    if (path === '/conversations') return [{ id: 'fixture-chat', title: 'Workshop tools' }] as never;
    if (path === '/conversations/fixture-chat') return { messages: [{ id: 'question', role: 'user', content: 'Where are my tools?', created_at: '2026-10-15T00:00:00Z' }, { id: 'answer', role: 'assistant', content: 'The recorded location is Workbench.', created_at: '2026-10-15T00:00:00Z' }] } as never;
    throw new Error(`Unexpected fixture request: ${path}`);
  });
});

test('history stays accessible without displacing the centered composer, and opening it retains the draft', async () => {
  render(<AssistClient />);
  await waitFor(() => expect(accountRequest).toHaveBeenCalledWith('fixture-account', '/conversations'));
  expect(screen.queryByRole('dialog')).toBeNull();
  fireEvent.change(screen.getByRole('textbox', { name: 'Your question' }), { target: { value: 'Where is my drill?' } });
  fireEvent.click(screen.getByRole('button', { name: 'History' }));
  expect(await screen.findByRole('dialog', { name: 'History' })).toBeTruthy();
  fireEvent.click(screen.getByRole('button', { name: 'Workshop tools' }));
  expect(await screen.findByText('The recorded location is Workbench.')).toBeTruthy();
  expect(screen.queryByRole('dialog')).toBeNull();
  expect((screen.getByRole('textbox', { name: 'Your question' }) as HTMLTextAreaElement).value).toBe('Where is my drill?');
  fireEvent.click(screen.getByRole('button', { name: 'New conversation' }));
  expect(screen.queryByText('The recorded location is Workbench.')).toBeNull();
  expect((screen.getByRole('textbox', { name: 'Your question' }) as HTMLTextAreaElement).value).toBe('');
});

test('entering New chat from another page starts blank and keeps the previous thread in History', async () => {
  const world = 'workshop';
  const url = '/worlds/' + world;
  const draftKey = 'findez-ask-draft:fixture-account:world:' + world;
  const resumeKey = 'findez-active-chat:fixture-account:world:' + world;
  localStorage.setItem(draftKey, 'Unsent question');
  localStorage.setItem(resumeKey, 'saved');
  window.history.replaceState(null, '', url + '?new=1');
  const openThread = url + '/conversations/saved';
  jest.mocked(accountRequest).mockImplementation(async (_account, path) => {
    if (path === url + '/conversations') return [{ id: 'saved', title: 'Fasteners' }] as never;
    if (path === openThread) return { messages: [{ id: 'old', role: 'user', content: 'Where are the screws?', created_at: '2026-10-15T00:00:00Z' }] } as never;
    return { ratings: [] } as never;
  });
  const view = render(<AssistClient worldId={world} freshChat />);
  fireEvent.click(screen.getByRole('button', { name: 'History' }));
  const previous = await screen.findByRole('button', { name: 'Fasteners' });
  expect(accountRequest).not.toHaveBeenCalledWith('fixture-account', openThread);
  expect(localStorage.getItem(draftKey)).toBeNull();
  expect(localStorage.getItem(resumeKey)).toBeNull();
  expect(window.location.search).toBe('');
  fireEvent.click(previous);
  expect(await screen.findByText('Where are the screws?')).toBeTruthy();
  expect(localStorage.getItem(resumeKey)).toBe('saved');
  view.unmount();
  render(<AssistClient worldId={world} />);
  expect(await screen.findByText('Where are the screws?')).toBeTruthy();
  window.history.replaceState(null, '', '/');
});
