import { campaignParams, isPack, packFromDestination } from "@/lib/demo-packs";
import { parseEmailLink } from "@/lib/email-link";
import { signupDestination } from "@/lib/web-onboarding";

test("only explicit demo destinations opt in", () => {
  for (const value of ["/signup", "/worlds", "//elsewhere/demo/gears", "/demo/gears/extra", "/demo/unknown", "/demo/bearings-and-gears"]) {
    expect(packFromDestination(value)).toBeNull();
  }
  expect(isPack("constructor")).toBe(false);
  expect(signupDestination("/worlds")).toBe("/worlds");
});

test("a confirmation opened in another browser retains the pack and attribution", () => {
  const campaign = campaignParams({ ref: "reel", utm_source: "instagram", next: "//elsewhere", email: "discard" });
  const path = "/demo/bearings?" + campaign;
  expect(packFromDestination(path)).toBe("bearings");
  expect(campaign.toString()).toBe("ref=reel&utm_source=instagram");
  const callback = new URL("https://www.findez.ai/auth/callback");
  callback.searchParams.set("next", path);
  const fragment = new URLSearchParams({ token_hash: "x".repeat(32), type: "signup", redirect_to: callback.href });
  expect(parseEmailLink("#" + fragment)?.destination).toBe(path);
});
