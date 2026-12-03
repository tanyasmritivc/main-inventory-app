"use client";

import {useEffect,useState} from "react";
import type {LabelStock} from "@/lib/label-design";
import {printersOnDevice,rememberPrinter,suggestMedia,type Media,type Printer,type SavedPrinter} from "@/lib/printer-media";
import {PrinterConnection} from "./printer-picker";
import styles from "./label-print-settings.module.css";

const sizes = [[50,28.13],[50,50],[62,29],[90,29],[100,62],[54,29],[25.4,88.9],[101.6,152.4],[210,297],[215.9,279.4]];
const dimensions = (paper:LabelStock) => paper.width+" × "+paper.height+" mm";
function mediaKey(printer:string,media:string) {return JSON.stringify([printer,media]);}

export function LabelPrintSettings({account,initialPaper,onChange}:{
  account:string;initialPaper:LabelStock;onChange:(paper:LabelStock|null)=>void;
}) {
  const [printers,setPrinters]=useState<SavedPrinter[]>([]);
  const [paper,setPaper]=useState(initialPaper);
  const [custom,setCustom]=useState(false);
  const [connecting,setConnecting]=useState(false);
  const [unit,setUnit]=useState("mm");
  const [width,setWidth]=useState(String(paper.width)), [height,setHeight]=useState(String(paper.height));
  const [fresh,setFresh]=useState("");
  const [confirm,setConfirm]=useState("");
  useEffect(()=>{setPrinters(printersOnDevice(account));},[account]);
  useEffect(()=>{
    if(!fresh)return;
    const timer=setTimeout(()=>setFresh(""),300000);
    return ()=>clearTimeout(timer);
  },[fresh]);
  const options=new Map<string,LabelStock>();
  for(const [width,height] of sizes) options.set(dimensions({width,height}),{width,height});
  const groups=printers.map(record=>{
    const suggestion=suggestMedia(record,record.printer.id===fresh,paper.width/paper.height);
    const stock=(s:Media):LabelStock=>({width:s.width,height:s.height,margins:s.margins,printer:record.printer.id,media:s.id});
    const ordered=[suggestion.size,...record.printer.sizes.filter(s=>s.id!==suggestion.size.id)];
    return <optgroup key={record.printer.id} label={record.printer.name}>{ordered.map(s=>{
      const key=mediaKey(record.printer.id,s.id);
      options.set(key,stock(s));
      return <option key={key} value={key}>{s.name} · {dimensions(s)}{s.id===suggestion.size.id?" · Suggested":""}</option>;
    })}</optgroup>;
  });
  function applyStock(next:LabelStock) {
    setPaper(next);setCustom(false);setConfirm("");setConnecting(false);onChange(next);
  }
  function connected(printer:Printer){
    const record={printer,last:printersOnDevice(account).find(r=>r.printer.id===printer.id)?.last};
    setPrinters(rememberPrinter(account,record));setFresh(printer.id);setConnecting(false);
    const {size,reason}=suggestMedia(record,true,paper.width/paper.height);
    if(reason==="Supported size"){setConfirm(printer.name);onChange(null);return;}
    applyStock({width:size.width,height:size.height,margins:size.margins,printer:printer.id,media:size.id});
  }
  function customSize(w:string,h:string,u:string){
    setWidth(w);setHeight(h);setUnit(u);
    const factor=u==="in"?25.4:1;
    const next={width:Number(w)*factor,height:Number(h)*factor};
    if([next.width,next.height].every(n=>n>=10 && n<=1000)){setPaper(next);onChange(next);}
    else onChange(null);
  }
  const supplied=paper.printer && paper.media ? mediaKey(paper.printer,paper.media) : dimensions(paper);
  const suppliedSize=options.get(supplied);
  const current=suppliedSize && (suppliedSize.width!==paper.width || suppliedSize.height!==paper.height) ? "saved-orientation" : supplied;
  const savedOption=!options.has(current);
  return <div className={styles.options}>
    <label>Label size<select className="product-input" value={confirm?"confirm":custom?"custom":current} onChange={e=>{
      const value=e.target.value;
      if(value==="connect"){setConnecting(true);return;}
      if(value==="custom"){setCustom(true);setConnecting(false);setConfirm("");customSize(String(paper.width),String(paper.height),"mm");return;}
      applyStock(options.get(value)??paper);
    }}>
      {confirm && <option value="confirm" disabled>Choose stock for {confirm}</option>}
      {savedOption && <option value={current}>{dimensions(paper)} · Saved size</option>}
      {groups}
      <optgroup label="Standard sizes">{sizes.map(([width,height])=>{
        const name=dimensions({width,height});return <option key={name} value={name}>{name}</option>;
      })}</optgroup>
      <option value="custom">Custom dimensions…</option>
      <option value="connect">Get sizes from a printer…</option>
    </select></label>
    {custom && <div className="label-dimensions">
      <label>Width ({unit})<input className="product-input" type="number" step="any" value={width} onChange={e=>customSize(e.target.value,height,unit)}/></label>
      <label>Height ({unit})<input className="product-input" type="number" step="any" value={height} onChange={e=>customSize(width,e.target.value,unit)}/></label>
      <label>Units<select className="product-input" value={unit} onChange={e=>{
        const next=e.target.value,factor=next==="in"?1/25.4:25.4;
        const convert=(v:string)=>v?String(Number((Number(v)*factor).toFixed(6))):"";
        customSize(convert(width),convert(height),next);
      }}><option value="mm">mm</option><option value="in">in</option></select></label>
    </div>}
    {custom && ![width,height].every(v=>Number(v)*(unit==="in"?25.4:1)>=10 && Number(v)*(unit==="in"?25.4:1)<=1000) && <small role="alert">Each side must be between 10 and 1000 mm.</small>}
    {!confirm && !connecting && !custom && paper.width!==paper.height && <button className="text-action" type="button" onClick={()=>{
      const m=paper.margins;
      applyStock({...paper,width:paper.height,height:paper.width,margins:m?[m[3],m[0],m[1],m[2]]:undefined});
    }}>Rotate label</button>}
    {paper.printer && !connecting && <button className="text-action" type="button" onClick={()=>setConnecting(true)}>Refresh printer sizes</button>}
    {connecting && <PrinterConnection onConnect={connected} onCancel={()=>setConnecting(false)}/>}
  </div>;
}
