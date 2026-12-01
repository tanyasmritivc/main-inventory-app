export type Margins = [number, number, number, number];
export type Media = { id: string; name: string; width: number; height: number; ready: boolean; preferred: boolean; margins?: Margins };
export type Printer = { version: 1; id: string; name: string; sizes: Media[] };
export type SavedPrinter = { printer: Printer; last?: string };

export function validMargins(value: unknown, width: number, height: number): value is Margins {
  return Array.isArray(value) && value.length === 4 && value.every(n => Number.isFinite(n) && n >= 0)
    && value[0] + value[2] < height && value[1] + value[3] < width;
}

export function readPrinter(input: unknown): Printer {
  const fail = () => { throw new Error("Invalid printer settings. Open FindEZ Print Setup and choose your printer again."); };
  const name = (s: unknown) => typeof s === "string" && s.trim().length > 0 && s.length <= 512;
  if (!input || typeof input !== "object") return fail();
  const p = input as Printer;
  if (p.version !== 1 || !name(p.id) || !name(p.name) || !Array.isArray(p.sizes) || p.sizes.length > 2048) return fail();
  const seen = new Set<string>();
  const sizes = p.sizes.flatMap(s => {
    if (!s || !name(s.id) || !name(s.name) || seen.has(s.id) ||
      ![s.width, s.height].every(n => Number.isFinite(n) && n >= 1 && n <= 5000)) return [];
    seen.add(s.id);
    return [{id:s.id, name:s.name, width:s.width, height:s.height, ready:[true,1].includes(s.ready),
      preferred:[true,1].includes(s.preferred), margins:validMargins(s.margins,s.width,s.height) ? s.margins : undefined}];
  });
  if (!sizes.length) return fail();
  return {version:1, id:p.id, name:p.name, sizes};
}

export const prefix = "FindEZPrinter1.";
export function decodePrinter(encoded: string) {
  if (encoded.length > 1000000) throw new Error("Printer settings are too large.");
  const bytes = Uint8Array.from(atob(encoded), c => c.charCodeAt(0));
  return readPrinter(JSON.parse(new TextDecoder().decode(bytes)));
}

export function suggestMedia({ printer, last }: SavedPrinter, fresh: boolean) {
  const previous = printer.sizes.find(s => s.id === last);
  const preferred = printer.sizes.find(s => s.preferred);
  const loaded = fresh && (previous?.ready ? previous : preferred?.ready ? preferred : printer.sizes.find(s => s.ready));
  if (loaded) return { size: loaded, reason: "Loaded according to the driver" };
  if (previous) return { size: previous, reason: "Last used with this printer" };
  if (preferred) return { size: preferred, reason: "Printer default" };
  return { size: printer.sizes[0], reason: "Supported size" };
}
const key = "findez.print.profiles.v1";
export function printersOnDevice(): SavedPrinter[] {
  try {
    const list: unknown = JSON.parse(localStorage.getItem(key) || "[]");
    return Array.isArray(list) ? list.slice(0,12).flatMap(entry => {
      try {return [{printer:readPrinter(entry.printer), last:typeof entry.last === "string" ? entry.last : undefined}];}
      catch {return [];}
    }) : [];
  } catch {return [];}
}
export function rememberPrinter(record: SavedPrinter) {
  const all = [record,...printersOnDevice().filter(p => p.printer.id !== record.printer.id)].slice(0,12);
  try {localStorage.setItem(key,JSON.stringify(all));} catch { /* Current print setup still works in private browsing. */ }
  return all;
}
