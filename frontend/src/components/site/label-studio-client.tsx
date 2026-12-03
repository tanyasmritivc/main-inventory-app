"use client";

import { LabelPrintSettings } from "./label-print-settings";
import type { LabelPaper } from "@/lib/item-label";
import {PrintTemplateChoice} from "./print-template-choice";
import {LabelDesigner} from "./label-designer";
import {assigned,labelValues,readLibrary} from "@/lib/label-library";
import {labelDataUrl,labelImage} from "@/lib/item-label";
import type {Library,Values,Layout} from "@/lib/label-design";
import { PageHeader } from "./app-theme-ui";
/* eslint-disable @next/next/no-img-element */


import { Fragment, useCallback, useEffect, useMemo, useRef, useState } from "react";
import { CheckSquare, Printer, Square } from "lucide-react";
import QRCode from "qrcode";
import { printLabels, saveLabel } from "@/lib/item-label";
import { inventoryHref } from "@/lib/inventory-selection";
import { InventoryItem, Space, getSpaces, itemDisplayDescription, itemDisplayName, searchItems } from "@/lib/api";
import { useApiSession } from "@/lib/use-api-session";

type LabelRecord = {
  id: string;
  title: string;
  subtitle: string;
  group: string;
  spaceId?:string|null; values:Values; layout?:Layout;
  data: string;
  details: string[];
};

export function LabelStudioClient({ initialItemId }: { initialItemId?: string }) {
  const session = useApiSession();
  return <LabelStudio key={session.accountId} {...session} initialItemId={initialItemId}/>;
}

