/** @jest-environment jsdom */
import { finishProviderSignup, providerSignupDestination, signupProfileKey } from "@/lib/signup-profile";

test("only the completed provider attempt hands details to its account", () => {
  const next = "/join/team/ABC123?download=1#team";
  const abandoned = providerSignupDestination(next, {organization:"First"});
  const completed = providerSignupDestination(next, {organization:"Second"});
  expect(abandoned).not.toBe(completed);
  expect(finishProviderSignup(next, "ordinary-signin")).toBe(next);
  expect(localStorage.getItem(signupProfileKey("ordinary-signin"))).toBeNull();
  expect(finishProviderSignup(completed,"second")).toBe(next);
  expect(JSON.parse(localStorage.getItem(signupProfileKey("second"))!)).toEqual({organization:"Second"});
  finishProviderSignup(completed,"other");
  expect(localStorage.getItem(signupProfileKey("other"))).toBeNull();
});
