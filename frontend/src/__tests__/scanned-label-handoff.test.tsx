/** @jest-environment jsdom */

import { fireEvent, render, screen } from "@testing-library/react";
import { ScannedLabelHandoff } from "@/app/scanned-label/scanned-label-handoff";
import { APP_STORE_URL } from "@/lib/app-store";
import { scannedLabelQuery } from "@/lib/scanned-label";

test("the iPhone handoff retains the item when opening FindEZ or continuing on web", () => {
  const agent = jest.spyOn(navigator, "userAgent", "get").mockReturnValue("iPhone Safari");
  jest.useFakeTimers();
  try {
    const query = "inventory=inv-1&item=i-2";
    const view = render(<ScannedLabelHandoff query={query} />);
    expect(screen.getByRole("heading").textContent).toBe("FindEZ is better in the app");
    expect(screen.getByText("Get FindEZ on the App Store").getAttribute("href")).toBe(APP_STORE_URL);
    expect(screen.getByText("Already installed? Open FindEZ").getAttribute("href")).toBe(`https://www.findez.ai/open-app?${query}`);
    expect(screen.getByText("Continue on the website").getAttribute("href")).toBe(`/inventory?${query}&web=1`);
    expect(jest.getTimerCount()).toBeGreaterThan(0);
    fireEvent(window, new Event("pagehide"));
    expect(jest.getTimerCount()).toBe(0);
    view.unmount();
  } finally {
    jest.useRealTimers();
    agent.mockRestore();
  }
});

test("only unambiguous printed label targets are eligible", () => {
  expect(scannedLabelQuery(new URLSearchParams("space=Shelf+A&inventory=i"))).toBe("space=Shelf+A&inventory=i");
  for (const query of ["inventory=i", "item=a&space=b", "item=a&item=b", "item=a&inventory=", "item=a&web=1"]) {
    expect(scannedLabelQuery(new URLSearchParams(query))).toBeNull();
  }
});
