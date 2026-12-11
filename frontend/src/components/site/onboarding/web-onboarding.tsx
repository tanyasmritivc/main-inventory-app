"use client";
import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { accountRequest } from "@/lib/account-request";
import { useApiSession } from "@/lib/use-api-session";
import { userFacingError } from "@/lib/user-facing-error";
import { continuePreview } from "@/lib/landing-preview";
import { FindEZWordmark } from "../findez-brand";
import styles from "./web-onboarding.module.css";

import { goals, isGoal, saveFocus, type Goal } from "@/lib/inventory-focus";

type Setup = { request_id: string; name: string; space: string; personal: boolean };
export function WebOnboarding({ userId, initialPrompt: prompt = "", defaults }: { userId: string; initialPrompt?: string; defaults?: {main_need?: string; keep_track?: string; tracked_in?: string} }) {
  const { accountId } = useApiSession();
  const router = useRouter();
  const [personal, setPersonal] = useState(true), [name, setName] = useState("");
  const [space, setSpace] = useState(""), [pending, setPending] = useState<Setup>();
  const [attempt, setAttempt] = useState(0);
  const [busy, setBusy] = useState(false), [ready, setReady] = useState(false), [error, setError] = useState("");
  const [goal, setGoal] = useState<Goal | "">(isGoal(defaults?.main_need) ? defaults.main_need : "");
  const [kit, setKit] = useState(defaults?.keep_track || ""), [source, setSource] = useState(defaults?.tracked_in || "");
  const locked = useRef(false);
  const key = `findez-organization-setup:${userId}`;
  useEffect(() => {
    if (accountId !== userId) return;
    let live = true;
    try {
      if (localStorage.getItem(`fz_web_onboarding_done_${userId}`)) { router.replace(continuePreview("/worlds", prompt)); return; }
      const raw = localStorage.getItem(key);
      if (raw) {
        const saved = JSON.parse(raw) as Setup;
        if (!saved.request_id || typeof saved.space !== "string" || typeof saved.name !== "string") throw new Error("Saved setup could not be verified.");
        const preferences = JSON.parse(localStorage.getItem(key + ":preferences") || "{}");
        setGoal(preferences.goal || ""); setKit(preferences.kit || ""); setSource(preferences.source || "");
        setPending(saved); setPersonal(saved.personal); setName(saved.name); setSpace(saved.space); setReady(true);
        return;
      }
      accountRequest<{ organizations: { is_personal?: boolean }[] }>(userId, "/organizations").then(result => {
        if (!live) return;
        if (result.organizations.some(org => !org.is_personal)) router.replace(continuePreview("/worlds", prompt));
        else return accountRequest<{has_items: boolean}>(userId, "/worlds/personal/directory").then(directory => {
          if (!live) return;
          if (directory.has_items) router.replace(continuePreview("/worlds", prompt)); else setReady(true);
        });
      }).catch(reason => { if (live) setError(userFacingError(reason, "Setup could not be loaded.")); });
    } catch (reason) { setError(userFacingError(reason, "Saved setup could not be loaded.")); }
    return () => { live = false; };
  }, [accountId, userId, key, router, prompt, attempt]);
  async function submit(event: React.FormEvent) {
    event.preventDefault();
    if (locked.current || accountId !== userId) return;
    locked.current = true; setBusy(true); setError("");
    try {
      const request = pending || { request_id: crypto.randomUUID(), name: personal ? "Personal" : name.trim(), space: space.trim(), personal };
      localStorage.setItem(key + ":preferences", JSON.stringify({goal, kit, source}));
      localStorage.setItem(key, JSON.stringify(request));
      setPending(request);
      const saved = await accountRequest<{ organization_id: string; space: { id: string } }>(userId, "/organization-setup", { method: "POST", body: request });
      if (!saved.organization_id || !saved.space?.id) throw new Error("Setup could not be confirmed. Retry this request.");
      if (goal || kit) await saveFocus(userId, request.personal ? "personal" : saved.organization_id, goal || "setup", kit, goal === "counts" ? source : undefined);
      localStorage.removeItem(key + ":preferences");
      localStorage.setItem(`fz_web_onboarding_done_${userId}`, "1");
      localStorage.removeItem(key);
      router.replace(continuePreview(`/worlds/${encodeURIComponent(request.personal ? "personal" : saved.organization_id)}?view=chat`, prompt));
    } catch (reason) { setError(userFacingError(reason, "Setup could not complete. Retry safely.")); }
    finally { locked.current = false; setBusy(false); }
  }
  async function continueWithoutSpace() {
    if (locked.current || accountId !== userId) return;
    locked.current = true; setBusy(true);
    try {
      if (goal || kit) await saveFocus(userId, "personal", goal || "setup", kit, goal === "counts" ? source : undefined);
      localStorage.setItem(`fz_web_onboarding_done_${userId}`, "1");
      router.replace(continuePreview("/worlds", prompt));
    } catch { setError("Your preferences could not be saved. Try again."); }
    finally { locked.current = false; setBusy(false); }
  }
  return <main className={styles.loading}>
    <FindEZWordmark />
    <section style={{ width: "min(440px, 90vw)", textAlign: "left" }}>
      <h1>Organization. Spaces. Your things.</h1>
      <p>Create your first Space. Everyone enrolled in your organization can view it.</p>
      {error && <p role="alert">{error}{!ready && <button onClick={() => { setError(""); setAttempt(v => v + 1); }}>Retry</button>}</p>}
      {!ready ? <p role="status">Loading your account...</p> : <form onSubmit={submit} className={styles.field}>
        <label>What would you like FindEZ to help you do first?
          <select value={goal} disabled={busy || !!pending} onChange={e => setGoal(e.target.value as Goal | "")}>
            <option value="">Choose a focus (optional)</option>{Object.entries(goals).map(([id, label]) => <option key={id} value={id}>{label}</option>)}
          </select></label>
        <label>What do you keep track of most?
          <select value={kit} disabled={busy || !!pending} onChange={e => setKit(e.target.value)}>
            <option value="">Skip</option>{Object.entries({home:"Home and personal",tools:"Tools and equipment",products:"Products I sell",warehouse:"Stockroom",engineering:"Engineering hardware",robotics:"Robotics",lab:"Lab or classroom",mixed:"A mix of things"}).map(([id,label]) => <option key={id} value={id}>{label}</option>)}
          </select></label>
        {goal === "counts" && <label>Where are your counts today?<select value={source} disabled={busy || !!pending} onChange={e => setSource(e.target.value)}>
          <option value="">Skip</option><option value="spreadsheet">Spreadsheet</option><option value="nowhere">Nowhere yet</option></select></label>}
        <label>Organization
          <select disabled={busy || !!pending} value={personal ? "personal" : "new"} onChange={e => setPersonal(e.target.value === "personal")}>
            <option value="personal">My personal organization</option><option value="new">New team organization</option>
          </select>
        </label>
        {!personal && <label>Organization name<input required maxLength={100} disabled={busy || !!pending} value={name} onChange={e => setName(e.target.value)} /></label>}
        <label>First Space<input required maxLength={100} placeholder="Workshop, kitchen, parts shelf..." disabled={busy || !!pending} value={space} onChange={e => setSpace(e.target.value)} /></label>
        <button className="workspace-button primary" disabled={busy || !space.trim() || (!personal && !name.trim())}>{busy ? "Creating..." : pending ? "Retry setup" : "Create Space"}</button>
        <button className="workspace-button" type="button" disabled={busy} onClick={() => void continueWithoutSpace()}>Continue to FindEZ</button>
      </form>}
    </section>
  </main>;
}
