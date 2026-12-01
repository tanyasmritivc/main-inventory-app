"use client";

import { LabelPrintDialog } from "./label-print-dialog";
import type { LabelPaper } from "@/lib/item-label";
import { useEffect, useMemo, useRef, useState, type ReactNode } from "react";
import { Printer, Search, X } from "lucide-react";
import { accountRequest } from "@/lib/account-request";
import { itemDisplayName, type InventoryItem } from "@/lib/api";
import { labelDataUrl, labelImage, printLabels } from "@/lib/item-label";
import { PageHeader } from "./app-theme-ui";

import {PrintTemplateChoice} from "./print-template-choice";
import type {Library} from "@/lib/label-design";
import {LabelDesigner} from "./label-designer";
import {assigned,labelValues,readLibrary} from "@/lib/label-library";
import styles from "./organization-labels.module.css";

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
  const spaceControl = <label className={styles.space}>Space<select className="product-input" value={spaceId} onChange={e => setSpace(e.target.value)}>
      <option value="">Choose a Space</option>
      {spaces.map(s => <option key={s.id} value={s.id}>{s.name}</option>)}
    </select></label>;
  return <section className={`product-page label-studio-page ${styles.page}`}>
    <PageHeader className="product-page-header"><h1>Print labels</h1></PageHeader>
    <p className={styles.intro}>Select your items or design a label template.</p>
    {space ? <SpaceLabels key={space.id} account={account} space={space} preferred={preferred} spaceControl={spaceControl} /> : spaceControl}
  </section>;
}

function printable(row: InventoryItem, space: {name:string; inventory:string}, layout?: Library["templates"][number]["layout"]) {
    return {
      ...(layout ? {layout, values: labelValues(row, space.name)} : {}),
      title: itemDisplayName(row), subtitle: space.name, details: row.part_number ? [row.part_number] : [],
      data: "https://findez.ai/inventory?" + new URLSearchParams({item: row.item_id, inventory: space.inventory}),
    };
  }

