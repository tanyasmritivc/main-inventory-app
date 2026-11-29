/** @jest-environment jsdom */
import { fireEvent, render, screen } from "@testing-library/react";
import { usePathname } from "next/navigation";
import { MobileAppChoice } from "@/components/site/mobile-app-choice";
import { APP_STORE_URL, HOME_APP_CHOICE_COOKIE, openAppUniversalLink } from "@/lib/app-store";

jest.mock("next/navigation", () => ({ usePathname: jest.fn() }));

function device(userAgent: string, touches = 0) {
  Object.defineProperty(navigator, "userAgent", { configurable: true, value: userAgent });
  Object.defineProperty(navigator, "maxTouchPoints", { configurable: true, value: touches });
}

beforeEach(() => {
  jest.mocked(usePathname).mockReturnValue("/");
  sessionStorage.clear();
  document.cookie = `${HOME_APP_CHOICE_COOKIE}=; Max-Age=0; Path=/`;
  device("iPhone Instagram");
});

test.each([["iPhone Instagram", 1], ["Macintosh", 5]])("offers an explicit choice on %s", (ua, touches) => {
  device(String(ua), Number(touches));
  const entry = window.location.href;
  const view = render(<MobileAppChoice />);
  expect(screen.getByRole("dialog", { name: "FindEZ is better in the app" })).toBeTruthy();
  expect(screen.getByRole("link", { name: "Open FindEZ app" }).getAttribute("href")).toBe("https://www.findez.ai/open-app");
  expect(screen.getByRole("link", { name: "Get it on the App Store" }).getAttribute("href")).toBe(APP_STORE_URL);
  fireEvent.click(screen.getByRole("button", { name: "Continue on website" }));
  expect(window.location.href).toBe(entry);
  view.unmount();
  render(<MobileAppChoice />);
  expect(screen.queryByRole("dialog")).toBeNull();
});

test("uses the other associated host when already on www", () => {
  expect(openAppUniversalLink("www.findez.ai")).toBe("https://findez.ai/open-app");
});

test("Android can open the web app or stay on the page", () => {
  device("Android");
  render(<MobileAppChoice />);
  expect(screen.getByRole("link", { name: "Open web app" }).getAttribute("href")).toBe("/signin");
  expect(screen.queryByText("Get it on the App Store")).toBeNull();
  fireEvent.click(screen.getByRole("button", { name: "Continue on website" }));
  expect(screen.queryByRole("dialog")).toBeNull();
});

test("desktop visits and ordinary invitation links skip the prompt", () => {
  device("Macintosh");
  const view = render(<MobileAppChoice />);
  expect(screen.queryByRole("dialog")).toBeNull();
  device("iPhone");
  jest.mocked(usePathname).mockReturnValue("/join/team/ABC123");
  view.rerender(<MobileAppChoice />);
  expect(screen.queryByRole("dialog")).toBeNull();
});

test("only a homepage redirect carries the prompt into a workspace", () => {
  jest.mocked(usePathname).mockReturnValue("/worlds");
  const view = render(<MobileAppChoice />);
  expect(screen.queryByRole("dialog")).toBeNull();
  view.unmount();
  document.cookie = `${HOME_APP_CHOICE_COOKIE}=1; Path=/`;
  render(<MobileAppChoice />);
  expect(screen.getByRole("dialog")).toBeTruthy();
  expect(document.cookie).not.toContain(HOME_APP_CHOICE_COOKIE);
});
