/** @jest-environment jsdom */
import { render, screen } from "@testing-library/react";
import type { ReactNode } from "react";
import { WorldWorkspace } from "@/components/site/world-workspace";
import { accountRequest } from "@/lib/account-request";
import { worldHref, worldNavigation } from "@/lib/world-navigation";

jest.mock("@/lib/account-request", () => ({ accountRequest: jest.fn() }));
jest.mock("@/lib/use-api-session", () => ({ useApiSession: () => ({ accountId: "account" }) }));
jest.mock("@/components/site/app-shell", () => ({ AppShell: ({ children }: { children: ReactNode }) => children }));

test.each([
  ["cad", "CAD Intelligence", "my team", "/docs/cad?world=my%20team"],
  ["cad", "CAD Intelligence", "personal", "/docs/cad?world=personal"],
  ["connections", "Connections", "my team", "/docs/connections?organization=my%20team"],
  ["connections", "Connections", "personal", "/docs/connections"],
])("%s overview opens the original page for %s in %s", async (view, name, world, href) => {
  jest.mocked(accountRequest).mockImplementation(async (_account, path) =>
    path === "/organizations" ? { organizations: [] } : { world, inventories: [], can_create_space: false });
  const nav = worldNavigation(world, "Test", view);
  expect(nav.items.find(item => item.label === name)?.route).toBe(worldHref(world, view));
  expect(nav.activeRoute).toBe(worldHref(world, view));
  const { container } = render(<WorldWorkspace worldId={world} view={view} initialQuery="" />);
  const link = await screen.findByRole("link", { name: "Open " + name });
  expect(link.getAttribute("href")).toBe(href);
  expect(container.textContent?.trim()).toBe(link.textContent?.trim());
});
