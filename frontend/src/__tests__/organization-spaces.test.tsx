/** @jest-environment jsdom */
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { WorldWorkspace } from '@/components/site/world-workspace';
import { accountRequest } from '@/lib/account-request';
jest.mock('@/lib/account-request', () => ({ accountRequest: jest.fn() }));
jest.mock('@/lib/use-api-session', () => ({ useApiSession: () => ({ accountId: 'actor' }) }));
jest.mock('@/lib/use-permission-refresh', () => ({ usePermissionRefresh() {} }));
jest.mock('@/components/site/app-shell', () => ({ AppShell: ({ children }: { children: React.ReactNode }) => <main>{children}</main> }));
jest.mock('@/components/site/app-theme-ui', () => ({ ResourceArt: ({ children }: { children: React.ReactNode }) => <div>{children}</div>, PageHeader: ({ children }: { children: React.ReactNode }) => <header>{children}</header> }));
jest.mock('@/components/site/assist-client', () => ({ AssistClient: () => null }));
jest.mock('@/components/site/world-tools', () => ({ WorldTools: () => null }));
jest.mock('@/components/site/page-transition', () => ({ PageTransition: () => null }));
const request = jest.mocked(accountRequest);
let editable = true;
beforeEach(() => {
  editable = true; request.mockReset();
  request.mockImplementation(async (_account, path, options) => {
    const group = { inventory_id: 'internal-store', name: 'Hidden inventory', workspace_id: 'legacy', workspace_name: 'Hidden workspace', can_edit: editable, spaces: [{ id: 'shelf', name: 'Shelf', item_count: 2 }] };
    if (options?.method === 'POST') return { space: { id: 'new-space', name: 'Workshop' } } as never;
    if (path.endsWith('/directory')) return { world: 'org', can_create_space: editable, inventories: [group] } as never;
    if (path.endsWith('/spaces')) return { inventories: [group] } as never;
    return { organizations: [{ organization_id: 'org', name: 'Lab' }] } as never;
  });
});
test('Spaces are flat and creation never asks for a storage container', async () => {
  render(<WorldWorkspace worldId="org" view="spaces" initialQuery="" />);
  expect(await screen.findByRole('link', { name: /Shelf/ })).toBeTruthy();
  expect(screen.queryByText('Hidden inventory')).toBeNull();
  expect(screen.queryByText('Hidden workspace')).toBeNull();
  expect(screen.queryByText('Browse inventories')).toBeNull();
  fireEvent.click(screen.getByRole('button', { name: 'New Space' }));
  expect(screen.queryByRole('combobox')).toBeNull();
  fireEvent.change(screen.getByLabelText('Name'), { target: { value: 'Workshop' } });
  fireEvent.click(screen.getByRole('button', { name: 'Create Space' }));
  await waitFor(() => expect(request).toHaveBeenCalledWith('actor', '/worlds/org/spaces', expect.objectContaining({ method: 'POST', body: JSON.stringify({ name: 'Workshop' }) })));
});
test('view-only organisation members see Spaces without creation controls', async () => {
  editable = false;
  render(<WorldWorkspace worldId="org" view="spaces" initialQuery="" />);
  expect(await screen.findByRole('link', { name: /Shelf/ })).toBeTruthy();
  expect(screen.getByText('View only')).toBeTruthy();
  expect(screen.queryByRole('button', { name: 'New Space' })).toBeNull();
  expect(request.mock.calls.every(call => !call[2]?.method)).toBe(true);
});
