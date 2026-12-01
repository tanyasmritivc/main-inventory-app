"use client";
import { useState, type ReactNode } from "react";
import type { LabelPaper } from "@/lib/item-label";

import {PrinterPicker} from "./printer-picker";

const formats = [
  { id: "auto", name: "Use printer paper size" },
  { id: "sheet", name: "Full sheet · multiple labels" },
  { id: "roll50", name: "50 × 28.13 mm", width: 50, height: 28.13 },
  { id: "address", name: "1 × 3½ in", width: 25.4, height: 88.9 },
  { id: "shipping", name: "4 × 6 in", width: 101.6, height: 152.4 },
  { id: "custom", name: "Custom label size" },
];

export function LabelPrintSettings({ onChange, spaceControl, layoutHeight = 200 }: { layoutHeight?: number; spaceControl?: ReactNode; onChange: (paper: LabelPaper | null) => void }) {
  const [connected,setConnected] = useState(false);
  const [choice, choose] = useState("auto");
  const [unit, setUnit] = useState("mm");
  const [width, setWidth] = useState("50");
  const [height, setHeight] = useState("28.13");
  function report(id: string, w: string, h: string, units: string) {
    if (id === "auto" || id === "sheet") { onChange(id); return; }
    const preset = formats.find(f => f.id === id);
    const factor = units === "in" ? 25.4 : 1;
    const size = { width: preset?.width ?? Number(w) * factor, height: preset?.height ?? Number(h) * factor };
    onChange([size.width, size.height].every(n => n >= 10 && n <= 1000) ? size : null);
  }
  function changeUnit(next: string) {
    const convert = (value: string) => value ? String(Number((Number(value) * (next === "in" ? 1 / 25.4 : 25.4)).toFixed(6))) : "";
    const w = convert(width), h = convert(height);
    setUnit(next); setWidth(w); setHeight(h); report(choice, w, h, next);
  }
  return <fieldset className="label-print-settings" aria-label="Print settings">
    <PrinterPicker ratio={400 / layoutHeight} onChange={p=>{setConnected(p!==undefined);if(p!==undefined)onChange(p);else report(choice,width,height,unit);}} />
    {spaceControl}
    {!connected && <>
    <label>Paper or label size<select className="product-input" value={choice} onChange={e => {
      choose(e.target.value); report(e.target.value, width, height, unit);
    }}>{formats.map(f => <option key={f.id} value={f.id}>{f.name}</option>)}</select></label>
    {choice === "custom" && <div className="label-dimensions">
      <label>Units<select className="product-input" value={unit} onChange={e => changeUnit(e.target.value)}>
        <option value="mm">Millimeters</option><option value="in">Inches</option></select></label>
      <label>Width ({unit})<input className="product-input" type="number" step="any" value={width} onChange={e => {
        setWidth(e.target.value); report(choice, e.target.value, height, unit);
      }}/></label>
      <label>Height ({unit})<input className="product-input" type="number" step="any" value={height} onChange={e => {
        setHeight(e.target.value); report(choice, width, e.target.value, unit);
      }}/></label>
    </div>}
    <small>{choice === "custom" ? (unit === "mm" ? "Each side must be 10–1000 mm. " : "Each side must be 0.394–39.37 in. ") : ""}
      {choice === "auto" || choice === "sheet" ? "Connect your printer for a size recommendation, or choose paper in the print dialog." : "One label per page. Match the paper loaded in your printer."}</small></>}
  </fieldset>;
}
