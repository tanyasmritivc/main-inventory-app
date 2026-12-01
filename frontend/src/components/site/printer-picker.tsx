"use client";

import {useEffect, useRef, useState} from "react";
import {decodePrinter, prefix, printersOnDevice, readPrinter, rememberPrinter, suggestMedia, type Printer, type SavedPrinter} from "@/lib/printer-media";
import type {LabelPaper} from "@/lib/item-label";

function browser() {
  const ua = navigator.userAgent;
  if (/Edg\//.test(ua)) return "edge";
  if (/Firefox\//.test(ua)) return "firefox";
  if (/Chrome\//.test(ua)) return "chrome";
  if (/Safari\//.test(ua)) return "safari";
  return "other";
}
export type PrinterMode = "brother-ql820" | "roll" | "sheet" | "system";
export function PrinterPicker({onChange, onMode, ratio}:{onMode:(mode:PrinterMode)=>void; ratio:number; onChange:(paper:LabelPaper|null|undefined)=>void}) {
  const [printers,setPrinters]=useState<SavedPrinter[]>([]);
  const [selected,setSelected]=useState("");
  const [mode,setMode]=useState("");
  const [media,setMedia]=useState("");
  const [snapshot,setSnapshot]=useState({id:"",at:0});
  const fresh=snapshot.id;
  const [changingSize,setChangingSize]=useState(false);
  const [open,setOpen]=useState(false);
  const [paste,setPaste]=useState(false);
  const [status,setStatus]=useState("");
  const [link,setLink]=useState("");
  const [platform,setPlatform]=useState("");
  const accept=useRef<(p:Printer)=>void>(()=>{});
  useEffect(()=>{setPrinters(printersOnDevice()); setPlatform(navigator.userAgent);},[]);
  const record=printers.find(r=>r.printer.id===selected);
  const suggestion=record && suggestMedia(record, fresh===selected, ratio);
  const automatic=suggestion?.reason==="Supported size" ? undefined : suggestion?.size;
  const stock=record?.printer.sizes.find(s=>s.id===media) ?? automatic;
  const report=useRef(onChange);
  useEffect(()=>{report.current=onChange;},[onChange]);
  useEffect(()=>{
    if (!record) return;
    report.current(stock ? {width:stock.width,height:stock.height,margins:stock.margins,printer:record.printer.id,media:stock.id} : null);
  },[record,stock]);

  const currentChoice=useRef("");
  useEffect(()=>{currentChoice.current=selected===fresh ? stock?.id ?? "" : "";},[selected,fresh,stock]);
  useEffect(()=>{
    if (!fresh) return;
    const timer=window.setTimeout(()=>{
      const retained=currentChoice.current;
      if (retained) setMedia(retained);
      setSnapshot({id:"",at:0});
    },300000);
    return ()=>clearTimeout(timer);
  },[snapshot,fresh]);
  function select(id:string) {
    setMode("");
    setMedia("");setChangingSize(false);setSelected(id);
    if (!id) onChange(undefined);
  }
  function connect(p:Printer) {
    const last=printersOnDevice().find(r=>r.printer.id===p.id)?.last;
    const record={printer:p,last};
    setPrinters(rememberPrinter(record));setSnapshot({id:p.id,at:Date.now()});select(p.id);
    setOpen(false);setPaste(false);setStatus("");
  }
  useEffect(()=>{accept.current=connect;});
  useEffect(()=>{
    if(!open)return;
    const token=Array.from(crypto.getRandomValues(new Uint8Array(16)),x=>x.toString(16).padStart(2,"0")).join("");
    const origin=location.hostname === "www.findez.ai" ? "www" : "root";
    setLink("findez-print://connect/"+token+"/"+origin+"/"+browser());
    if(typeof BroadcastChannel==="undefined")return;
    const channel=new BroadcastChannel("findez-printer-"+token);
    channel.onmessage=e=>{
      if(e.data?.type!=="profile")return;
      try {const p=readPrinter(e.data.printer); channel.postMessage({type:"received"}); accept.current(p);}
      catch {setStatus("The printer settings could not be read.");}
    };
    return ()=>channel.close();
  },[open]);
  function importText(text:string){
    try{
      const input=text.trim();
      if(!input.startsWith(prefix))throw new Error();
      connect(decodePrinter(input.slice(prefix.length)));
    }catch{setStatus("Paste the settings copied by FindEZ Print Setup.");}
  }
  const mac=/Macintosh|Mac OS X/.test(platform) && !/iPhone|iPad|iPod/.test(platform) && !(typeof navigator!=="undefined" && navigator.maxTouchPoints>1);
  const windows=/Windows NT/.test(platform);
  const desktop=/Electron\//.test(platform);
  return <div className="printer-picker">
    <label>Printer<select className="product-input" value={selected ? "device:"+selected : mode} onChange={e=>{
      const value=e.target.value;
      setOpen(value==="connect");setStatus("");setPaste(false);
      if(value.startsWith("device:")){
        setPrinters(printersOnDevice());select(value.slice(7));return;
      }
      setSelected("");setChangingSize(false);setMedia("");setMode(value);
      if(value==="connect") onChange(null);
      else onMode(value as PrinterMode);
    }}>
      <option value="" disabled>Choose a printer</option>
      {printers.map(({printer})=><option key={printer.id} value={"device:"+printer.id}>{printer.name}</option>)}
      <option value="brother-ql820">Brother QL-820NWB</option>
      <option value="roll">Other label printer</option>
      <option value="sheet">Sheet printer</option>
      <option value="system">System print dialog</option>
      <option value="connect">Connect an installed printer…</option>
    </select></label>
    {selected && <button className="text-action" type="button" aria-expanded={open} onClick={()=>setOpen(!open)}>Refresh printer sizes</button>}
    {open && <div className="printer-connect">
      {mac && !desktop && link && <a className="text-action" href={link}>Choose printer on this Mac ↗</a>}
      <details><summary>Set up or import a printer</summary>
      {mac && <p><a download href="/print-setup-downloads/FindEZ-Print-Setup-mac.zip">Download Print Setup for Mac</a></p>}
      {windows && <p><a download href="/print-setup-downloads/FindEZ-Print-Setup-Windows.zip">Download Print Setup for Windows</a></p>}
      <small>Open Print Setup once to share your printer’s supported sizes with FindEZ.</small>
      <button type="button" className="text-action" onClick={async()=>{setPaste(true);try{const v=await navigator.clipboard.readText();if(v.trim().startsWith(prefix))importText(v);}catch{/* Use the paste field. */}}}>Paste printer settings</button>
      </details>
      {paste && <label>Settings from Print Setup<textarea className="product-input" onChange={e=>{if(e.target.value.trim())importText(e.target.value);}} /></label>}
      {status && <small role="alert">{status}</small>}
    </div>}
    {record && suggestion && <>
      <div className="printer-picker-row">
        <strong>{stock && stock.id!==suggestion.size.id ? "Selected" : "Recommended"} · {(stock ?? suggestion.size).width} × {(stock ?? suggestion.size).height} mm</strong>
        <button type="button" className="text-action" aria-expanded={changingSize} onClick={()=>setChangingSize(!changingSize)}>{changingSize ? "Hide sizes" : "Change size"}</button>
      </div>
      {!stock && <><small>Closest supported size to your label shape. Check that it matches the paper in your printer.</small>
        <button type="button" className="text-action" onClick={()=>setMedia(suggestion.size.id)}>Use {suggestion.size.width} × {suggestion.size.height} mm</button></>}
      {stock && <small>{stock.id===suggestion.size.id && suggestion.reason!=="Supported size" && suggestion.reason+". "}Choose {stock.width} × {stock.height} mm in the print dialog.</small>}
      {changingSize && <label>Paper or label size<select className="product-input" value={stock?.id ?? ""} onChange={e=>{setMedia(e.target.value);setChangingSize(false);}}>
        {!stock && <option disabled value="">Choose a supported size</option>}
        {[suggestion.size,...record.printer.sizes.filter(s=>s.id!==suggestion.size.id)].map(s=><option key={s.id} value={s.id}>{s.id===suggestion.size.id && "Recommended · "}{s.name} · {s.width} × {s.height} mm</option>)}
      </select></label>}
    </>}
  </div>;
}
