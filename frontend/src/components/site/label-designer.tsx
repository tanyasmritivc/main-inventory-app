"use client";
import {useEffect,useRef,useState} from "react";
import {createPortal} from "react-dom";
import {LabelPrintSettings} from "./label-print-settings";
import {Check,Tag,X,Plus,Copy,LockKeyhole,Trash2,Undo2,Redo2,Printer,AlignCenterHorizontal,AlignCenterVertical} from "lucide-react";
import styles from "./label-designer.module.css";
import QRCode from "qrcode";
import {createDesigner,type Library,type Layout,type LabelStock,type Target,type Values} from "@/lib/label-design";
import {readLibrary} from "@/lib/label-library";



type PreviewItem = {values:Values;data:string};
async function previewItem(item:PreviewItem){
  const svg=await QRCode.toString(item.data,{type:"svg",margin:4,errorCorrectionLevel:"M"});
  return {values:item.values,qr:{viewBox:svg.match(/viewBox="([^"]+)"/)![1],body:svg.replace(/^[\s\S]*?<svg[^>]*>/,"").replace(/<\/svg>\s*$/,"")}};
}

export function LabelDesigner({samples,account,targets,values,data,active,onSync,onUseForPrinting}:{
  onUseForPrinting?:(id:string,layout:Layout)=>void; samples?:()=>PreviewItem[];account?:string|null;targets:Target[];values:Values;data:string;active?:string;onSync?:(lib:Library,applied:boolean)=>void;
}){
  const [open,setOpen]=useState(false);
  const [stockControl,setStockControl]=useState<{node:HTMLElement;paper:LabelStock;version:number}|null>(null);
  const [savedTemplate,setSavedTemplate]=useState<{id:string;paper?:LabelStock}|null>(null);
  const [attempt,retry]=useState(0);
  const [error,setError]=useState("");
  const [loading,setLoading]=useState(false);
  const dialog=useRef<HTMLDialogElement>(null);
  const container=useRef<HTMLDivElement>(null);
  const icons=useRef<HTMLDivElement>(null);
  const editor=useRef<ReturnType<typeof createDesigner>|null>(null);
  const config=useRef({account,targets,values,data,active,onSync,onUseForPrinting,samples});
  function show(){config.current={account,targets,values,data,active,onSync,onUseForPrinting,samples};setError("");setLoading(true);setOpen(true);}
  function close(){if(!editor.current?.busy() && (!editor.current?.dirty() || window.confirm("Discard unsaved changes?")))setOpen(false);}
  useEffect(()=>{
    if(!open || !container.current || !dialog.current)return;
    const modal=dialog.current;
    if(!modal.open)modal.showModal();
    const mount=document.createElement("div");container.current.replaceChildren(mount);
    const stockSlot=document.createElement("div");stockSlot.slot="stock";mount.append(stockSlot);
    let version=0;
    const current=config.current;let live=true;
    setError("");setLoading(true);
    const items=current.samples?.()??[];
    const sampleAt=(index:number)=>previewItem(items[index]??current);
    Promise.all([readLibrary(current.account),sampleAt(0)]).then(([library,first])=>{
      if(!live)return;
      editor.current=createDesigner(mount,{...current,...first,sampleCount:items.length||1,sampleAt,
        onUseForPrinting:current.onUseForPrinting ? (id,layout)=>{if(live){setSavedTemplate({id,paper:layout.paper});setOpen(false);current.onUseForPrinting?.(id,layout);}} : undefined,
        onLoadStock:paper=>{if(live)setStockControl({node:stockSlot,paper,version:++version});},
        library},async change=>{
        const next=await readLibrary(current.account,change);
        if(live)current.onSync?.(next,change.action==="apply");
        return next;
      });
      for(const icon of icons.current?.querySelectorAll<SVGElement>("svg[data-control]")??[]){
        mount.shadowRoot?.getElementById(icon.dataset.control!)?.prepend(icon.cloneNode(true));
      }
    }).catch(()=>{if(live)setError("Could not load your templates.");}).finally(()=>{if(live)setLoading(false);});
    return ()=>{live=false;setStockControl(null);editor.current?.dispose();editor.current=null;};
  },[open,attempt,account]);
  return <><button type="button" className="product-button" onClick={show}>Label template maker</button>
    <span role="status" aria-live="polite">{savedTemplate && savedTemplate.id===active && <span className={styles.saved}><Check size={16} aria-hidden="true"/><span>Saved</span>{savedTemplate.paper && <span>· {savedTemplate.paper.width} × {savedTemplate.paper.height} mm</span>}</span>}</span>
    {open && <dialog ref={dialog} aria-label="Label template maker" onCancel={e=>{e.preventDefault();close();}}
      className={styles.dialog}>
      <header className={styles.header}><span className={styles.tile}><Tag size={20} aria-hidden="true"/></span><h2>Label template maker</h2><button type="button" className={styles.close} aria-label="Close" onClick={close}><X size={19} aria-hidden="true"/></button></header>
      <div hidden ref={icons} aria-hidden="true">
        {Object.entries({new:Plus,copy:Copy,undo:Undo2,redo:Redo2,duplicate:Copy,lock:LockKeyhole,remove:Trash2,centerX:AlignCenterHorizontal,centerY:AlignCenterVertical,add:Plus,apply:Printer}).map(([control,Icon])=><Icon key={control} data-control={control} size={15} aria-hidden="true"/>)}
      </div>
      {stockControl && createPortal(<LabelPrintSettings key={stockControl.version} account={account??""} initialPaper={stockControl.paper} onChange={p=>editor.current?.setStock(p)}/>,stockControl.node)}
      {loading && <p className={styles.message} role="status">Loading templates…</p>}
      {error && <p className={styles.message} role="alert">{error} <button onClick={()=>retry(n=>n+1)}>Retry</button></p>}<div ref={container} className={styles.mount}/>
    </dialog>}</>;
}
