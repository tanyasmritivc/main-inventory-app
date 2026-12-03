"use client";
/* eslint-disable @next/next/no-img-element */
import {LabelDesigner} from "./label-designer";
import {assigned,labelValues,readLibrary} from "@/lib/label-library";
import type {Library} from "@/lib/label-design";
import {useApiSession} from "@/lib/use-api-session";
import { LabelPrintSettings } from "./label-print-settings";
import type { LabelPaper } from "@/lib/item-label";
import { useEffect, useState } from "react";
import { Download, Printer, Share2 } from "lucide-react";
import type { InventoryItem } from "@/lib/api";
import type { PhotoContext } from "@/lib/item-photos";
import { itemLabel, labelDataUrl, labelImage, printLabels, saveLabel } from "@/lib/item-label";
import { userFacingError } from "@/lib/user-facing-error";

export function ItemQrLabel({ item, context }: { item: InventoryItem; context?: PhotoContext }) {
  const {accountId}=useApiSession();
  return <ItemLabelControls key={accountId} accountId={accountId} item={item} context={context}/>;
}

function ItemLabelControls({accountId,item,context}:{accountId?:string|null; item: InventoryItem; context?: PhotoContext}) {
  const [paper, setPaper] = useState<LabelPaper | null>("auto");
  const [library,setLibrary]=useState<Library|null>(null),[syncError,setSyncError]=useState(false),[revision,reload]=useState(0);
  useEffect(()=>{let live=true;setLibrary(null);setSyncError(false);
    if(accountId)readLibrary(accountId).then(v=>{if(live)setLibrary(v);}).catch(()=>{if(live)setSyncError(true);});
    return()=>{live=false;};
  },[accountId,revision]);
  const space=item.space_id??(context?.kind==="team"?context.spaceId:null);
  const [jobLayout,setJobLayout]=useState("");
  const layout=library?.templates.find(t=>t.id===jobLayout)?.layout ?? assigned(library,item.item_id,space)?.layout;
  const label = {...itemLabel(item,context),layout,values:labelValues(item)}, key=JSON.stringify(label);
  const [preview, setPreview] = useState(""), [error, setError] = useState(""), [busy, setBusy] = useState(false), [message, setMessage] = useState("");
  useEffect(() => { let active = true; setPreview(""); setError(""); labelImage(JSON.parse(key),paper).then(svg => { if (active) setPreview(labelDataUrl(svg)); }).catch(() => { if (active) setError("The label could not be prepared."); }); return () => { active = false; }; }, [key,paper]);
  async function run(action: () => Promise<void>) {
    setBusy(true); setError(""); setMessage("");
    try { await action(); } catch (e) { if (!(e instanceof DOMException && e.name === "AbortError")) setError(userFacingError(e, "The label action could not be completed.")); } finally { setBusy(false); }
  }
  return <section className="item-info-section"><h3>Item QR code</h3>
    {preview && <img className="item-qr-card" src={preview} alt={`Item label: ${item.name}, ${item.location}, quantity ${item.quantity}`} />}
    <p className="workspace-muted">Scan this code to quickly find this item in FindEZ</p>
      <LabelDesigner onUseForPrinting={(id, savedLayout) => {
        setJobLayout(id);
        if (paper) void run(() => printLabels([{...label, layout:savedLayout}],paper,accountId));
        else setError("Choose a valid paper size in Print settings.");
      }} paper={paper} account={accountId} data={label.data} values={label.values} active={jobLayout||assigned(library,item.item_id,space)?.id}
        targets={[{key:"item",label:"This item",ids:["item:"+item.item_id]},...(space?[{key:"space",label:"Entire Space",ids:["space:"+space]}]:[])]} onSync={(next, applied)=>{setLibrary(next);if(applied)setJobLayout("");}}/>
      {syncError&&<p role="alert">Could not load label templates. <button onClick={()=>reload(v=>v+1)}>Retry</button></p>}
      {accountId && <LabelPrintSettings account={accountId} layoutHeight={layout?.height} onChange={setPaper}/>}
    <div className="item-info-actions">
      <button type="button" disabled={busy || !preview} onClick={() => void run(async () => { if (navigator.share) await navigator.share({ title: item.name, url: label.data }); else { await navigator.clipboard.writeText(label.data); setMessage("Item link copied."); } })}><Share2 size={15} />Share item</button>
      <button type="button" disabled={busy || !library || !preview || !paper} onClick={() => paper && void run(()=>printLabels([label],paper,accountId))}><Printer size={15} />Print / PDF</button>
      <button type="button" disabled={busy || !library || !preview} onClick={() => void run(() => saveLabel(label,paper))}><Download size={15} />Save label</button>
    </div>{error && <p role="alert">{error}</p>}{message && <p role="status">{message}</p>}
  </section>;
}
