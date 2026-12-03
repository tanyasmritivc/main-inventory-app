"use client";

import {useEffect, useRef, useState} from "react";
import {decodePrinter, prefix, readPrinter, type Printer} from "@/lib/printer-media";

function browser() {
  const ua = navigator.userAgent;
  if (/Edg\//.test(ua)) return "edge";
  if (/Firefox\//.test(ua)) return "firefox";
  if (/Chrome\//.test(ua)) return "chrome";
  if (/Safari\//.test(ua)) return "safari";
  return "other";
}
export function PrinterConnection({onConnect,onCancel}:{onConnect:(p:Printer)=>void;onCancel:()=>void}) {
  const open=true;
  const [paste,setPaste]=useState(false);
  const [status,setStatus]=useState("");
  const [link,setLink]=useState("");
  const [platform,setPlatform]=useState("");
  const accept=useRef<(p:Printer)=>void>(()=>{});
  useEffect(()=>{setPlatform(navigator.userAgent);},[]);
  useEffect(()=>{accept.current=onConnect;},[onConnect]);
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
      onConnect(decodePrinter(input.slice(prefix.length)));
    }catch{setStatus("Paste the settings copied by FindEZ Print Setup.");}
  }
  const mac=/Macintosh|Mac OS X/.test(platform) && !/iPhone|iPad|iPod/.test(platform) && !(typeof navigator!=="undefined" && navigator.maxTouchPoints>1);
  const windows=/Windows NT/.test(platform);
  const desktop=/Electron\//.test(platform);
  return <div className="printer-connect">
      {mac && !desktop && link && <a className="text-action" href={link}>Choose printer on this Mac ↗</a>}
      <details><summary>Set up or import a printer</summary>
      {mac && <p><a download href="/print-setup-downloads/FindEZ-Print-Setup-mac.zip">Download Print Setup for Mac</a></p>}
      {windows && <p><a download href="/print-setup-downloads/FindEZ-Print-Setup-Windows.zip">Download Print Setup for Windows</a></p>}
      <small>Open Print Setup once to share your printer’s supported sizes with FindEZ.</small>
      <button type="button" className="text-action" onClick={async()=>{setPaste(true);try{const v=await navigator.clipboard.readText();if(v.trim().startsWith(prefix))importText(v);}catch{/* Use the paste field. */}}}>Paste printer settings</button>
      </details>
      {paste && <label>Settings from Print Setup<textarea className="product-input" onChange={e=>{if(e.target.value.trim())importText(e.target.value);}} /></label>}
      {status && <small role="alert">{status}</small>}
    <button className="text-action" type="button" onClick={onCancel}>Cancel setup</button>
  </div>;
}
