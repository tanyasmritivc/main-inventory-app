"use client";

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
  const [editing, edit] = useState(false);
  const [name, setName] = useState("");
  const [prefError, setPrefError] = useState("");
  const [saving, setSaving] = useState(false);
  useEffect(() => {
    const controller = new AbortController();
    function load() {
      accountRequest<PrinterPreference>(account, prefPath, { signal: controller.signal })
        .then(r => { if (!controller.signal.aborted) { setPreferred(r.printer?.name ?? ""); setPrefError(""); } })
        .catch(() => { if (!controller.signal.aborted) setPrefError("Could not load the team printer. You can still choose one when printing."); });
    }
    load();
    window.addEventListener("focus", load);
    return () => {controller.abort(); window.removeEventListener("focus", load);};
  }, [account, prefPath]);
  async function save() {
    setSaving(true);
    try {
      const result = await accountRequest<PrinterPreference>(account, prefPath, { method: "PUT", body: { name: name.trim() } });
      setPreferred(result.printer?.name ?? ""); setPrefError(""); edit(false);
    } catch { setPrefError("Could not save the organization printer. Try again."); }
    finally { setSaving(false); }
  }
  return <section className="product-page label-studio-page">
    <PageHeader className="product-page-header"><h1>Print labels</h1></PageHeader>
    <div className="label-selection-heading">
      <span><Printer size={16} aria-hidden="true" /> Team printer · <strong>{preferred || "Choose at print time"}</strong></span>
      <button className="text-action" onClick={() => { setName(preferred); edit(!editing); }}>{editing ? "Cancel" : "Change"}</button>
    </div>
    {editing && <form className="label-toolbar" onSubmit={e => {e.preventDefault(); void save();}}>
      <label>Printer name<input className="product-input" value={name} onChange={e => setName(e.target.value)} maxLength={120} placeholder="Name shown in the print dialog" /></label>
      <button className="product-button" disabled={saving || !name.trim()}>Save for team</button>
    </form>}
    {prefError && <p role="status">{prefError}</p>}
    <label>Space<select className="product-input" value={spaceId} onChange={e => setSpace(e.target.value)}>
      <option value="">Choose a Space</option>
      {spaces.map(s => <option key={s.id} value={s.id}>{s.name}</option>)}
    </select></label>
    {space && <SpaceLabels key={space.id} account={account} space={space} preferred={preferred} />}
  </section>;
}

function SpaceLabels({ account, space, preferred }: { account: string; space: {id: string; name: string; inventory: string}; preferred: string }) {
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
      })));
    } catch { setError("Could not print these labels. Check access and try again."); }
    finally { setPrinting(false); }
  }
  return <>
    {error && <p role="alert">{error} <button onClick={() => reload(v => v+1)}>Reload</button></p>}
    {!items && !error && <p role="status">Loading items…</p>}
    {items && (items.length === 0 ? <p>This Space has no items to label.</p> : <>
      <div className="label-selection-heading"><span>{selection.size} of {items.length} selected</span>
        <button className="text-action" onClick={() => select(selection.size === items.length ? new Set() : new Set(items.map(i=>i.item_id)))}>{selection.size === items.length ? "Clear selection" : "Select entire Space"}</button></div>
      <div className="label-picker">{items.map(i => <label key={i.item_id} className="label-item-choice"><input type="checkbox" checked={selection.has(i.item_id)} onChange={e => {
        const next = new Set(selection); if(e.target.checked) next.add(i.item_id); else next.delete(i.item_id); select(next);
      }}/>{itemDisplayName(i)} {i.part_number && <small>{i.part_number}</small>}</label>)}</div>
      <p>{preferred ? "Select " + preferred + " in the print dialog, or choose another printer for this job." : "Choose your printer in the print dialog."}</p>
      <button className="product-button primary" disabled={!selection.size || printing} onClick={() => void print()}><Printer size={16}/>Print {selection.size || ""} {selection.size === 1 ? "label" : "labels"}</button>
    </>)}
  </>;
}
