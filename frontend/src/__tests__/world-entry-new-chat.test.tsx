/** @jest-environment jsdom */
import { render, waitFor } from "@testing-library/react";
import { WorldEntry } from "@/components/site/world-entry";
import { accountRequest } from "@/lib/account-request";
import { rememberPage } from "@/lib/app-resume";
import { rememberWorld } from "@/lib/world-entry";

const mockRouter = { replace: jest.fn() };
jest.mock("next/navigation", () => ({ useRouter: () => mockRouter }));
jest.mock("@/lib/use-api-session", () => ({ useApiSession: () => ({ accountId: "account" }) }));
jest.mock("@/lib/account-request", () => ({ accountRequest: jest.fn() }));

test("the directory's New chat opens the selected organization even when the last page was Spaces", async () => {
  rememberPage("account", "/worlds/team?view=spaces");
  rememberWorld("account", "team");
  jest.mocked(accountRequest).mockResolvedValue({ organizations: [{ organization_id: "team" }] });
  render(<WorldEntry freshChat />);
  await waitFor(() => expect(mockRouter.replace).toHaveBeenCalledWith("/worlds/team?new=1"));
  expect(mockRouter.replace).not.toHaveBeenCalledWith("/worlds/team?view=spaces");
});
