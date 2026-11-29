"use client";

import { LabelPrintSettings } from "./label-print-settings";
import type { LabelPaper } from "@/lib/item-label";
import { useEffect, useRef, useState } from "react";
import { Printer } from "lucide-react";
import { accountRequest } from "@/lib/account-request";
import { itemDisplayName, type InventoryItem } from "@/lib/api";
import { printLabels } from "@/lib/item-label";
import { PageHeader } from "./app-theme-ui";

type Group = { inventory_id: string; spaces?: { id: string; name: string }[] };
type PrinterPreference = { printer: { name: string } | null };

export function OrganizationLabels({ world, account, groups, initialSpace }: {
  world: string; account: string; groups: Group[]; initialSpace?: string;
}) {
  const spaces = groups.flatMap(g => (g.spaces || []).map(s => ({ ...s, inventory: g.inventory_id })));
  const [spaceId, setSpace] = useState(initialSpace ?? "");
  const space = spaces.find(s => s.id === spaceId);
  const prefPath = "/organizations/" + encodeURIComponent(world) + "/label-printer";
  const [preferred, setPreferred] = useState("");
  useEffect(() => {
    const controller = new AbortController();
    function load() {
      accountRequest<PrinterPreference>(account, prefPath, { signal: controller.signal })
        .then(r => { if (!controller.signal.aborted) { setPreferred(r.printer?.name ?? ""); } })
        .catch(() => { if (!controller.signal.aborted) setPreferred(""); });
    }
    load();
    window.addEventListener("focus", load);
    return () => {controller.abort(); window.removeEventListener("focus", load);};
  }, [account, prefPath]);
  return <section className="product-page label-studio-page">
    <PageHeader className="product-page-header"><h1>Print labels</h1></PageHeader>
    <p>Choose a Space and the items to label. Print opens your device’s printer dialog.</p>
    <label>Space<select className="product-input" value={spaceId} onChange={e => setSpace(e.target.value)}>
      <option value="">Choose a Space</option>
      {spaces.map(s => <option key={s.id} value={s.id}>{s.name}</option>)}
    </select></label>
    {space && <SpaceLabels key={space.id} account={account} space={space} preferred={preferred} />}
  </section>;
}

function SpaceLabels({ account, space, preferred }: { account: string; space: {id: string; name: string; inventory: string}; preferred: string }) {
  const [paper, setPaper] = useState<LabelPaper | null>("auto");
  const active = useRef(false);
  useEffect(() => {active.current=true; return () => {active.current=false;};}, []);
  const [items, setItems] = useState<InventoryItem[]>();
  const [selection, select] = useState<Set<string>>(new Set());
  const [error, setError] = useState("");
  const [printing, setPrinting] = useState(false);
  const [revision, reload] = useState(0);
  const path = "/inventories/" + encodeURIComponent(space.inventory) + "/search_items";
  useEffect(() => {
    const controller = new AbortController();
    setError(""); setItems(undefined); select(new Set());
    accountRequest<{items: InventoryItem[]}>(account, path, {method:"POST", body:{query:""}, signal:controller.signal})
      .then(r => { if(!controller.signal.aborted) setItems(r.items.filter(i => i.space_id === space.id)); })
      .catch(() => { if(!controller.signal.aborted) setError("Could not load this Space."); });
    return () => controller.abort();
  }, [account, path, space.id, revision]);
  async function print() {
    setPrinting(true); setError("");
    try {
      const fresh = await accountRequest<{items:InventoryItem[]}>(account,path,{method:"POST",body:{query:""}});
      if (!active.current) return;
      const rows = fresh.items.filter(i => i.space_id === space.id && selection.has(i.item_id));
      if (rows.length !== selection.size) { setItems(fresh.items.filter(i => i.space_id === space.id)); select(new Set(rows.map(i => i.item_id))); setError("This Space changed. Review your selection before printing."); return; }
      await printLabels(rows.map(row => ({
        title:itemDisplayName(row), subtitle:space.name, details:row.part_number ? [row.part_number] : [],
        data:"https://findez.ai/inventory?" + new URLSearchParams({item:row.item_id, inventory:space.inventory}),
      })), paper!);
    } catch { setError("Could not print these labels. Check access and try again."); }
    finally { setPrinting(false); }
  }
  return <>
    {error && <p role="alert">{error} <button onClick={() => reload(v => v+1)}>Reload</button></p>}
    {!items && !error && <p role="status">Loading items…</p>}
    {items && (items.length === 0 ? <p>This Space has no items to label.</p> : <>
      {preferred && <p>Team printer · {preferred}</p>}
      <LabelPrintSettings onChange={setPaper} />
      <div className="space-label-print-bar" role="group" aria-label="Label selection and printing">
        <span aria-live="polite">{selection.size} of {items.length} selected</span>
        <button className="text-action" onClick={() => select(selection.size === items.length ? new Set() : new Set(items.map(i => i.item_id)))}>
          {selection.size === items.length ? "Clear selection" : "Select entire Space"}
        </button>
        <button className="product-button primary" disabled={!selection.size || printing || !paper} onClick={() => void print()}>
          <Printer size={16} />{printing ? "Preparing labels…" : "Print"}
        </button>
      </div>
      <div className="label-picker">{items.map(i => <label key={i.item_id} className="label-item-choice"><input type="checkbox" checked={selection.has(i.item_id)} onChange={e => {
        const next = new Set(selection); if(e.target.checked) next.add(i.item_id); else next.delete(i.item_id); select(next);
      }}/>{itemDisplayName(i)} {i.part_number && <small>{i.part_number}</small>}</label>)}</div>
    </>)}
  </>;
}
