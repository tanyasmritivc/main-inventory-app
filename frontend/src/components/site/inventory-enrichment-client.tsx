"use client";
import { useCallback, useEffect, useRef, useState } from "react";
import Link from "@/components/site/inventory-link";
import { ApiError } from "@/lib/api";
import { useApiSession } from "@/lib/use-api-session";
import { userFacingError } from "@/lib/user-facing-error";
import { intelligenceRequest, inventoryRoles, suggestionPhoto, type EnrichmentReview } from "@/lib/inventory-intelligence";
import styles from "./inventory-enrichment.module.css";

function Photo({ id, name }: { id: string; name: string }) {
  const [photo, setPhoto] = useState("");
  const [error, setError] = useState("");
  useEffect(() => {
    const controller = new AbortController(); let url = "";
    void suggestionPhoto(id, controller.signal).then(blob => {
      if (controller.signal.aborted) return;
      url = URL.createObjectURL(blob); setPhoto(url);
    }).catch(() => { if (!controller.signal.aborted) setError("Photo unavailable. Refresh to try again."); });
    return () => { controller.abort(); if (url) URL.revokeObjectURL(url); };
  }, [id]);
  return <div className={styles.photo}>{photo
    // Private, normalized blob returned only after an authenticated inventory check.
    // eslint-disable-next-line @next/next/no-img-element
    ? <img src={photo} alt={`Suggested product photo for ${name}`} />
    : <span role="status">{error || "Loading photo..."}</span>}</div>;
}

