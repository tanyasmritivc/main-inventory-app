"use client";
import {useEffect,useRef,useState} from "react";
import {decodePrinter,prefix} from "@/lib/printer-media";

export default function PrinterSetupReturn(){
  const input=useRef("");
  const [message,setMessage]=useState("Reading printer settings…");
  const [copy,setCopy]=useState("");
  const [manual,setManual]=useState(false);
  useEffect(()=>{
    if(location.hash){input.current=location.hash.slice(1);history.replaceState(null,"",location.pathname);}
    const parts=/^([a-f0-9]{32})\.([A-Za-z0-9+/=]+)$/.exec(input.current);
    if(!parts){setMessage("Start in Print labels and choose Connect printer.");return;}
    try{
      const printer=decodePrinter(parts[2]);setCopy(prefix+parts[2]);
      setMessage("Return to Print labels. If the printer is missing, copy its settings and choose Paste printer settings there.");
      if(typeof BroadcastChannel==="undefined")return;
      const channel=new BroadcastChannel("findez-printer-"+parts[1]);
      channel.onmessage=e=>{if(e.data?.type==="received"){setMessage(printer.name+" is ready. Return to your label editor.");setCopy("");}};
      channel.postMessage({type:"profile",printer});
      return ()=>channel.close();
    }catch{setMessage("These settings could not be read. Choose your printer again in Print Setup.");}
  },[]);
  return <main style={{maxWidth:560,margin:"12vh auto",padding:24}}><h1>Printer setup</h1><p role="status">{message}</p>
    {copy && <button className="product-button" onClick={async()=>{try{await navigator.clipboard.writeText(copy);setMessage("Copied. Return to Print labels and choose Paste printer settings.");}catch{setManual(true);}}}>Copy printer settings</button>}
    {manual && copy && <textarea aria-label="Printer settings to copy" value={copy} readOnly onFocus={e=>e.target.select()}/>}</main>;
}
