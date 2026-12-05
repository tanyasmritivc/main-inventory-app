"use client";
import { useEffect, useRef, useState, type FormEvent } from "react";
import Link from "next/link";
import { ArrowUpRight } from "lucide-react";
import { AskMarkdown } from "@/components/site/ask-markdown";
import { apiBase } from "@/lib/api";
import { accountToken } from "@/lib/account-request";
import { readAskEvents } from "@/lib/ask-stream";
import { activeInventory, assertInventory } from "@/lib/inventory-selection";
import { demoPacks, type PackKey } from "@/lib/demo-packs";
import styles from "./demo.module.css";

export function DemoAsk({ pack, spaceId, accountId, onRemove }: { pack: PackKey; spaceId: string; accountId: string; onRemove?: () => void }) {
  const questions = demoPacks[pack].questions;
  const [question, setQuestion] = useState<string>(questions[0].question);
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
  return <section className={styles.ask} aria-labelledby="demo-title">
    <header className={styles.demoHeader}>
      <div>
        <h2 id="demo-title">Ask this Space</h2>
        <p>Sample inventory · Stock alerts off</p>
      </div>
      {onRemove && <button type="button" className={styles.textAction} onClick={onRemove}>Remove demo</button>}
    </header>
    <form onSubmit={ask}>
      <div className={styles.composer}>
        <textarea aria-labelledby="demo-title" rows={1} maxLength={2000} value={question}
          onChange={event => setQuestion(event.target.value)} />
        <button className="workspace-button primary" disabled={busy || !question.trim()}>{busy ? "Asking…" : "Ask"}</button>
      </div>
      <div className={styles.shortcuts}>
        <div className={styles.chips} role="group" aria-label="Suggested questions">
          {questions.map(suggestion => <button key={suggestion.question} type="button"
            title={suggestion.question} aria-pressed={question === suggestion.question}
            onClick={() => setQuestion(suggestion.question)}>{suggestion.label}</button>)}
        </div>
        <Link className={styles.textAction} href="/worlds/personal">My organization <ArrowUpRight size={13} aria-hidden /></Link>
      </div>
    </form>
    {error && <p role="alert">{error}</p>}
    {answer && <div className={styles.answer} role="status"><AskMarkdown>{answer}</AskMarkdown></div>}
  </section>;
}