function SpaceLabels({ account, space, preferred, spaceControl }: { spaceControl: ReactNode; account: string; space: {id: string; name: string; inventory: string}; preferred: string }) {
  const [choosingPrinter,setChoosingPrinter] = useState(false);
  const [paper, setPaper] = useState<LabelPaper | null>(null);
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
  const [query, setQuery] = useState("");
  const search = useRef<HTMLInputElement>(null);
  const index = useMemo(() => items?.map(item => ({
    item,
    text: [item.name, item.part_number, item.category, item.subcategory, item.brand, item.barcode, item.location, ...(item.tags ?? [])]
      .filter(Boolean).join(" ").toLowerCase(),
    part: (item.part_number ?? "").toLowerCase().replace(/[^a-z0-9]/g, ""),
  })) ?? [], [items]);
  const words = query.trim().toLowerCase().split(/\s+/).filter(Boolean);
  const matches = index.filter(({ text, part }) => words.every(word => {
    const compact = word.replace(/[^a-z0-9]/g, "");
    return text.includes(word) || (compact.length > 0 && part.includes(compact));
  }));
  const [library,setLibrary]=useState<Library|null>(null);
  const [jobLayout,setJobLayout]=useState("");
  const [templateError,setTemplateError]=useState(false);
  const [templateAttempt,retryTemplates]=useState(0);
  useEffect(()=>{
    let live=true;
    readLibrary(account).then(next=>{if(live){setLibrary(next);setTemplateError(false);}})
      .catch(()=>{if(live)setTemplateError(true);});
    return ()=>{live=false;};
  },[account,templateAttempt]);
  const scopedIds=selection.size?[...selection]:[null];
  const assignedNames=new Set(scopedIds.map(id=>assigned(library,id,space.id)?.name??"Standard layout"));
  const sample=items?.find(i=>selection.has(i.item_id))??items?.[0];
  const [showPreview, setShowPreview] = useState(false);
  const [art, setArt] = useState("");
  const [previewError, setPreviewError] = useState(false);
  const sampleTemplate = library?.templates.find(t => t.id === jobLayout) ?? assigned(library, sample?.item_id, space.id);

  useEffect(() => {
    let live = true;
    setArt("");
    setPreviewError(false);
    if (showPreview && sample && selection.size) {
      labelImage(printable(sample, {name:space.name, inventory:space.inventory}, sampleTemplate?.layout),paper)
        .then(svg => { if (live) setArt(labelDataUrl(svg)); })
        .catch(() => { if (live) setPreviewError(true); });
    }
    return () => { live = false; };
  }, [showPreview, sample, sampleTemplate, selection.size, space.name, space.inventory,paper]);

  async function print() {
    setPrinting(true); setError("");
    try {
      const fresh = await accountRequest<{items:InventoryItem[]}>(account,path,{method:"POST",body:{query:""}});
      if (!active.current) return;
      const rows = fresh.items.filter(i => i.space_id === space.id && selection.has(i.item_id));
      if (rows.length !== selection.size) { setItems(fresh.items.filter(i => i.space_id === space.id)); select(new Set(rows.map(i => i.item_id))); setError("This Space changed. Review your selection before printing."); return; }
      const library=await readLibrary(account);
      if(!active.current)return;
      const override=library.templates.find(t=>t.id===jobLayout);
      if(jobLayout&&!override){setError("This template is unavailable. Choose a layout and print again.");setLibrary(library);setJobLayout("");return;}
      await printLabels(rows.map(row=>{
        const template=override??assigned(library,row.item_id,space.id);
        return printable(row,space,template?.layout);
      }),paper!);
    } catch { setError("Could not print these labels. Check access and try again."); }
    finally { setPrinting(false); }
  }
  return <>
    {spaceControl}
    <LabelPrintDialog open={choosingPrinter} onClose={()=>setChoosingPrinter(false)} count={selection.size} onChooseItems={()=>search.current?.focus()}
      layoutHeight={sampleTemplate?.layout.height} paper={paper} onChange={setPaper} onPrint={()=>void print()}/>
    <div style={{display:"flex",alignItems:"end",gap:10,flexWrap:"wrap"}}>
      <PrintTemplateChoice library={library} value={jobLayout} onChange={setJobLayout} assignedNames={assignedNames}/>
      <LabelDesigner onUseForPrinting={id=>{setJobLayout(id);setChoosingPrinter(true);}} samples={()=>(items??[]).filter(i=>!selection.size||selection.has(i.item_id)).map(i=>({
          values:labelValues(i,space.name),data:printable(i,space).data
        }))} paper={paper} account={account} active={jobLayout||assigned(library,selection.size?sample?.item_id:null,space.id)?.id}
        onSync={(next,applied)=>{setLibrary(next);setTemplateError(false);if(applied)setJobLayout("");}}
        targets={[
          ...(selection.size?[{key:"items",label:`Selected items (${selection.size})`,ids:[...selection].map(id=>"item:"+id)}]:[]),
          {key:"space",label:space.name+" · entire Space",ids:["space:"+space.id]}
        ]}
        values={sample?labelValues(sample,space.name):{name:"Item name",space:space.name}}
        data={"https://findez.ai/inventory?"+new URLSearchParams({inventory:space.inventory,...(sample?{item:sample.item_id}:{space:space.name})})}/>
    </div>
    {!!selection.size && library && <details open={showPreview} onToggle={e => setShowPreview(e.currentTarget.open)}>
      <summary>Preview label{selection.size > 1 && sample ? " · " + itemDisplayName(sample) : ""}</summary>
      {showPreview && (art ? <img src={art} alt={"Print artwork for " + sample?.name} style={{display:"block",width:"auto",maxWidth:"100%",height:"auto",maxHeight:200,marginTop:8}}/> :
        <p role="status">{previewError ? "Could not load the label preview." : "Preparing preview…"}</p>)}
    </details>}
    {templateError&&<p role="alert">Could not load print layouts. <button onClick={()=>retryTemplates(n=>n+1)}>Retry</button></p>}
    {error && <p role="alert">{error} <button onClick={() => reload(v => v+1)}>Reload</button></p>}
    {!items && !error && <p role="status">Loading items…</p>}
    {items && (items.length === 0 ? <p>This Space has no items to label.</p> : <>
      {preferred && <p className={styles.printer}>Team printer · {preferred}</p>}
      <div className={`space-label-print-bar ${styles.toolbar}`} role="group" aria-label="Label selection and printing">
        <div className={styles.search}>
          <Search size={16} aria-hidden="true" />
          <input ref={search} type="search" aria-label="Search items in this Space"
            placeholder="Search by name or part number" value={query} onChange={e => setQuery(e.target.value)} />
          {query && <button type="button" aria-label="Clear search" onClick={() => {
            setQuery(""); search.current?.focus();
          }}><X size={15} aria-hidden="true" /></button>}
        </div>
        <span className={styles.count} aria-live="polite">{words.length > 0 && `${matches.length} found · `}{selection.size} of {items.length} selected</span>
        <button className="text-action" onClick={() => select(selection.size === items.length ? new Set() : new Set(items.map(i => i.item_id)))}>
          {selection.size === items.length ? "Clear selection" : "Select entire Space"}
        </button>
        <button className="product-button primary" disabled={!library || !selection.size || printing} onClick={() => setChoosingPrinter(true)}>
          <Printer size={16} />{printing ? "Preparing labels…" : "Print"}
        </button>
      </div>
      {words.length > 0 && matches.length === 0 && <p className={styles.noMatches}>No items match your search.</p>}
      <div className={styles.items}>{matches.map(({item: i}) => <label key={i.item_id} className={styles.item}><input type="checkbox" checked={selection.has(i.item_id)} onChange={e => {
        const next = new Set(selection); if(e.target.checked) next.add(i.item_id); else next.delete(i.item_id); select(next);
      }}/><span className={styles.identity}>{itemDisplayName(i)}</span>
        {i.part_number?.trim() && i.name && i.name !== itemDisplayName(i) && <span className={styles.description}>{i.name}</span>}
      </label>)}</div>
    </>)}
  </>;
}
