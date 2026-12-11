/** @jest-environment jsdom */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { AssistClient } from '@/components/site/assist-client';
import { accountRequest } from '@/lib/account-request';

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

test("an invited viewer can ask about a visible Space and start a clean second chat", async () => {
  jest.mocked(accountRequest).mockResolvedValue([] as never);
  const welcome = {goal: "counts" as const, source: "", kit: "", name: "Workshop", space: "Shelf 4",
    count: 10, canAdd: false, groups: [{inventory_id: "fixture", spaces: [{id: "s4", name: "Shelf 4"}]}]};
  render(<AssistClient worldId="club" welcome={welcome} />);
  expect(await screen.findByText("Workshop has 10 items. You can explore Shelf 4.")).toBeTruthy();
  expect(screen.getByRole("link", {name: "Browse Spaces"}).getAttribute("href")).toBe("/worlds/club?view=spaces");
  expect(screen.queryByRole("button", {name: "Import a sheet"})).toBeNull();
  fireEvent.click(screen.getByRole("button", {name:"Ask FindEZ"}));
  expect((screen.getByRole("textbox", {name: "Your question"}) as HTMLTextAreaElement).value).toBe("How many units are in Shelf 4?");
  fireEvent.click(screen.getByRole("button", {name:"New conversation"}));
  expect(screen.queryByText("Hi, I’m FindEZ.")).toBeNull();
});

test("an empty workspace uses the selected spreadsheet goal and ignores receipts for inaccessible Spaces", async () => {
  jest.mocked(accountRequest).mockResolvedValue([] as never);
  localStorage.setItem("findez-import-space:fixture-account:world:personal", JSON.stringify({inventoryId:"removed",spaceId:"old-space", name:"Former Space"}));
  render(<AssistClient worldId="personal" welcome={{goal:"counts", source:"spreadsheet", kit:"tools", name:"Personal", canAdd:true, count:0, groups:[]}} />);
  expect(await screen.findByText("Bring in your spreadsheet, then ask me how many you have.")).toBeTruthy();
  expect(screen.getByRole("button", {name:"Import a sheet"})).toBeTruthy();
  expect(screen.queryByText("Former Space")).toBeNull();
  expect(screen.queryByText("View imported items")).toBeNull();
});
