"use client";

import { useEffect, useState } from "react";
import type { LabelPaper } from "@/lib/item-label";
import styles from "./label-print-settings.module.css";
import { PrinterPicker, type PrinterMode } from "./printer-picker";

type Size = { id: string; name: string; width: number; height: number };
const commonSizes: Size[] = [
  { id: "roll50", name: "50 × 28.13 mm", width: 50, height: 28.13 },
  { id: "square50", name: "50 × 50 mm", width: 50, height: 50 },
  { id: "address", name: "1 × 3½ in", width: 25.4, height: 88.9 },
  { id: "shipping", name: "4 × 6 in", width: 101.6, height: 152.4 },
];

// Common die-cut stock in the current design orientation.
const dieCutStock = [
  { id: "dk1209", name: "Small address", short: 29, long: 62 },
  { id: "dk1201", name: "Standard address", short: 29, long: 90 },
  { id: "dk1202", name: "Shipping", short: 62, long: 100 },
  { id: "dk3235", name: "Small removable", short: 29, long: 54 },
];
const auto = { id: "auto", name: "Use printer paper size" };
const sheet = { id: "sheet", name: "Full sheet · printer default" };
const custom = { id: "custom", name: "Custom label size" };

export function LabelPrintSettings({ account, onChange, layoutHeight = 200 }: {
  account: string; layoutHeight?: number; onChange: (paper: LabelPaper | null) => void;
}) {
  const [mode, setMode] = useState<PrinterMode | null>("system");
  const [choice, choose] = useState("");
  const [unit, setUnit] = useState("mm");
  const [width, setWidth] = useState("50");
  const [height, setHeight] = useState("28.13");
  const ratio = 400 / layoutHeight;
  const usesRoll = mode === "roll";
  const sizes = [...commonSizes, ...dieCutStock.map(stock => {
    const width = ratio >= 1 ? stock.long : stock.short;
    const height = ratio >= 1 ? stock.short : stock.long;
    return { id: stock.id, width, height, name: `${width} × ${height} mm · ${stock.name}` };
  })];
  const distance = (size: Size) => Math.abs(Math.log(size.width / size.height / ratio));
  const ranked = [...sizes].sort((a, b) => distance(a) - distance(b));
  const options = usesRoll ? [...ranked, custom]
    : mode === "sheet" ? [sheet, {id:"a4", name:"A4 · 210 × 297 mm"}, {id:"letter", name:"US Letter · 8½ × 11 in"}]
    : [auto, sheet, ...commonSizes, custom];
  const id = choice || (usesRoll ? ranked[0].id : options[0].id);
  const preset = sizes.find(s => s.id === id);
  const factor = unit === "in" ? 25.4 : 1;
  const w = preset?.width ?? Number(width) * factor;
  const h = preset?.height ?? Number(height) * factor;

  useEffect(() => {
    if (!mode) return;
    if (id === "auto" || id === "sheet" || id === "a4" || id === "letter") onChange(id);
    else onChange([w, h].every(n => n >= 10 && n <= 1000) ? {width:w, height:h} : null);
  }, [mode, id, w, h, onChange]);

  function changeUnit(next: string) {
    const convert = (value: string) => value ? String(Number((Number(value) * (next === "in" ? 1 / 25.4 : 25.4)).toFixed(6))) : "";
    setWidth(convert(width)); setHeight(convert(height)); setUnit(next);
  }
  return <details className={styles.options}><summary>Print settings</summary>
    <fieldset className="label-print-settings" aria-label="Print settings">
    <PrinterPicker account={account} ratio={ratio} onMode={next => { choose(""); setMode(next); }}
      onChange={p => { setMode(null); onChange(p ?? null); }} />
    {mode && <>
      <label>Paper or label size<select className="product-input" value={id} onChange={e => choose(e.target.value)}>
        {options.map(o => <option key={o.id} value={o.id}>{usesRoll && o.id === ranked[0].id ? "Suggested · " : ""}{o.name}</option>)}
      </select></label>
      {id === "custom" && <div className="label-dimensions">
        <label>Units<select className="product-input" value={unit} onChange={e => changeUnit(e.target.value)}>
          <option value="mm">Millimeters</option><option value="in">Inches</option></select></label>
        <label>Width ({unit})<input className="product-input" type="number" step="any" value={width} onChange={e => setWidth(e.target.value)}/></label>
        <label>Height ({unit})<input className="product-input" type="number" step="any" value={height} onChange={e => setHeight(e.target.value)}/></label>
      </div>}
      <small>{id === "custom" && (unit === "mm" ? "Each side must be 10–1000 mm. " : "Each side must be 0.394–39.37 in. ")}
        {usesRoll ? "Match the dimensions on your roll, then confirm that size in the print dialog." : "Confirm your printer and paper in the print dialog."}</small>
    </>}
  </fieldset></details>;
}
