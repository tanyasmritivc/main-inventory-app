"use client";
import {useEffect,useRef,useState} from "react";
import QRCode from "qrcode";
import {createDesigner,type Library,type Target,type Values} from "@/lib/label-design";
import {readLibrary} from "@/lib/label-library";

import {printableArea,type LabelPaper} from "@/lib/item-label";

type PreviewItem = {values:Values;data:string};
async function previewItem(item:PreviewItem){
  const svg=await QRCode.toString(item.data,{type:"svg",margin:4,errorCorrectionLevel:"M"});
  return {values:item.values,qr:{viewBox:svg.match(/viewBox="([^"]+)"/)![1],body:svg.replace(/^[\s\S]*?<svg[^>]*>/,"").replace(/<\/svg>\s*$/,"")}};
}

export function LabelDesigner({samples,paper,account,targets,values,data,active,onSync}:{
  samples?:()=>PreviewItem[];paper?:LabelPaper|null;account?:string|null;targets:Target[];values:Values;data:string;active?:string;onSync?:(lib:Library,applied:boolean)=>void;
}){
  const [open,setOpen]=useState(false);
  const [attempt,retry]=useState(0);
  const [error,setError]=useState("");
  const [loading,setLoading]=useState(false);
  const dialog=useRef<HTMLDialogElement>(null);
  const container=useRef<HTMLDivElement>(null);
  const editor=useRef<ReturnType<typeof createDesigner>|null>(null);
  const config=useRef({account,targets,values,data,active,onSync,paper,samples});
  function show(){config.current={account,targets,values,data,active,onSync,paper,samples};setError("");setLoading(true);setOpen(true);}
  function close(){if(!editor.current?.busy() && (!editor.current?.dirty() || window.confirm("Discard unsaved changes?")))setOpen(false);}
  useEffect(()=>{
    if(!open || !container.current || !dialog.current)return;
    const modal=dialog.current;
    if(!modal.open)modal.showModal();
    const mount=document.createElement("div");container.current.replaceChildren(mount);
    const current=config.current;let live=true;
    setError("");setLoading(true);
    const items=current.samples?.()??[];
    const sampleAt=(index:number)=>previewItem(items[index]??current);
    Promise.all([readLibrary(current.account),sampleAt(0)]).then(([library,first])=>{
      if(!live)return;
      editor.current=createDesigner(mount,{...current,...first,sampleCount:items.length||1,sampleAt,
        previewArea:typeof current.paper==="object"&&current.paper&&!current.paper.printer?printableArea(current.paper):undefined,
        stock:typeof current.paper==="object"&&current.paper?.printer?printableArea(current.paper):undefined,library},async change=>{
        const next=await readLibrary(current.account,change);if(live)current.onSync?.(next,change.action==="apply");return next;
      });
    }).catch(()=>{if(live)setError("Could not load your templates.");}).finally(()=>{if(live)setLoading(false);});
    return ()=>{live=false;editor.current?.dispose();editor.current=null;};
  },[open,attempt,account]);
  return <><button type="button" className="product-button" onClick={show}>Label template maker</button>
    {open && <dialog ref={dialog} aria-label="Label template maker" onCancel={e=>{e.preventDefault();close();}}
      style={{position:"fixed",margin:"0 auto",inset:"min(7dvh, 54px) 0 auto",width:"min(660px,96vw)",maxHeight:"90dvh",overflow:"auto",background:"var(--background,Canvas)",color:"var(--foreground,CanvasText)",border:"1px solid #8888",borderRadius:14,padding:18}}>
      <header style={{display:"flex",justifyContent:"space-between",alignItems:"center",marginBottom:14}}><strong>Label template maker</strong><button type="button" className="text-action" onClick={close}>Close</button></header>
      {loading && <p role="status">Loading templates…</p>}
      {error && <p role="alert">{error} <button onClick={()=>retry(n=>n+1)}>Retry</button></p>}<div ref={container}/>
    </dialog>}</>;
}
