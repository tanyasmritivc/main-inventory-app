/** @jest-environment jsdom */
import { navigateAfterAuth } from "@/lib/auth-callback";

import { act, fireEvent, render, screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { AuthForm } from "@/components/site/auth-form";

const push = jest.mocked(navigateAfterAuth);
const refresh = jest.fn();
const signUp = jest.fn();
const signInWithOAuth = jest.fn();
const resend = jest.fn();
const resetPasswordForEmail = jest.fn();
const signInWithPassword = jest.fn();
const upsert = jest.fn();
const from = jest.fn(() => ({ upsert }));
let mockRedirect = "/inventory";
let mockPrompt = "";

jest.mock("@/lib/auth-callback", () => ({ ...jest.requireActual("@/lib/auth-callback"), navigateAfterAuth: jest.fn() }));
jest.mock("next/navigation", () => ({
  useRouter: () => ({ push, refresh, replace: jest.fn() }),
  useSearchParams: () =>
    new URLSearchParams({ redirect: mockRedirect, prompt: mockPrompt }),
}));
jest.mock("@/lib/supabase/browser", () => ({
  createSupabaseBrowserClient: () => ({
    auth: {
      signInWithOAuth,
      signUp,
      signInWithPassword,
      resend,
      resetPasswordForEmail,
    },
    from,
  }),
}));
jest.mock("@/components/site/app-dialog-provider", () => ({
  useAppDialog: () => ({ showNotice: jest.fn() }),
}));

const PENDING_KEY = "findez_pending_signup_profile.u1";

async function submitSignup() {
  render(<AuthForm mode="signup" />);
  await userEvent.type(screen.getByLabelText("First name"), "Ada");
  await userEvent.type(screen.getByLabelText("Last name"), "Lovelace");
  await userEvent.type(screen.getByLabelText("Email"), "  ada@example.com ");
  await userEvent.type(
    screen.getByLabelText("Password"),
    "correct horse battery",
  );
  await userEvent.click(screen.getByRole("checkbox", { name: /at least 13/ }));
  await userEvent.click(screen.getByRole("button", { name: "Create account" }));
}

beforeEach(() => {
  jest.clearAllMocks();
  mockRedirect = "/inventory";
  mockPrompt = "";
  window.localStorage.clear();
});

test("signup sends a trimmed email and a confirmation link back through /auth/callback", async () => {
  signUp.mockResolvedValue({
    data: { user: { id: "u1" }, session: null },
    error: null,
  });
  await submitSignup();

  await waitFor(() => expect(signUp).toHaveBeenCalled());
  const args = signUp.mock.calls[0][0];
  expect(args.email).toBe("ada@example.com");
  const redirect = new URL(args.options.emailRedirectTo);
  expect(redirect.origin).toBe(window.location.origin);
  expect(redirect.pathname).toBe("/auth/callback");
  expect(redirect.searchParams.get("next")).toBe("/worlds");
  expect(args.options.data.display_name).toBe("Ada Lovelace");
  expect(args.options.data.terms_version).toBe("2026-11-11");
  expect(args.options.data.eligibility_attested).toBe(true);
  expect(Number.isNaN(Date.parse(args.options.data.terms_accepted_at))).toBe(
    false,
  );
});
test("signup cannot send account data before eligibility and Terms are affirmed", async () => {
  const { container } = render(<AuthForm mode="signup" />);
  fireEvent.submit(container.querySelector("form")!);
  expect(await screen.findByRole("alert")).toHaveProperty(
    "textContent",
    "Confirm your eligibility and accept the Terms of Service to create an account.",
  );
  expect(signUp).not.toHaveBeenCalled();
});

test("when confirmation is required (no session) the user is told to check their email", async () => {
  signUp.mockResolvedValue({
    data: { user: { id: "u1" }, session: null },
    error: null,
  });
  await submitSignup();

  expect((await screen.findByRole("status")).textContent).toMatch(
    /check your email/i,
  );
  expect(screen.getByRole("status").textContent).toContain("ada@example.com");
  expect(push).not.toHaveBeenCalled();
  // No session means the browser cannot write the profile; the pending profile is
  // kept so AppShell can complete it after confirmation.
  expect(upsert).not.toHaveBeenCalled();
  expect(
    JSON.parse(window.localStorage.getItem(PENDING_KEY) ?? "{}"),
  ).toMatchObject({ displayName: "Ada Lovelace" });
});

test("when signup returns a session the profile is saved and the user continues", async () => {
  signUp.mockResolvedValue({
    data: { user: { id: "u1" }, session: { user: { id: "u1" } } },
    error: null,
  });
  upsert.mockResolvedValue({ error: null });
  await submitSignup();

  await waitFor(() => expect(push).toHaveBeenCalledWith("/worlds"));
  expect(from).toHaveBeenCalledWith("profiles");
  expect(upsert).toHaveBeenCalledWith(
    expect.objectContaining({
      id: "u1",
      first_name: "Ada",
      last_name: "Lovelace",
    }),
  );
  expect(screen.queryByRole("alert")).toBeNull();
});

test("a profile save failure is shown instead of being swallowed", async () => {
  signUp.mockResolvedValue({
    data: { user: { id: "u1" }, session: { user: { id: "u1" } } },
    error: null,
  });
  upsert.mockResolvedValue({
    error: { message: "permission denied for table profiles" },
  });
  await submitSignup();

  expect((await screen.findByRole("alert")).textContent).toMatch(
    /profile details could not be saved/i,
  );
  expect(
    screen
      .getByRole("link", { name: "Continue to FindEZ" })
      .getAttribute("href"),
  ).toBe("/worlds");
  expect(push).not.toHaveBeenCalled();
});

test("a signup error is shown and nothing is saved", async () => {
  signUp.mockResolvedValue({
    data: { user: null, session: null },
    error: new Error("User already registered"),
  });
  await submitSignup();

  expect(await screen.findByRole("alert")).toBeTruthy();
  expect(upsert).not.toHaveBeenCalled();
  expect(push).not.toHaveBeenCalled();
});

test("sign-in trims the email and keeps the existing redirect", async () => {
  signInWithPassword.mockResolvedValue({ error: null });
  render(<AuthForm mode="signin" />);
  await userEvent.type(screen.getByLabelText("Email"), " ada@example.com ");
  await userEvent.type(screen.getByLabelText("Password"), "secret-password");
  await userEvent.click(screen.getByRole("button", { name: "Sign in" }));

  await waitFor(() => expect(push).toHaveBeenCalledWith("/inventory"));
  expect(signInWithPassword).toHaveBeenCalledWith({
    email: "ada@example.com",
    password: "secret-password",
  });
});

test("signup preserves an install invitation in account metadata before email confirmation", async () => {
  mockRedirect = "/join/team/TEAM23?download=1";
  signUp.mockResolvedValue({
    data: { user: { id: "u1" }, session: null },
    error: null,
  });
  await submitSignup();
  await screen.findByRole("status");
  expect(
    signUp.mock.calls[0][0].options.data.findez_pending_invitation,
  ).toEqual({
    v: 1,
    kind: "team",
    code: "TEAM23",
    created_at: expect.any(Number),
  });
  expect(
    new URL(signUp.mock.calls[0][0].options.emailRedirectTo).searchParams.get(
      "next",
    ),
  ).toBe(mockRedirect);
  expect(
    screen.getByRole("link", { name: "Sign in" }).getAttribute("href"),
  ).toBe("/signin?redirect=%2Fjoin%2Fteam%2FTEAM23%3Fdownload%3D1");
});

test("reset password keeps the verified recovery callback destination", async () => {
  resetPasswordForEmail.mockResolvedValue({ error: null });
  render(<AuthForm mode="signin" />);
  await userEvent.type(screen.getByLabelText("Email"), "ada@example.com");
  await userEvent.click(
    screen.getByRole("button", { name: "Forgot password?" }),
  );
  await waitFor(() =>
    expect(resetPasswordForEmail).toHaveBeenCalledWith("ada@example.com", {
      redirectTo: `${window.location.origin}/auth/callback?next=/reset-password`,
    }),
  );
  expect(signInWithPassword).not.toHaveBeenCalled();
});
test("requests a fresh confirmation for the entered email and preserves invitation destination", async () => {
  mockRedirect = "/join/team/TEAM23?download=1";
  resend.mockResolvedValue({ error: null });
  render(<AuthForm mode="signin" />);
  await userEvent.type(screen.getByLabelText("Email"), "ada@example.com");
  await userEvent.click(
    screen.getByRole("button", { name: "Resend confirmation email" }),
  );
  await screen.findByRole("status");
  const input = resend.mock.calls[0][0];
  expect(input.email).toBe("ada@example.com");
  expect(input.type).toBe("signup");
  expect(new URL(input.options.emailRedirectTo).searchParams.get("next")).toBe(
    mockRedirect,
  );
  expect(push).not.toHaveBeenCalled();
  expect(signUp).not.toHaveBeenCalled();
});
test("resend rejects empty email and reports throttling without claiming delivery", async () => {
  resend.mockResolvedValue({ error: new Error("email rate limit exceeded") });
  render(<AuthForm mode="signin" />);
  await userEvent.click(
    screen.getByRole("button", { name: "Resend confirmation email" }),
  );
  expect(resend).not.toHaveBeenCalled();
  await userEvent.type(screen.getByLabelText("Email"), "ada@example.com");
  await userEvent.click(
    screen.getByRole("button", { name: "Resend confirmation email" }),
  );
  expect((await screen.findByRole("alert")).textContent).toContain(
    "Too many attempts",
  );
  expect(screen.queryByRole("status")).toBeNull();
});

test("preview prompt survives email confirmation and the sign-in alternative", async () => {
  mockPrompt = "Add 10 AA batteries & 2 cables";
  signUp.mockResolvedValue({
    data: { user: { id: "u1" }, session: null },
    error: null,
  });
  await submitSignup();
  const callback = new URL(signUp.mock.calls[0][0].options.emailRedirectTo);
  const next = new URL(callback.searchParams.get("next")!, "https://findez.ai");
  expect(next.pathname).toBe("/worlds");
  expect(next.searchParams.get("q")).toBe(mockPrompt);
  const signin = new URL(
    screen.getByRole("link", { name: "Sign in" }).getAttribute("href")!,
    "https://findez.ai",
  );
  expect(signin.searchParams.get("prompt")).toBe(mockPrompt);
  expect(screen.getByLabelText("Your preview request").textContent).toContain(
    mockPrompt,
  );
  expect(push).not.toHaveBeenCalled();
});

test("signing in resumes the prompt without creating inventory", async () => {
  mockPrompt = "Find my drill";
  signInWithPassword.mockResolvedValue({ error: null });
  render(<AuthForm mode="signin" />);
  await userEvent.type(screen.getByLabelText("Email"), "ada@example.com");
  await userEvent.type(
    screen.getByLabelText("Password"),
    "correct horse battery",
  );
  await userEvent.click(screen.getByRole("button", { name: "Sign in" }));
  await waitFor(() =>
    expect(push).toHaveBeenCalledWith("/worlds?q=Find+my+drill"),
  );
  expect(from).not.toHaveBeenCalled();
});

test("OAuth signup uses the same prompt handoff after legal consent", async () => {
  mockPrompt = "Create a space for my tools";
  signInWithOAuth.mockResolvedValue({ data: {}, error: null });
  render(<AuthForm mode="signup" />);
  await userEvent.type(screen.getByLabelText("First name"), "Ada");
  await userEvent.type(screen.getByLabelText("Last name"), "Lovelace");
  await userEvent.click(screen.getByRole("checkbox", { name: /at least 13/ }));
  await userEvent.click(
    screen.getByRole("button", { name: "Continue with Google" }),
  );
  await waitFor(() => expect(signInWithOAuth).toHaveBeenCalled());
  const callback = new URL(signInWithOAuth.mock.calls[0][0].options.redirectTo);
  expect(
    new URL(
      callback.searchParams.get("next")!,
      "https://findez.ai",
    ).searchParams.get("q"),
  ).toBe(mockPrompt);
});


test.each(["Google", "Apple"])("%s responds to the first tap and starts only once", async (name) => {
  let resolve!: (value: unknown) => void;
  signInWithOAuth.mockImplementation(() => new Promise(done => { resolve = done; }));
  render(<AuthForm />);
  const button = screen.getByRole("button", { name: `Continue with ${name}` });
  fireEvent.click(button);
  expect(screen.getByRole("button", { name: `Opening ${name}…` }).getAttribute("aria-busy")).toBe("true");
  fireEvent.click(button);
  fireEvent.submit(document.querySelector("form")!);
  expect(signInWithOAuth).toHaveBeenCalledTimes(1);
  expect(signInWithPassword).not.toHaveBeenCalled();
  await act(async () => { resolve({ data: {}, error: null }); });
  expect(button.hasAttribute("disabled")).toBe(true);
});

test("Safari page-cache return re-enables every sign-in method", async () => {
  signInWithOAuth.mockResolvedValue({ data: {}, error: null });
  render(<AuthForm />);
  fireEvent.click(screen.getByRole("button", { name: "Continue with Google" }));
  await waitFor(() => expect(signInWithOAuth).toHaveBeenCalledTimes(1));
  const event = new Event("pageshow");
  Object.defineProperty(event, "persisted", { value: true });
  fireEvent(window, event);
  const apple = screen.getByRole("button", { name: "Continue with Apple" });
  expect(apple.hasAttribute("disabled")).toBe(false);
  expect(screen.getByRole("button", { name: "Sign in" }).hasAttribute("disabled")).toBe(false);
  fireEvent.click(apple);
  await waitFor(() => expect(signInWithOAuth).toHaveBeenCalledTimes(2));
  expect(signInWithOAuth.mock.calls[1][0].provider).toBe("apple");
});

test("ordinary pageshow does not unlock a pending provider request", async () => {
  signInWithOAuth.mockResolvedValue({ data: {}, error: null });
  render(<AuthForm />);
  fireEvent.click(screen.getByRole("button", { name: "Continue with Google" }));
  fireEvent(window, new Event("pageshow"));
  expect(screen.getByRole("button", { name: "Continue with Apple" }).hasAttribute("disabled")).toBe(true);
  await waitFor(() => expect(signInWithOAuth).toHaveBeenCalledTimes(1));
});

test("a failed provider start shows an error and permits one deliberate retry", async () => {
  signInWithOAuth.mockRejectedValueOnce(new Error("Network unavailable"))
    .mockResolvedValue({ data: {}, error: null });
  render(<AuthForm />);
  fireEvent.click(screen.getByRole("button", { name: "Continue with Apple" }));
  await screen.findByRole("alert");
  fireEvent.click(screen.getByRole("button", { name: "Continue with Apple" }));
  await waitFor(() => expect(signInWithOAuth).toHaveBeenCalledTimes(2));
});

test("password sign-in uses browser-autofilled fields without requiring React change events", async () => {
  signInWithPassword.mockResolvedValue({ error: null });
  render(<AuthForm />);
  const setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value")!.set!;
  setter.call(screen.getByLabelText("Email"), " ada@example.com ");
  setter.call(screen.getByLabelText("Password"), "autofilled-password");
  fireEvent.submit(document.querySelector("form")!);
  fireEvent.submit(document.querySelector("form")!);
  await waitFor(() => expect(push).toHaveBeenCalledWith("/inventory"));
  expect(signInWithPassword).toHaveBeenCalledTimes(1);
  expect(signInWithPassword).toHaveBeenCalledWith({ email: "ada@example.com", password: "autofilled-password" });
  expect(screen.getByRole("button", { name: "Signing in…" }).hasAttribute("disabled")).toBe(true);
});

test.each([true, false])("demo sign-up retains its destination with confirmation required = %s", async (confirm) => {
  mockRedirect = "/demo/bearings?ref=reel&utm_source=instagram";
  const user = { id: "demo-user" };
  signUp.mockResolvedValue({ data: { user, session: confirm ? null : { user } }, error: null });
  upsert.mockResolvedValue({ error: null });
  await submitSignup();
  const callback = new URL(signUp.mock.calls[0][0].options.emailRedirectTo);
  expect(callback.searchParams.get("next")).toBe(mockRedirect);
  if (confirm) {
    expect((await screen.findByRole("status")).textContent).toMatch(/check your email/i);
    expect(push).not.toHaveBeenCalled();
  } else {
    await waitFor(() => expect(push).toHaveBeenCalledWith(mockRedirect));
  }
});

test("signup reads autofilled profile fields from the submitted form", async () => {
  signUp.mockResolvedValue({data:{user:{id:"u1"},session:null},error:null});
  render(<AuthForm mode="signup" />);
  await userEvent.click(screen.getByRole("checkbox"));
  const fields = {first_name:"Ada",last_name:"Lovelace",organization:"FTC",email:"ada@example.com",password:"test-password"};
  const setter = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value")!.set!;
  for (const [name, value] of Object.entries(fields)) setter.call(document.querySelector('[name="'+name+'"]'),value);
  fireEvent.submit(document.querySelector("form")!);
  await screen.findByRole("status");
  expect(signUp.mock.calls[0][0].options.data).toMatchObject({display_name:"Ada Lovelace",organization:"FTC"});
});

test("reset and resend use the email displayed by the password manager", async () => {
  resetPasswordForEmail.mockResolvedValue({error:null});
  resend.mockResolvedValue({error:null});
  render(<AuthForm />);
  Object.getOwnPropertyDescriptor(HTMLInputElement.prototype,"value")!.set!.call(screen.getByLabelText("Email"),"ada@example.com");
  await userEvent.click(screen.getByRole("button",{name:"Forgot password?"}));
  await userEvent.click(screen.getByRole("button",{name:"Resend confirmation email"}));
  expect(resetPasswordForEmail.mock.calls[0][0]).toBe("ada@example.com");
  expect(resend.mock.calls[0][0].email).toBe("ada@example.com");
});
