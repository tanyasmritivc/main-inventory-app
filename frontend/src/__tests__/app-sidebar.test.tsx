/** @jest-environment jsdom */
import { fireEvent, render, screen } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { usePathname } from "next/navigation";
import { APP_NAV_ITEMS, AppSidebar } from "@/components/site/app-sidebar";
jest.mock("next/navigation", () => ({
  usePathname: jest.fn(),
  useRouter: () => ({ replace: jest.fn(), refresh: jest.fn() }),
}));
jest.mock("@/lib/supabase/browser", () => ({
  createSupabaseBrowserClient: jest.fn(),
}));
beforeEach(() => {
  jest.mocked(usePathname).mockReturnValue("/inventory");
  window.innerWidth = 1024;
  window.matchMedia = jest.fn(() => ({ matches: true } as MediaQueryList));
});
test("keeps the focused inventory and account navigation reachable", () => {
  render(<AppSidebar onToggle={jest.fn()} sidebarOpen={false} />);
  for (const { label, route } of APP_NAV_ITEMS)
    expect(screen.getByRole("link", { name: label }).getAttribute("href")).toBe(
      route,
    );
  for (const route of [
    "/scan",
    "/inventory",
    "/assist",
    "/spaces",
    "/workspaces",
    "/documents",
    "/review",
    "/activity",
    "/notifications",
    "/settings/api-keys",
    "/docs/api",
  ])
    expect(APP_NAV_ITEMS.some((item) => item.route === route)).toBe(true);
  expect(screen.getByRole("link", { name: "Review" }).closest(".app-nav-section")?.querySelector("p")?.textContent).toBe("Your world");
  expect(screen.queryByText("Organize")).toBeNull();
  for (const name of ["Restock", "Lent items", "Project kits", "Smart collections", "Labels"])
    expect(screen.queryByRole("link", { name })).toBeNull();
  expect(
    screen.getByRole("complementary").classList.contains("is-hover-expandable"),
  ).toBe(false);
});
test("uses the supplied Petals wordmark without duplicate name text", () => {
  const { container } = render(<AppSidebar onToggle={jest.fn()} sidebarOpen />);
  expect(
    container.querySelector(".app-sidebar-brand image")?.getAttribute("href"),
  ).toBe("/brand/findez-mark-small.svg");
});
test.each(APP_NAV_ITEMS.filter((i) => i.route !== "/docs/api"))(
  "selects only $label on its route",
  ({ label, route }) => {
    jest.mocked(usePathname).mockReturnValue(route);
    const { container } = render(
      <AppSidebar onToggle={jest.fn()} sidebarOpen />,
    );
    expect([...container.querySelectorAll('a[aria-current="page"]')]).toEqual([
      screen.getByRole("link", { name: label }),
    ]);
  },
);
test("API key child route selects API keys and leaves Settings inactive", () => {
  jest.mocked(usePathname).mockReturnValue("/settings/api-keys/new");
  render(<AppSidebar onToggle={jest.fn()} sidebarOpen />);
  expect(
    screen.getByRole("link", { name: "API keys" }).getAttribute("aria-current"),
  ).toBe("page");
  expect(
    screen.getByRole("link", { name: "Settings" }).getAttribute("aria-current"),
  ).toBeNull();
});
test.each([390, 1024])(
  "navigation closes the drawer only on a narrow viewport (%i)",
  async (width) => {
    window.innerWidth = width;
    const onToggle = jest.fn();
    render(<AppSidebar onToggle={onToggle} sidebarOpen />);
    const link = screen.getByRole("link", { name: "Spaces" });
    link.addEventListener("click", (e) => e.preventDefault());
    await userEvent.click(link);
    expect(onToggle).toHaveBeenCalledTimes(width < 860 ? 1 : 0);
  },
);

test("the narrow drawer isolates background controls and restores focus on close", async () => {
  window.innerWidth = 390;
  const outside = document.createElement("button");
  outside.className = "app-main";
  outside.inert = false;
  document.body.append(outside);
  outside.focus();
  const initialOverflow = document.body.style.overflow;
  const rects = jest
    .spyOn(HTMLElement.prototype, "getClientRects")
    .mockReturnValue([new DOMRect()] as unknown as DOMRectList);
  const onToggle = jest.fn();
  const view = render(<AppSidebar onToggle={onToggle} sidebarOpen />);
  try {
    expect(outside.inert).toBe(true);
    expect(document.body.style.overflow).toBe("hidden");
    expect(document.activeElement).toBe(
      screen.getByRole("link", { name: "FindEZ home" }),
    );
    await userEvent.tab({ shift: true });
    expect(document.activeElement).toBe(
      screen.getByRole("button", { name: "Sign out" }),
    );
    await userEvent.keyboard("{Escape}");
    expect(onToggle).toHaveBeenCalledTimes(1);
    view.rerender(<AppSidebar onToggle={onToggle} sidebarOpen={false} />);
    expect(outside.inert).toBe(false);
    expect(document.body.style.overflow).toBe(initialOverflow);
    expect(document.activeElement).toBe(outside);
  } finally {
    view.unmount();
    rects.mockRestore();
    outside.remove();
  }
});

