import QRCode from "qrcode";
import { inventoryHref } from "@/lib/inventory-selection";
import type { InventoryItem } from "@/lib/api";
import type { PhotoContext } from "@/lib/item-photos";

import {renderDesign,templateArea,templateStock,type LabelStock,type Layout,type Values} from "./label-design";

import {printersOnDevice, rememberPrinter, validMargins, type Margins} from "./printer-media";
export type SizedPaper = {width:number; height:number; margins?:Margins; printer?:string; media?:string};
export type LabelPaper = "auto" | "sheet" | "a4" | "letter" | SizedPaper;

export function printableArea(paper:SizedPaper) {
  const inset = Math.min(2, Math.min(paper.width, paper.height) * 0.04);
  const margins:Margins = validMargins(paper.margins,paper.width,paper.height) ? paper.margins : [inset,inset,inset,inset];
  const rawWidth = paper.width - margins[1] - margins[3];
  const rawHeight = paper.height - margins[0] - margins[2];
  // A rounding allowance avoids an extra feed at the end of a WebKit print job.
  const width = rawWidth - Math.min(1,rawWidth * 0.05);
  const height = rawHeight - Math.min(1,rawHeight * 0.05);
  return {width,height:height>width && !paper.margins ? Math.min(height,paper.height*.87) : height,margins};
}
export type PrintableLabel = { title: string; subtitle: string; details: string[]; data: string; layout?:Layout; values?:Values };
export function itemLabel(item: InventoryItem, context?: PhotoContext): PrintableLabel {
  const itemPath = `/inventory?item=${encodeURIComponent(item.item_id)}`;
  const path = context && context.kind !== "personal" ? itemPath : inventoryHref(itemPath);
  return { title: item.name, subtitle: item.location || "Unsorted", details: [`Qty: ${item.quantity}`], data: `https://findez.ai${path}` };
}
export function escapeLabel(value: string) {
  return value.replace(/[&<>"']/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]!);
}
function labelQr(label: PrintableLabel) {
  return QRCode.toString(label.data, { type: "svg", margin: 4, errorCorrectionLevel: "M" });
}

export class LabelStockMismatch extends Error {
  constructor(){super("These templates use different label sizes. Choose matching label sizes in the template maker, or print each size separately.");}
}

function templateArtwork(label:PrintableLabel, qr:string, stock:LabelStock, includeMargins:boolean) {
  const area=templateArea(stock);
  const content=renderLabel(label,qr,{width:area.width,height:area.height,useStock:true});
  if(!includeMargins)return content;
  const width=400, height=width*stock.height/stock.width;
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" viewBox="0 0 ${stock.width} ${stock.height}"><rect width="100%" height="100%" fill="white"/>${content.replace("<svg ",`<svg x="${area.margins[3]}" y="${area.margins[0]}" width="${area.width}" height="${area.height}" `)}</svg>`;
}
function renderLabel(label: PrintableLabel, qr: string, roll: boolean | { width: number; height: number; useStock?:boolean } = false): string {
  const viewBox = qr.match(/viewBox="([^"]+)"/)![1];
  const qrBody = qr.replace(/^[\s\S]*?<svg[^>]*>/, "").replace(/<\/svg>\s*$/, "");
  if(label.layout){
    const art=renderDesign(label.layout,label.values??{name:label.title,space:label.subtitle},{viewBox,body:qrBody},-1,typeof roll==="object" && "useStock" in roll ? 400*roll.height/roll.width : label.layout.height);
    if(!roll)return art;
    if(typeof roll==="object")return `<svg class="sized-label-art" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${roll.width} ${roll.height}">${art.replace(/width="400" height="[^"]+"/, 'width="100%" height="100%"')}</svg>`;
    return art.replace("<svg ", '<svg class="roll-label-art" ');
  }
  const measure = typeof CanvasRenderingContext2D !== "undefined" ? document.createElement("canvas").getContext("2d") : null;
  const lines = (value: string, size: number, weight: number) => {
    if (measure) measure.font = `${weight} ${size}px Arial`;
    const width = (text: string) => measure ? measure.measureText(text).width : text.length * size;
    const out: string[] = []; let line = "";
    for (const word of value.split(/\s+/)) {
      if (line && width(`${line} ${word}`) > 430) { out.push(line); line = ""; }
      for (const char of word) {
        if (width(line + char) > 430) { out.push(line); line = ""; }
        line += char;
      }
      line += " ";
    }
    if (line.trim()) out.push(line.trim());
    return out;
  };
  let y = 46;
  const text = (value: string, size: number, color: string, weight = 400) => lines(value, size, weight).map(line => {
    const result = `<text x="226" y="${y}" font-family="Arial, sans-serif" font-size="${size}" font-weight="${weight}" fill="${color}">${escapeLabel(line)}</text>`;
    y += size + 9; return result;
  }).join("");
  if (roll) {
    y = 30;
    const details = label.details.filter(detail => detail !== label.title && detail !== label.subtitle);
    const copy = text(label.title, 32, "#000", 600) + text(label.subtitle, 25, "#111") +
      details.map(detail => text(detail, 23, "#111")).join("") + text("FindEZ AI · findez.ai", 19, "#111");
    if (typeof roll === "object") {
      const { width, height } = roll;
      const stacked = width < height;
      const side = stacked ? Math.min(width, height * 0.60) : Math.min(height, width * 0.48);
      const gap = Math.min(1, Math.min(width, height) / 20);
      const x = stacked ? 0 : side + gap, top = stacked ? side + gap : 0;
      return `<svg class="sized-label-art" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${width} ${height}" role="img"><title>${escapeLabel(label.title)}</title><svg x="${stacked ? (width-side)/2 : 0}" y="${stacked ? 0 : (height-side)/2}" width="${side}" height="${side}" viewBox="${viewBox}">${qrBody}</svg><svg x="${x}" y="${top}" width="${width-x}" height="${height-top}" viewBox="225 0 433 ${y}" preserveAspectRatio="xMin${stacked ? "YMin" : "YMid"} meet">${copy}</svg></svg>`;
    }
    // Fit long descriptions independently so the QR always uses the full label height.
    return `<svg class="roll-label-art" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 440 132" role="img"><title>${escapeLabel(label.title)}</title><svg width="132" height="132" viewBox="${viewBox}">${qrBody}</svg><svg x="141" width="299" height="132" viewBox="225 0 433 ${y}" preserveAspectRatio="xMinYMid meet">${copy}</svg></svg>`;
  }
  const content = text(label.title, 24, "#111111", 600) + text(label.subtitle, 20, "#555555") + label.details.map(v => text(v, 18, "#666666")).join("");
  y += 12;
  const brand = text("FindEZ AI", 22, "#111111", 600) + text("findez.ai", 18, "#666666");
  const height = Math.max(240, y + 16);
  return `<svg xmlns="http://www.w3.org/2000/svg" width="680" height="${height}" viewBox="0 0 680 ${height}" role="img"><title>${escapeLabel(label.title)}</title><rect width="680" height="${height}" rx="20" fill="white"/><svg x="20" y="${(height - 184) / 2}" width="184" height="184" viewBox="${viewBox}">${qrBody}</svg>${content}${brand}</svg>`;
}
export async function labelImage(label: PrintableLabel, paper?:LabelPaper|null): Promise<string> {
  if(label.layout && (label.layout.paper || !paper || paper==="auto"))
    return templateArtwork(label,await labelQr(label),templateStock(label.layout),true);
  const stock=typeof paper==="object" && paper?.printer ? {...printableArea(paper),useStock:true} : false;
  return renderLabel(label, await labelQr(label),stock);
}
export function labelDataUrl(svg: string) { return `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`; }
export async function saveLabel(label: PrintableLabel,paper?:LabelPaper|null) {
  const svg = await labelImage(label,paper);
  const image = new Image(); image.src = labelDataUrl(svg); await image.decode();
  const canvas = document.createElement("canvas"); canvas.width = image.width * 3; canvas.height = image.height * 3;
  const ctx = canvas.getContext("2d"); if (!ctx) throw new Error("Could not prepare the label.");
  ctx.drawImage(image, 0, 0, canvas.width, canvas.height);
  const a = document.createElement("a"); a.href = canvas.toDataURL("image/png");
  a.download = `${label.title.replace(/[^a-z0-9]+/gi, "-").slice(0, 80) || "findez"}-label.png`; a.click();
}
export async function printLabels(labels: PrintableLabel[], paper: LabelPaper = "auto", account?: string | null) {
  if (!labels.length) return;
  // Older designs have a canvas shape but no paper record. The editor already
  // resolves that shape to physical stock, including before a template is resaved.
  const stocks=labels.flatMap(({layout}) => layout && (layout.paper || paper==="auto")
    ? [templateStock(layout)] : []);
  const stock=stocks[0];
  if(stock){
    const sameStock=(p:LabelStock)=>p.width===stock.width && p.height===stock.height &&
      templateArea(p).margins.every((m,i)=>m===templateArea(stock).margins[i]);
    if(stocks.some(p=>!sameStock(p)))throw new LabelStockMismatch();
    paper=stock;
  }
  const sized = typeof paper === "object" ? paper : null;
  if (sized && ![sized.width, sized.height].every(n => Number.isFinite(n) && n >= (sized.printer?1:10) && n <= (sized.printer?5000:1000))) {
    throw new Error("Enter valid label dimensions.");
  }
  const codes = await Promise.all(labels.map(labelQr));
  // Print the selected labels in the top-level document so Safari presents its
  // normal print sheet with the label artwork as the preview.
  const sheet = document.createElement("section");
  sheet.className = "findez-print-job";
  const sheetSize = paper === "a4" ? "210mm 297mm" : paper === "letter" ? "8.5in 11in" : undefined;
  sheet.dataset.paper = sheetSize ? "sheet" : typeof paper === "string" ? paper : "label";
  if(stock)sheet.dataset.exactStock="";
  else if(sized?.printer)sheet.dataset.driverPaper="";
  sheet.setAttribute("aria-label", "Selected item labels");
  // Unnamed page margins also apply when Safari changes paper inside an open print dialog.
  const margins = document.createElement("style");
  const autoTemplates = paper === "auto" && labels.some(label => label.layout);
  if (autoTemplates) sheet.dataset.templatePaper = "auto";
  const area = stock ? templateArea(stock) : sized && printableArea(sized);
  const cssMargins = area && (sized?.printer || stock ? area.margins.map(n=>n+"mm").join(" ") : area.margins[0]+"mm");
  margins.textContent = sized ? `@page { size: ${sized.width}mm ${sized.height}mm; margin: ${cssMargins}; }`
    : sheetSize ? `@page { size: ${sheetSize}; margin: 6mm 3mm; }`
    : autoTemplates ? "@page { margin: min(3%, 6mm) min(3%, 3mm); }" : "@page { margin: 6mm 3mm; }";
  sheet.append(margins);
  for (const [index, item] of labels.entries()) {
    const label = document.createElement("article");
    if (item.layout) label.dataset.template = "";
    if(stock && area){
      label.style.width=area.width+"mm";
      label.style.height=area.height+"mm";
      label.innerHTML=templateArtwork(item,codes[index],stock,false);
    } else if (sized && area) {
      // Leave clearance for browser rounding and honor a narrower native printable area.
      const {width,height}=area;
      label.style.width = `${width}mm`;
      const stock=sized.printer ? {width,height,useStock:true} : {width,height};
      label.innerHTML = renderLabel(item, codes[index], stock);
      if (height > width && !sized.printer) {
        // WebKit reserves feed-edge space on portrait stock. An explicit artwork
        // height keeps a forced page break from advancing a second blank label.
        label.querySelector("svg")!.style.height = `${sized.height * 0.87}mm`;
      }
    } else {
      label.innerHTML = renderLabel(item, codes[index]) + (paper === "auto" ? renderLabel(item, codes[index], true) : "");
    }
    sheet.append(label);
  }
  document.querySelector(".findez-print-job")?.remove();
  document.body.append(sheet);
  const cleanup = () => {
    sheet.remove();
    window.removeEventListener("afterprint", cleanup);
    window.clearTimeout(timer);
  };
  const timer = window.setTimeout(cleanup, 300000);
  window.addEventListener("afterprint", cleanup, { once: true });
  try {
    window.print();
    if(account && sized?.printer && sized.media){
      const record=printersOnDevice(account).find(r=>r.printer.id===sized.printer);
      if(record)rememberPrinter(account,{...record,last:sized.media});
    }
  } catch (error) {
    cleanup();
    throw error;
  }
}
