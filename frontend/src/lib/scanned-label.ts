// Accept only the two link formats printed by the label designer.
export function scannedLabelQuery(params: URLSearchParams): string | null {
  for (const [key, value] of params) {
    if (!["item", "space", "inventory"].includes(key) || params.getAll(key).length !== 1 ||
        !value.trim() || value.length > 256 || /[\x00-\x1f\x7f]/.test(value)) return null;
    if (key !== "space" && !/^[a-zA-Z0-9_-]+$/.test(value)) return null;
  }
  if (params.has("item") === params.has("space")) return null;
  return params.toString();
}
