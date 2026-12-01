import QRCode from "qrcode";
import { inventoryHref } from "@/lib/inventory-selection";
import type { InventoryItem } from "@/lib/api";
import type { PhotoContext } from "@/lib/item-photos";

import {renderDesign,type Layout,type Values} from "./label-design";

export type LabelPaper = "auto" | "sheet" | { width: number; height: number };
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

function renderLabel(label: PrintableLabel, qr: string, roll: boolean | { width: number; height: number } = false): string {
  const viewBox = qr.match(/viewBox="([^"]+)"/)![1];
  const qrBody = qr.replace(/^[\s\S]*?<svg[^>]*>/, "").replace(/<\/svg>\s*$/, "");
  if(label.layout){
    const art=renderDesign(label.layout,label.values??{name:label.title,space:label.subtitle},{viewBox,body:qrBody});
    if(!roll)return art;
    if(typeof roll==="object")return `<svg class="sized-label-art" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${roll.width} ${roll.height}">${art.replace('width="400" height="'+label.layout.height+'"','width="100%" height="100%"')}</svg>`;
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
export async function labelImage(label: PrintableLabel): Promise<string> {
  return renderLabel(label, await labelQr(label));
}
export function labelDataUrl(svg: string) { return `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`; }
export async function saveLabel(label: PrintableLabel) {
  const svg = await labelImage(label);
  const image = new Image(); image.src = labelDataUrl(svg); await image.decode();
  const canvas = document.createElement("canvas"); canvas.width = image.width * 3; canvas.height = image.height * 3;
  const ctx = canvas.getContext("2d"); if (!ctx) throw new Error("Could not prepare the label.");
  ctx.drawImage(image, 0, 0, canvas.width, canvas.height);
  const a = document.createElement("a"); a.href = canvas.toDataURL("image/png");
  a.download = `${label.title.replace(/[^a-z0-9]+/gi, "-").slice(0, 80) || "findez"}-label.png`; a.click();
}
export async function printLabels(labels: PrintableLabel[], paper: LabelPaper = "auto") {
  if (!labels.length) return;
  const sized = typeof paper === "object" ? paper : null;
  if (sized && ![sized.width, sized.height].every(n => Number.isFinite(n) && n >= 10 && n <= 1000)) {
    throw new Error("Enter valid label dimensions.");
  }
  const codes = await Promise.all(labels.map(labelQr));
  // Print the selected labels in the top-level document so Safari presents its
  // normal print sheet with the label artwork as the preview.
  const sheet = document.createElement("section");
  sheet.className = "findez-print-job";
  sheet.dataset.paper = typeof paper === "string" ? paper : "label";
  sheet.setAttribute("aria-label", "Selected item labels");
  // Unnamed page margins also apply when Safari changes paper inside an open print dialog.
  const margins = document.createElement("style");
  const autoTemplates = paper === "auto" && labels.some(label => label.layout);
  if (autoTemplates) sheet.dataset.templatePaper = "auto";
  const inset = sized ? Math.min(2, Math.min(sized.width, sized.height) * 0.04) : 0;
  margins.textContent = sized ? `@page { size: ${sized.width}mm ${sized.height}mm; margin: ${inset}mm; }`
    : autoTemplates ? "@page { margin: min(3%, 6mm) min(3%, 3mm); }" : "@page { margin: 6mm 3mm; }";
  sheet.append(margins);
  for (const [index, item] of labels.entries()) {
    const label = document.createElement("article");
    if (item.layout) label.dataset.template = "";
    if (sized) {
      // Leave clearance for browser rounding and honor a narrower native printable area.
      const width = sized.width - inset * 2 - 1, height = sized.height - inset * 2 - 1;
      label.style.width = `${width}mm`;
      label.innerHTML = renderLabel(item, codes[index], { width, height });
      if (height > width) {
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
  } catch (error) {
    cleanup();
    throw error;
  }
}
