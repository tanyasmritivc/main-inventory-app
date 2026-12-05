"use client";
import { useEffect, useRef, useState, type FormEvent } from "react";
import Link from "next/link";
import { apiBase } from "@/lib/api";
import { accountToken } from "@/lib/account-request";
import { readAskEvents } from "@/lib/ask-stream";
import { activeInventory, assertInventory } from "@/lib/inventory-selection";
import { demoPacks, type PackKey } from "@/lib/demo-packs";
import styles from "./demo.module.css";

export function DemoAsk({ pack, spaceId, accountId, onRemove }: { pack: PackKey; spaceId: string; accountId: string; onRemove?: () => void }) {
  const questions = demoPacks[pack].questions;
  const [question, setQuestion] = useState<string>(questions[0]);
  const [answer, setAnswer] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const pending = useRef<AbortController | null>(null);
  useEffect(() => () => pending.current?.abort(), []);
  async function ask(event: FormEvent) {
    event.preventDefault();
    if (!question.trim() || pending.current) return;
    const controller = new AbortController();
    pending.current = controller;
    setBusy(true); setError(""); setAnswer("");
    try {
      const inventory = activeInventory();
      if (!inventory || inventory.accountId !== accountId) throw new Error();
      const token = await accountToken(accountId);
      assertInventory(inventory);
      const result = await fetch(`${apiBase()}/inventories/${encodeURIComponent(inventory.inventory_id)}/space-chat/${encodeURIComponent(spaceId)}/ai_command`, {
        method: "POST", signal: controller.signal, cache: "no-store",
        headers: { Authorization: "Bearer " + token, "Content-Type": "application/json", Accept: "text/event-stream" },
        body: JSON.stringify({message: question.trim()}),
      });
      if (!result.ok || !result.body) throw new Error();
      await readAskEvents(result.body, message => {
        assertInventory(inventory);
        if (message.type === "done" && message.assistant_message) setAnswer(message.assistant_message);
      }, controller.signal, 120_000);
    } catch {
      if (!controller.signal.aborted) setError("Your question could not be answered. Try again.");
    } finally { pending.current = null; if (!controller.signal.aborted) setBusy(false); }
  }
  return <section className={styles.ask}>
    <div className={styles.demoHeader}>
      <div><strong>Sample inventory</strong><p>The sample items have stock alerts turned off.</p></div>
      {onRemove && <button type="button" className="workspace-button" onClick={onRemove}>Remove demo</button>}
    </div>
    <form onSubmit={ask}><label htmlFor="demo-question">Ask this Space</label>
      <textarea id="demo-question" rows={2} maxLength={2000} value={question} onChange={e => setQuestion(e.target.value)} />
      <div className={styles.chips}>{questions.map(text => <button key={text} type="button" onClick={() => setQuestion(text)}>{text}</button>)}</div>
      <button className="workspace-button primary" disabled={busy || !question.trim()}>{busy ? "Asking..." : "Ask"}</button>
    </form>
    {error && <p role="alert">{error}</p>}{answer && <p className={styles.answer} role="status">{answer}</p>}
    <Link href="/worlds/personal">Open my organization</Link>
  </section>;
}
