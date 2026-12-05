/** @jest-environment jsdom */
import { fireEvent, render, screen, waitFor } from "@testing-library/react";
import { SignupEntry } from "@/components/onboarding/signup-flow";
import { defaults, draftKey } from "@/lib/onboarding-answers";

jest.mock("next/navigation", () => ({ useSearchParams: () => new URLSearchParams() }));
jest.mock("@/components/site/auth-form", () => ({
  AuthForm: ({ onboardingReturn }: { onboardingReturn: string }) => <a href={onboardingReturn}>Account form</a>,
}));

test("reloading an abandoned signup starts fresh while an auth callback keeps its answers", async () => {
  const answers = { ...defaults, category: "robotics", people: "team", need: "counts" };
  const save = (step: number) => sessionStorage.setItem(draftKey, JSON.stringify({answers,step,stamp:Date.now()}));
  Object.defineProperty(window,"matchMedia",{configurable:true,value:()=>({matches:true})});
  window.scrollTo = jest.fn();
  save(3);
  const view = render(<SignupEntry/>);
  await screen.findByText("How do you want to start?");
  fireEvent.click(screen.getByRole("button",{name:/Try a sample space/}));
  const form = await screen.findByRole("link",{name:"Account form"});
  const callback = new URL(form.getAttribute("href")!, "https://findez.ai");
  expect(callback.pathname).toBe("/onboarding/finish");
  expect(Object.fromEntries(callback.searchParams)).toMatchObject({...answers,start:"sample"});
  expect(sessionStorage.getItem(draftKey)).toBeNull();
  view.unmount();
  // This was persisted by the previous release for users already on the form.
  save(4);
  render(<SignupEntry/>);
  await waitFor(()=>expect(JSON.parse(sessionStorage.getItem(draftKey)!).step).toBe(0));
  expect(screen.getByRole("heading").textContent).toBe("What are you organizing?");
  expect(screen.getByRole("button",{name:/Robotics or hardware/}).getAttribute("aria-pressed")).toBe("false");
});

test("a browser that blocks draft storage can still reach signup", async () => {
  const write = jest.spyOn(Storage.prototype, "setItem").mockImplementation(() => {throw new Error("Storage unavailable");});
  const clear = jest.spyOn(Storage.prototype, "removeItem").mockImplementation(() => {throw new Error("Storage unavailable");});
  try {
    render(<SignupEntry/>);
    await waitFor(()=>expect(write).toHaveBeenCalled());
    fireEvent.click(screen.getByRole("button",{name:"Skip"}));
    expect(await screen.findByRole("link",{name:"Account form"})).toBeTruthy();
  } finally {
    write.mockRestore(); clear.mockRestore();
  }
});
