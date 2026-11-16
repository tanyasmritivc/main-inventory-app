/** @jest-environment jsdom */
import React from 'react';
import { render, screen, fireEvent } from '@testing-library/react';
import { HomeInventoryClient } from '@/components/site/home-inventory-client';
import { searchItems } from '@/lib/api';
const mockAdopt = jest.fn();
jest.mock('@/lib/use-api-session', () => ({ useApiSession: () => ({ accountId: 'account', loading: false }) }));
jest.mock('@/lib/use-restock', () => ({ useRestock: () => ({ adopt: mockAdopt, plan: {}, error: '', ready: true }) }));
jest.mock('@/lib/session', () => ({ getAccessToken: async () => 'test-token' }));
jest.mock('@/components/site/app-dialog-provider', () => ({ useAppDialog: () => ({ confirmAction: jest.fn(), promptValue: jest.fn() }) }));
jest.mock('@/components/site/inventory-link', () => ({ __esModule: true, default: (props: React.AnchorHTMLAttributes<HTMLAnchorElement>) => <a {...props} />, useInventoryRouter: () => ({ push: jest.fn() }) }));
jest.mock('@/lib/api', () => ({
 ...jest.requireActual('@/lib/api'), searchItems: jest.fn(),
 getSpaces: async () => [{ id: 'home', name: 'Home' }],
 getActiveCheckouts: async () => ({ checkouts: [] }), getReviewItems: async () => ({ pending_count: 0 }),
 getMyShares: async () => ({ shares: [] }), getJoinedShares: async () => ({ shares: [] }),
}));
test('failed Space read hides zero counts and empty inventory until Retry succeeds', async () => {
 const log = jest.spyOn(console, 'error').mockImplementation(() => {});
 jest.mocked(searchItems).mockRejectedValueOnce(new Error('Offline')).mockResolvedValueOnce({ items: [], parsed: {} });
 try {
  render(<HomeInventoryClient mode="inventory" locationFilter="Home" />);
  await screen.findByText('Inventory couldn’t be loaded');
  expect(screen.queryByText('No items in this space yet')).toBeNull();
  expect(screen.queryByText('0 items')).toBeNull();
  fireEvent.click(screen.getByRole('button', { name: 'Retry' }));
  await screen.findByText('No items in this space yet');
  expect(screen.queryByText('Inventory couldn’t be loaded')).toBeNull();
  expect(searchItems).toHaveBeenCalledTimes(2);
 } finally { log.mockRestore(); }
});
