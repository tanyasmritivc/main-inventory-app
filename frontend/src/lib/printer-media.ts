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

// Compare aspect ratios in both directions, so portrait and landscape have equal weight.
function closestShape(sizes: Media[], ratio: number, last?: string) {
  function score(size: Media) {
    const [top, right, bottom, left] = size.margins ?? [0, 0, 0, 0];
    const printableRatio = (size.width - left - right) / (size.height - top - bottom);
    return Math.abs(Math.log(printableRatio / ratio));
  }
  return sizes.reduce((best, size) => {
    const delta = score(size) - score(best);
    if (Math.abs(delta) < 0.00001) {
      if (size.id === last || (best.id !== last && size.preferred)) return size;
      return best;
    }
    return delta < 0 ? size : best;
  });
}

export function suggestMedia({ printer, last }: SavedPrinter, fresh: boolean, ratio = 2) {
  const loaded = fresh ? printer.sizes.filter(s => s.ready) : [];
  if (loaded.length) {
    return { size: closestShape(loaded, ratio, last), reason: loaded.length === 1
      ? "Loaded according to the driver" : "Closest match to your label shape on the loaded stock" };
  }
  const previous = printer.sizes.find(s => s.id === last);
  if (previous) return { size: previous, reason: "Last used with this printer" };
  const preferred = printer.sizes.find(s => s.preferred);
  if (preferred) return { size: preferred, reason: "Printer default" };
  return { size: closestShape(printer.sizes, ratio), reason: "Supported size" };
}
const profileKey = (account: string) => "findez.print.profiles.v2." + account;
export function printersOnDevice(account: string): SavedPrinter[] {
  try {
    const list: unknown = JSON.parse(localStorage.getItem(profileKey(account)) || "[]");
    return Array.isArray(list) ? list.slice(0,12).flatMap(entry => {
      try {return [{printer:readPrinter(entry.printer), last:typeof entry.last === "string" ? entry.last : undefined}];}
      catch {return [];}
    }) : [];
  } catch {return [];}
}
export function rememberPrinter(account: string, record: SavedPrinter) {
  const all = [record,...printersOnDevice(account).filter(p => p.printer.id !== record.printer.id)].slice(0,12);
  try {localStorage.setItem(profileKey(account),JSON.stringify(all));} catch { /* Current print setup still works in private browsing. */ }
  return all;
}