test("crossing the desktop breakpoint closes an open drawer once", () => {
  window.innerWidth = 390;
  const onToggle = jest.fn();
  render(<AppSidebar onToggle={onToggle} sidebarOpen />);
  window.innerWidth = 1024;
  fireEvent(window, new Event("resize"));
  fireEvent(window, new Event("resize"));
  expect(onToggle).toHaveBeenCalledTimes(1);
});


test.each(["FindEZ home", "Your account Profile and settings"])(
  "the narrow drawer closes when following %s",
  async (name) => {
    window.innerWidth = 390;
    const onToggle = jest.fn();
    render(<AppSidebar onToggle={onToggle} sidebarOpen />);
    const link = screen.getByRole("link", { name });
    link.addEventListener("click", (event) => event.preventDefault());
    await userEvent.click(link);
    expect(onToggle).toHaveBeenCalledTimes(1);
  },
);


test("a mouse reveals labels on entry and collapses them on exit", () => {
  const original = window.matchMedia;
  window.matchMedia = jest.fn(() => ({ matches: true } as MediaQueryList));
  try {
    render(<AppSidebar onToggle={jest.fn()} sidebarOpen={false} />);
    const sidebar = screen.getByRole("complementary");
    fireEvent.mouseEnter(sidebar);
    expect(sidebar.classList.contains("is-hovered")).toBe(true);
    fireEvent.mouseLeave(sidebar);
    expect(sidebar.classList.contains("is-hovered")).toBe(false);
  } finally {
    window.matchMedia = original;
  }
});

test("pinning is keyboard accessible and a double click on blank desktop space toggles it", async () => {
  const onPin = jest.fn();
  const view = render(<AppSidebar onToggle={jest.fn()} sidebarOpen={false} onPin={onPin} />);
  await userEvent.click(screen.getByRole("button", { name: "Pin navigation" }));
  expect(onPin).toHaveBeenCalledTimes(1);
  view.rerender(<AppSidebar onToggle={jest.fn()} sidebarOpen={false} pinned onPin={onPin} />);
  const sidebar = screen.getByRole("complementary");
  fireEvent.mouseLeave(sidebar);
  expect(sidebar.classList.contains("is-pinned")).toBe(true);
  expect(screen.getByRole("button", { name: "Unpin navigation" }).getAttribute("aria-pressed")).toBe("true");
  fireEvent.doubleClick(sidebar);
  expect(onPin).toHaveBeenCalledTimes(2);
});

test("double clicking a link or narrow navigation does not accidentally pin it", () => {
  const onPin = jest.fn();
  render(<AppSidebar onToggle={jest.fn()} sidebarOpen={false} onPin={onPin} />);
  fireEvent.doubleClick(screen.getByRole("link", { name: "Spaces" }));
  window.innerWidth = 390;
  fireEvent.doubleClick(screen.getByRole("complementary"));
  expect(onPin).not.toHaveBeenCalled();
});

test.each([390, 1024])("touch navigation stays controlled by the drawer at %i pixels", (width) => {
  window.innerWidth = width;
  const original = window.matchMedia;
  window.matchMedia = jest.fn(() => ({ matches: false } as MediaQueryList));
  try {
    render(<AppSidebar onToggle={jest.fn()} sidebarOpen={false} />);
    const sidebar = screen.getByRole("complementary", { hidden: width < 860 });
    if (width < 860) expect(screen.queryByRole("complementary")).toBeNull();
    fireEvent.mouseEnter(sidebar);
    expect(sidebar.classList.contains("is-hovered")).toBe(false);
  } finally {
    window.matchMedia = original;
  }
});

test('New chat carries the fresh-chat request from another page and stays selected on the chat page', () => {
  const route = '/worlds/workshop';
  render(<AppSidebar onToggle={jest.fn()} sidebarOpen activeRoute={route} items={[
    { ...APP_NAV_ITEMS[0], label: 'New chat', route, newChat: true },
  ]} />);
  const link = screen.getByRole('link', { name: 'New chat' });
  expect(link.getAttribute('href')).toBe(route + '?new=1');
  expect(link.getAttribute('aria-current')).toBe('page');
});