function LabelStudio({token, accountId, initialItemId}: ReturnType<typeof useApiSession> & {initialItemId?:string}) {
  const search = useRef<HTMLInputElement>(null);
  const [paper, setPaper] = useState<LabelPaper | null>("auto");
  const [mode, setMode] = useState<"spaces" | "items">("items");
  const [spaces, setSpaces] = useState<Space[]>([]);
  const [items, setItems] = useState<InventoryItem[]>([]);
  const [selected, setSelected] = useState<Set<string>>(new Set());
  const [codes, setCodes] = useState<Record<string, string>>({});
  const [query, setQuery] = useState("");
  const [error, setError] = useState("");

  const [jobLayout,setJobLayout]=useState("");
  const [library,setLibrary]=useState<Library|null>(null);
  const [syncVersion,reloadLibrary]=useState(0);
  useEffect(()=>{let live=true;setLibrary(null);
    if(accountId)readLibrary(accountId).then(value=>{if(live)setLibrary(value);}).catch(()=>{if(live)setError("Could not load label templates.");});
    return ()=>{live=false;};
  },[accountId,syncVersion]);
  useEffect(() => {
    if (!token) return;
    Promise.all([getSpaces({ token }), searchItems({ token, query: "" })])
      .then(([spaceRows, inventory]) => {
        setSpaces(spaceRows);
        setItems(inventory.items ?? []);
        if (initialItemId && inventory.items?.some((item) => item.item_id === initialItemId)) {
          setSelected(new Set([initialItemId]));
        }
      })
      .catch(() => setError("Labels could not be loaded. Try refreshing this page."));
  }, [initialItemId, token]);

  const labels = useMemo<LabelRecord[]>(() => {
    if (mode === "spaces") {
      return spaces.map((space) => {
        const rows = items.filter(
          (item) => item.location.trim().toLowerCase() === space.name.trim().toLowerCase(),
        );
        const categoryCounts = new Map<string, number>();
        rows.forEach((item) => {
          const category = item.category || "Other";
          categoryCounts.set(category, (categoryCounts.get(category) ?? 0) + 1);
        });
        return {
          id: space.id, spaceId:space.id, values:{name:space.name,space:space.name,quantity:String(rows.length)},
          title: space.name,
          subtitle: `${rows.length} item${rows.length === 1 ? "" : "s"}`,
          group: "Spaces",
          data: `https://findez.ai${inventoryHref(`/inventory?space=${encodeURIComponent(space.name)}`)}`,
          details: [...categoryCounts.entries()]
            .sort((a, b) => b[1] - a[1])
            .slice(0, 6)
            .map(([name, count]) => `${name} · ${count}`),
        };
      });
    }

    return items.map((item) => ({
      id: item.item_id, spaceId:item.space_id??spaces.find(s=>s.name===item.location)?.id, values:labelValues(item),
      title: itemDisplayName(item),
      subtitle: [itemDisplayDescription(item), item.brand].filter(Boolean).join(" · ") || item.category,
      group: item.location?.trim() || "Unsorted",
      data: `https://findez.ai${inventoryHref(`/inventory?item=${encodeURIComponent(item.item_id)}`)}`,
      details: [
        item.location,
        `Quantity ${item.quantity}`,
        item.barcode ? `Barcode ${item.barcode}` : "",
      ].filter(Boolean),
    })).sort((a, b) => a.group.localeCompare(b.group) || a.title.localeCompare(b.title));
  }, [items, mode, spaces]);

  const filtered = useMemo(() => {
    const normalizedQuery = query.trim().toLowerCase();
    return labels.filter((label) =>
      `${label.title} ${label.subtitle} ${label.details.join(" ")}`
        .toLowerCase()
        .includes(normalizedQuery),
    );
  }, [labels, query]);

  const chosen = useMemo(
    () => labels.filter((label) => selected.has(label.id)).map(label=>({...label,layout:(library?.templates.find(t=>t.id===jobLayout)??assigned(library,mode==="items"?label.id:null,label.spaceId))?.layout})),
    [labels, selected,library,mode,jobLayout],
  );

  const generateCodes = useCallback(async (rows: LabelRecord[]) => {
    const next: Record<string, string> = {};
    await Promise.all(rows.map(async (row) => {
      next[row.id] = await QRCode.toDataURL(row.data, {
        width: 360,
        margin: 1,
        color: { dark: "#050505", light: "#ffffff" },
      });
    }));
    setCodes((current) => ({ ...current, ...next }));
  }, []);

  useEffect(() => {
    const missing = chosen.filter((label) => !codes[label.id]);
    if (missing.length === 0) return;
    const frame = requestAnimationFrame(() => void generateCodes(missing));
    return () => cancelAnimationFrame(frame);
  }, [chosen, codes, generateCodes]);

  async function print(rows: LabelRecord[]) {
    if (!paper || !rows.length) return;
    setError("");
    try { await printLabels(rows,paper,accountId); }
    catch { setError("The labels could not be printed. Please try again."); }
  }

  function toggle(id: string) {
    setSelected((current) => {
      const next = new Set(current);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  }

  function switchMode(value: "spaces" | "items") {
    setMode(value);
    setSelected(new Set());
    setCodes({});
    setQuery("");
  }

  return (
    <section className="product-page label-studio-page">
      <PageHeader className="product-page-header">
        <h1>Labels</h1>
        <div className="product-actions">
          {chosen.length === 1 && <button disabled={!library} className="product-button" onClick={() => { setError(""); void saveLabel(chosen[0]).catch(() => setError("The label could not be saved. Please try again.")); }}>Save label</button>}
          {selected.size > 0 && <button className="product-button" onClick={() => setSelected(new Set())}>Clear</button>}
          <button
            className="product-button primary"
            disabled={chosen.length === 0 || !library || !paper}
            onClick={() => void print(chosen)}
          >
            <Printer size={14} /> Print / PDF{chosen.length > 0 ? ` ${chosen.length}` : ""}
          </button>
        </div>
      </PageHeader>

      {accountId && <LabelPrintSettings account={accountId} layoutHeight={chosen[0]?.layout?.height ?? library?.templates.find(t => t.id === jobLayout)?.layout.height} onChange={setPaper}/>}
      <div style={{display:"flex",alignItems:"end",gap:10,flexWrap:"wrap"}}>
        <PrintTemplateChoice library={library} value={jobLayout} onChange={setJobLayout} assignedNames={new Set(chosen.map(r=>assigned(library,mode==="items"?r.id:null,r.spaceId)?.name??"Standard layout"))}/>
        <LabelDesigner onUseForPrinting={(id, layout) => {
          setJobLayout(id);
          if (!chosen.length) requestAnimationFrame(() => search.current?.focus());
          else if (paper) void print(chosen.map(row => ({...row, layout})));
          else setError("Choose a valid paper size in Print settings.");
        }} samples={()=>chosen.length?chosen:labels} paper={paper} active={jobLayout||assigned(library,mode==="items"?chosen[0]?.id:null,chosen[0]?.spaceId)?.id} account={accountId} values={chosen[0]?.values??labels[0]?.values??{name:"Item name"}} data={chosen[0]?.data??labels[0]?.data??"https://findez.ai"}
        targets={chosen.length?[{key:"selected",label:`Selected ${mode} (${chosen.length})`,ids:chosen.map(r=>(mode==="items"?"item:":"space:")+r.id)},
          ...(mode==="items"&&chosen[0]?.spaceId && chosen.every(v=>v.spaceId===chosen[0].spaceId)?[{key:"space",label:chosen[0].group+" · entire Space",ids:["space:"+chosen[0].spaceId]}]:[])]:[]}
        onSync={(next,applied)=>{setLibrary(next);if(applied)setJobLayout("");}}/></div>
      {error==="Could not load label templates."&&<button onClick={()=>{setError("");reloadLibrary(v=>v+1);}}>Reload templates</button>}
      {error && <div className="product-notice error">{error}</div>}

      <div className="label-toolbar">
        <div className="product-tabs">
          <button className={mode === "spaces" ? "is-active" : ""} onClick={() => switchMode("spaces")}>Spaces</button>
          <button className={mode === "items" ? "is-active" : ""} onClick={() => switchMode("items")}>Items</button>
        </div>
        <input ref={search}
          className="product-input"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          placeholder={`Search ${mode}`}
          aria-label={`Search ${mode}`}
        />
      </div>

      <div className="label-selection-heading">
        <span>{selected.size} selected</span>
        <button className="text-action" onClick={() => setSelected(new Set(filtered.map((label) => label.id)))} disabled={filtered.length === 0}>Select all</button>
      </div>
      <div className={`labels-workspace ${chosen.length > 0 ? "has-preview" : ""}`}>
        <div className="label-picker">
          {filtered.map((label, index) => (
            <Fragment key={label.id}>
              {mode === "items" && (index === 0 || filtered[index - 1].group !== label.group) && <div className="label-group-heading">{label.group}</div>}
              <button className={selected.has(label.id) ? "is-selected" : ""} onClick={() => toggle(label.id)}>
                {selected.has(label.id) ? <CheckSquare size={17} /> : <Square size={17} />}
                <span><strong>{label.title}</strong><small>{label.subtitle}</small></span>
              </button>
            </Fragment>
          ))}
          {filtered.length === 0 && <div className="bare-empty"><strong>No {mode}</strong></div>}
        </div>

        {chosen.length > 0 && <div className="print-label-sheet">
          {chosen.map((label) => (
            (label.layout || (typeof paper==="object" && paper?.printer)) ? <TemplatePreview paper={paper} key={label.id} label={label}/> : <article className="print-label" key={label.id}>
              {codes[label.id] ? <img src={codes[label.id]} alt={`QR code for ${label.title}`} /> : <span className="qr-placeholder" />}
              <div><h2>{label.title}</h2><p>{label.subtitle}</p><ul>{label.details.map((detail) => <li key={detail}>{detail}</li>)}</ul><footer><strong>FindEZ</strong><span>Scan to open</span></footer></div>
            </article>
          ))}
        </div>}
      </div>
    </section>
  );
}

function TemplatePreview({label,paper}:{label:LabelRecord;paper:LabelPaper|null}){
  const [src,setSrc]=useState("");
  useEffect(()=>{let live=true;setSrc("");labelImage(label,paper).then(svg=>{if(live)setSrc(labelDataUrl(svg));}).catch(()=>{if(live)setSrc("");});return()=>{live=false;};},[label,paper]);
  return <article className="print-label">{src && <img style={{width:"100%",height:"auto"}} src={src} alt={label.title+" label"}/>}</article>;
}