export function InventoryEnrichmentClient() {
  const { accountId, loading: sessionLoading, error: sessionError } = useApiSession();
  const [data, setData] = useState<EnrichmentReview | null>(null);
  const [offset, setOffset] = useState(0);
  const [kind, setKind] = useState("all");
  const [selected, setSelected] = useState<string[]>([]);
  const [loading, setLoading] = useState(true);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const generation = useRef(0);
  const load = useCallback(async () => {
    if (!accountId) return;
    const current = ++generation.current;
    setLoading(true); setError("");
    try {
      const next = await intelligenceRequest<EnrichmentReview>(`?offset=${offset}&kind=${kind}`);
      if (generation.current === current) { setData(next); setSelected([]); }
    } catch (reason) {
      if (generation.current === current) setError(reason instanceof ApiError && reason.status === 503
        ? "AI Inventory Enrichment is not enabled yet. Your existing inventory is unchanged."
        : userFacingError(reason, "Suggestions could not be loaded."));
    } finally { if (generation.current === current) setLoading(false); }
  }, [accountId, offset, kind]);
  useEffect(() => {
    void load();
    return () => {
      // Invalidate pending requests; this ref is a generation counter, not a DOM node.
      // eslint-disable-next-line react-hooks/exhaustive-deps
      generation.current++;
    };
  }, [load]);
  async function decide(ids: string[], decision: "approve" | "reject" | "retry") {
    if (busy || !data?.can_edit || !ids.length) return;
    setBusy(true); setError(""); setNotice("");
    const current = generation.current;
    try {
      const receipt = await intelligenceRequest<{ results: { status: string }[] }>("/decisions", { method: "POST", body: { ids, decision } });
      if (generation.current !== current) return;
      const wanted = decision === "approve" ? "approved" : decision === "reject" ? "rejected" : "queued";
      const changed = receipt.results.filter(row => row.status === wanted).length;
      setNotice(`${changed} suggestion${changed === 1 ? "" : "s"} ${wanted}.${changed < ids.length ? " Changed items were skipped. Review their latest details." : ""}`);
      if (offset) setOffset(0); else await load();
    } catch (reason) { if (generation.current === current) setError(userFacingError(reason, "Your selection could not be saved. Refresh and try again.")); }
    finally { if (generation.current === current || generation.current === current + 1) setBusy(false); }
  }
  async function saveSettings(images: boolean, zone: string) {
    setBusy(true); setError("");
    try {
      await intelligenceRequest("/settings", { method: "PUT", body: { images_enabled: images, timezone: zone } });
      await load(); setNotice("Schedule saved. Existing item photos are unchanged.");
    } catch (reason) { setError(userFacingError(reason, "The schedule could not be saved.")); }
    finally { setBusy(false); }
  }
  const ready = data?.items.filter(row => row.status === "ready") ?? [];
  return <main className={styles.page}>
    <Link href="/review" className="workspace-muted">Back to review</Link>
    <header className={styles.header}><div><h1>AI Inventory Enrichment</h1><p className="workspace-muted">Real product photos and item classifications, ready for your review.</p></div><button className="workspace-button" onClick={() => void load()} disabled={loading || busy || !accountId}>Refresh</button></header>
    <p className={styles.help}>New spreadsheet imports are checked overnight. Approve only the suggestions that match your exact item. Existing photos and stock alert settings stay as you set them.</p>
    {(error || sessionError) && <p role="alert">{error || sessionError}</p>}
    {notice && <p role="status">{notice}</p>}
    {data && <>
      <details className={styles.settings}><summary>Overnight photo settings</summary><p>Start at 2:00 AM ({data.settings.timezone}). Large imports and provider delays can take longer.</p>
        <label><input type="checkbox" checked={data.settings.images_enabled} disabled={busy || !data.can_edit} onChange={e => void saveSettings(e.target.checked, data.settings.timezone)} /> Suggest photos for new imports</label>
        <p>Only a product identifier is sent to the photo provider. No generated images.</p>
        {data.can_edit && <button className="workspace-button" disabled={busy} onClick={() => void saveSettings(data.settings.images_enabled, Intl.DateTimeFormat().resolvedOptions().timeZone)}>Use my time zone</button>}
      </details>
      <nav className={styles.toolbar} aria-label="Suggestion filters">
        <label>Show <select value={kind} disabled={busy} onChange={e => { setKind(e.target.value); setOffset(0); }}><option value="all">All suggestions</option><option value="image">Product photos</option><option value="classification">Classifications</option></select></label>
        {data.can_edit && <><label><input type="checkbox" checked={ready.length > 0 && ready.every(row => selected.includes(row.id))} disabled={!ready.length || busy || loading} onChange={e => setSelected(e.target.checked ? ready.map(row => row.id) : [])} /> Select ready on this page</label><button className="workspace-button" disabled={!selected.length || busy || loading} onClick={() => void decide(selected, "approve")}>Approve selected ({selected.length})</button><button className="workspace-button" disabled={!selected.length || busy || loading} onClick={() => void decide(selected, "reject")}>Reject selected</button></>}
      </nav>
      {!data.can_edit && <p className="workspace-muted">View only. An inventory editor can approve suggestions.</p>}
    </>}
    {loading || sessionLoading ? <p role="status">Loading suggestions...</p> : data && <>
      {!data.items.length && <section className={styles.empty}><h2>All caught up</h2><p>New imports will appear here. You can also change an item’s classification or upload a photo from its details.</p><Link className="workspace-button" href="/inventory">Open inventory</Link></section>}
      <div className={styles.grid}>{data.items.map(row => <article className={styles.card} key={row.id}>
        {row.kind === "image" && row.status === "ready" && row.has_preview && <Photo id={row.id} name={row.name} />}
        <div className={styles.body}><div className={styles.cardHeader}><small>{row.kind === "image" ? "Product photo" : "Classification"}</small>{row.status === "ready" && data.can_edit && <label><input type="checkbox" aria-label={`Select ${row.name} ${row.kind}`} checked={selected.includes(row.id)} disabled={busy} onChange={e => setSelected(current => e.target.checked ? [...current, row.id] : current.filter(id => id !== row.id))} /> Select</label>}</div>
          <h2>{row.name || "Unnamed item"}</h2>
          {row.kind === "classification" && row.result.role && <p className={styles.role}>{inventoryRoles[row.result.role]}</p>}
          {row.result.product_name && <p>{row.result.product_name}</p>}
          {row.result.confidence && <p className="workspace-muted">{row.result.confidence} confidence{row.result.match_basis ? ` · ${row.result.match_basis.replaceAll("_", " ")}` : ""}</p>}
          {row.status === "queued" && <p className="workspace-muted">Scheduled {new Date(row.due_at).toLocaleString()}</p>}
          {row.status === "processing" && <p role="status">Preparing suggestion...</p>}
          {row.result.reason && <p className="workspace-muted">{row.result.reason}</p>}
          {row.kind === "classification" && <p className="workspace-muted">Classification does not enable alerts. Set a minimum in Restock if needed.</p>}
          {row.result.source_url?.startsWith("https://") && <a href={row.result.source_url} target="_blank" rel="noopener noreferrer">View product source</a>}
          <div className={styles.actions}>
            {data.can_edit && row.status === "ready" && <><button className="workspace-button workspace-button-primary" disabled={busy} onClick={() => void decide([row.id], "approve")}>Approve</button><button className="workspace-button" disabled={busy} onClick={() => void decide([row.id], "reject")}>Reject</button></>}
            {data.can_edit && ["no_match", "failed"].includes(row.status) && <button className="workspace-button" disabled={busy} onClick={() => void decide([row.id], "retry")}>Retry</button>}
            <Link className="workspace-button" href={`/inventory?item=${encodeURIComponent(row.item_id)}`}>{data.can_edit ? row.kind === "image" ? "Upload my photo" : "Change classification" : "View item"}</Link>
          </div>
        </div>
      </article>)}</div>
      <div className={styles.toolbar}><button className="workspace-button" disabled={offset === 0 || busy} onClick={() => setOffset(Math.max(0, offset - 20))}>Previous</button><span>Page {Math.floor(offset / 20) + 1}</span><button className="workspace-button" disabled={data.next_offset === null || busy} onClick={() => setOffset(data.next_offset ?? offset)}>Next</button></div>
    </>}
  </main>;
}
