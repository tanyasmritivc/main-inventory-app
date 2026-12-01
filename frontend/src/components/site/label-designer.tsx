"use client";
import {useEffect,useRef,useState} from "react";
import QRCode from "qrcode";
import {createDesigner,type Library,type Target,type Values} from "@/lib/label-design";
import {readLibrary} from "@/lib/label-library";

import {printableArea,type LabelPaper} from "@/lib/item-label";

export function LabelDesigner({paper,account,targets,values,data,active,onSync}:{
  paper?:LabelPaper|null;account?:string|null;targets:Target[];values:Values;data:string;active?:string;onSync?:(lib:Library,applied:boolean)=>void;
}){
  const [open,setOpen]=useState(false);
  const [attempt,retry]=useState(0);
  const [error,setError]=useState("");
  const [loading,setLoading]=useState(false);
  const dialog=useRef<HTMLDialogElement>(null);
  const container=useRef<HTMLDivElement>(null);
  const editor=useRef<ReturnType<typeof createDesigner>|null>(null);
  const config=useRef({account,targets,values,data,active,onSync,paper});
  function show(){config.current={account,targets,values,data,active,onSync,paper};setError("");setLoading(true);setOpen(true);}
  function close(){if(!editor.current?.busy() && (!editor.current?.dirty() || window.confirm("Discard unsaved changes?")))setOpen(false);}
  useEffect(()=>{
    if(!open || !container.current || !dialog.current)return;
    const modal=dialog.current;
    if(!modal.open)modal.showModal();
    const mount=document.createElement("div");container.current.replaceChildren(mount);
    const current=config.current;let live=true;
    setError("");setLoading(true);
    Promise.all([readLibrary(current.account),QRCode.toString(current.data,{type:"svg",margin:4,errorCorrectionLevel:"M"})]).then(([library,qr])=>{
      if(!live)return;
      editor.current=createDesigner(mount,{...current,stock:typeof current.paper==="object"&&current.paper?.printer?printableArea(current.paper):undefined,library,qr:{viewBox:qr.match(/viewBox="([^"]+)"/)![1],body:qr.replace(/^[\s\S]*?<svg[^>]*>/,"").replace(/<\/svg>\s*$/,"")}},async change=>{
        const next=await readLibrary(current.account,change);if(live)current.onSync?.(next,change.action==="apply");return next;
      });
    }).catch(()=>{if(live)setError("Could not load your templates.");}).finally(()=>{if(live)setLoading(false);});
    return ()=>{live=false;editor.current?.dispose();editor.current=null;};
  },[open,attempt,account]);
  return <><button type="button" className="product-button" onClick={show}>Label template maker</button>
    {open && <dialog ref={dialog} aria-label="Label template maker" onCancel={e=>{e.preventDefault();close();}}
      style={{position:"fixed",margin:"auto",inset:0,width:"min(820px,96vw)",maxHeight:"92dvh",overflow:"auto",background:"var(--background,Canvas)",color:"var(--foreground,CanvasText)",border:"1px solid #8888",borderRadius:14,padding:18}}>
      <header style={{display:"flex",justifyContent:"space-between",alignItems:"center",marginBottom:14}}><strong>Label template maker</strong><button type="button" className="text-action" onClick={close}>Close</button></header>
      {loading && <p role="status">Loading templates…</p>}
      {error && <p role="alert">{error} <button onClick={()=>retry(n=>n+1)}>Retry</button></p>}<div ref={container}/>
    </dialog>}</>;
}
