"use client";
import { useEffect, useState } from "react";
import Link from "next/link";
import { accountRequest } from "@/lib/account-request";
import { ApiError } from "@/lib/api";
import { demoPacks, type PackKey } from "@/lib/demo-packs";
import styles from "./demo.module.css";

type Receipt = { space: string; space_id: string; inventory_id: string };
export function DemoInstaller({ accountId, pack, campaign }: { accountId: string; pack: PackKey; campaign: string }) {
  const [attempt, retry] = useState(0);
  const [error, setError] = useState("");
  useEffect(() => {
    const controller = new AbortController();
    accountRequest<Receipt>(accountId, `/demo-packs/${pack}/install`, { method: "POST", signal: controller.signal })
      .then(receipt => {
        if (controller.signal.aborted) return;
        if (!receipt.space_id || !receipt.inventory_id || !receipt.space) throw new Error("Incomplete receipt");
        const query = new URLSearchParams(campaign);
        query.set("inventory", receipt.inventory_id);
        query.set("space", receipt.space);
        query.set("demo", pack);
        query.set("demoSpace", receipt.space_id);
        window.location.replace("/inventory?" + query);
      }).catch(reason => {
        if (controller.signal.aborted) return;
        console.warn("Demo setup failed", { pack, status: reason instanceof ApiError ? reason.status : undefined });
        setError(reason instanceof ApiError && reason.status === 409 ? "Your inventory has reached its limit for this demo." : "We couldn't set up the demo. Try again.");
      });
    return () => controller.abort();
  }, [accountId, pack, campaign, attempt]);
  return <main className={styles.entry}><section>
    <h1>{demoPacks[pack].title}</h1>
    <p role={error ? "alert" : "status"}>{error || demoPacks[pack].loading}</p>
    {error && <button type="button" className="workspace-button" onClick={() => {setError(""); retry(value => value + 1);}}>Try again</button>}
    <Link href="/worlds/personal">Open FindEZ</Link>
  </section></main>;
}
