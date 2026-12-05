// The account is unknown until the provider callback exchanges its code.
// Keep each draft in its originating tab and bind it to that exchange.
const providerDraft = "findez.oauth-signup.";
const handoffParam = "findez_signup_attempt";

export function signupProfileKey(account: string) {
  return "findez_pending_signup_profile." + account;
}

export function rememberSignupProfile(account: string, profile: unknown) {
  try {
    localStorage.setItem(signupProfileKey(account), JSON.stringify(profile));
  } catch {
    // Email signup also sends these details in the account metadata.
  }
}

export function providerSignupDestination(next: string, profile: unknown) {
  const id = crypto.randomUUID();
  sessionStorage.setItem(providerDraft + id, JSON.stringify(profile));
  const url = new URL(next, window.location.origin);
  url.searchParams.set(handoffParam, id);
  return url.pathname + url.search + url.hash;
}

export function finishProviderSignup(next: string, account: string) {
  const url = new URL(next, window.location.origin);
  const id = url.searchParams.get(handoffParam);
  if (!id) return next;
  url.searchParams.delete(handoffParam);
  if (/^[a-f0-9-]{36}$/i.test(id)) {
    const key = providerDraft + id;
    try {
      const raw = sessionStorage.getItem(key);
      if (raw) {
        const profile = JSON.parse(raw);
        // A provider signup needs this handoff to persist the accepted terms.
        localStorage.setItem(signupProfileKey(account), JSON.stringify(profile));
        sessionStorage.removeItem(key);
      }
    } catch {
      // Surface storage failure to the caller without replaying the exchange.
      throw new Error("Signup details could not be saved on this browser.");
    }
  }
  return url.pathname + url.search + url.hash;
}
