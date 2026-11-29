"use client";

import { LabelPrintSettings } from "./label-print-settings";
import type { LabelPaper } from "@/lib/item-label";
import { PageHeader } from "./app-theme-ui";
/* eslint-disable @next/next/no-img-element */


import { Fragment, useCallback, useEffect, useMemo, useState } from "react";
import { CheckSquare, Printer, Square } from "lucide-react";
import QRCode from "qrcode";
import { printLabels, saveLabel } from "@/lib/item-label";
import { inventoryHref } from "@/lib/inventory-selection";
import { InventoryItem, Space, getSpaces, itemDisplayDescription, itemDisplayName, searchItems } from "@/lib/api";
import { useApiSession } from "@/lib/use-api-session";

type LabelRecord = {
  id: string;
  title: string;
  subtitle: string;
  group: string;
  data: string;
  details: string[];
};

export function LabelStudioClient({ initialItemId }: { initialItemId?: string }) {
  const [paper, setPaper] = useState<LabelPaper | null>("auto");
  const { token } = useApiSession();
  const [mode, setMode] = useState<"spaces" | "items">("items");
  const [spaces, setSpaces] = useState<Space[]>([]);
  const [items, setItems] = useState<InventoryItem[]>([]);
  const [selected, setSelected] = useState<Set<string>>(new Set());
  const [codes, setCodes] = useState<Record<string, string>>({});
  const [query, setQuery] = useState("");
  const [error, setError] = useState("");

  useEffect(() => {
    if (!token) return;
    Promise.all([getSpaces({ token }), searchItems({ token, query: "" })])
      .then(([spaceRows, inventory]) => {
        setSpaces(spaceRows);
        setItems(inventory.items ?? []);
        if (initialItemId && inventory.items?.some((item) => item.item_id === initialItemId)) {
          setSelected(new Set([initialItemId]));
        }
      })
      .catch(() => setError("Labels could not be loaded. Try refreshing this page."));
  }, [initialItemId, token]);

  const labels = useMemo<LabelRecord[]>(() => {
    if (mode === "spaces") {
      return spaces.map((space) => {
        const rows = items.filter(
          (item) => item.location.trim().toLowerCase() === space.name.trim().toLowerCase(),
        );
        const categoryCounts = new Map<string, number>();
        rows.forEach((item) => {
          const category = item.category || "Other";
          categoryCounts.set(category, (categoryCounts.get(category) ?? 0) + 1);
        });
        return {
          id: space.id,
          title: space.name,
          subtitle: `${rows.length} item${rows.length === 1 ? "" : "s"}`,
          group: "Spaces",
          data: `https://findez.ai${inventoryHref(`/inventory?space=${encodeURIComponent(space.name)}`)}`,
          details: [...categoryCounts.entries()]
            .sort((a, b) => b[1] - a[1])
            .slice(0, 6)
            .map(([name, count]) => `${name} · ${count}`),
        };
      });
    }

    return items.map((item) => ({
      id: item.item_id,
      title: itemDisplayName(item),
      subtitle: [itemDisplayDescription(item), item.brand].filter(Boolean).join(" · ") || item.category,
      group: item.location?.trim() || "Unsorted",
      data: `https://findez.ai${inventoryHref(`/inventory?item=${encodeURIComponent(item.item_id)}`)}`,
      details: [
        item.location,
        `Quantity ${item.quantity}`,
        item.barcode ? `Barcode ${item.barcode}` : "",
      ].filter(Boolean),
    })).sort((a, b) => a.group.localeCompare(b.group) || a.title.localeCompare(b.title));
  }, [items, mode, spaces]);

  const filtered = useMemo(() => {
    const normalizedQuery = query.trim().toLowerCase();
    return labels.filter((label) =>
      `${label.title} ${label.subtitle} ${label.details.join(" ")}`
        .toLowerCase()
        .includes(normalizedQuery),
    );
  }, [labels, query]);

  const chosen = useMemo(
    () => labels.filter((label) => selected.has(label.id)),
    [labels, selected],
  );

  const generateCodes = useCallback(async (rows: LabelRecord[]) => {
    const next: Record<string, string> = {};
    await Promise.all(rows.map(async (row) => {
      next[row.id] = await QRCode.toDataURL(row.data, {
        width: 360,
        margin: 1,
        color: { dark: "#050505", light: "#ffffff" },
      });
    }));
    setCodes((current) => ({ ...current, ...next }));
  }, []);

  useEffect(() => {
    const missing = chosen.filter((label) => !codes[label.id]);
    if (missing.length === 0) return;
    const frame = requestAnimationFrame(() => void generateCodes(missing));
    return () => cancelAnimationFrame(frame);
  }, [chosen, codes, generateCodes]);

  function toggle(id: string) {
    setSelected((current) => {
      const next = new Set(current);
      if (next.has(id)) next.delete(id);
      else next.add(id);
      return next;
    });
  }

  function switchMode(value: "spaces" | "items") {
    setMode(value);
    setSelected(new Set());
    setCodes({});
    setQuery("");
  }

  return (
    <section className="product-page label-studio-page">
      <PageHeader className="product-page-header">
        <h1>Labels</h1>
        <div className="product-actions">
          {chosen.length === 1 && <button className="product-button" onClick={() => { setError(""); void saveLabel(chosen[0]).catch(() => setError("The label could not be saved. Please try again.")); }}>Save label</button>}
          {selected.size > 0 && <button className="product-button" onClick={() => setSelected(new Set())}>Clear</button>}
          <button
            className="product-button primary"
            disabled={chosen.length === 0 || !paper}
            onClick={() => { setError(""); void printLabels(chosen, paper!).catch(() => setError("The labels could not be printed. Please try again.")); }}
          >
            <Printer size={14} /> Print / PDF{chosen.length > 0 ? ` ${chosen.length}` : ""}
          </button>
        </div>
      </PageHeader>

      <LabelPrintSettings onChange={setPaper} />
      {error && <div className="product-notice error">{error}</div>}

      <div className="label-toolbar">
        <div className="product-tabs">
          <button className={mode === "spaces" ? "is-active" : ""} onClick={() => switchMode("spaces")}>Spaces</button>
          <button className={mode === "items" ? "is-active" : ""} onClick={() => switchMode("items")}>Items</button>
        </div>
        <input
          className="product-input"
          value={query}
          onChange={(event) => setQuery(event.target.value)}
          placeholder={`Search ${mode}`}
          aria-label={`Search ${mode}`}
        />
      </div>

      <div className="label-selection-heading">
        <span>{selected.size} selected</span>
        <button className="text-action" onClick={() => setSelected(new Set(filtered.map((label) => label.id)))} disabled={filtered.length === 0}>Select all</button>
      </div>
      <div className={`labels-workspace ${chosen.length > 0 ? "has-preview" : ""}`}>
        <div className="label-picker">
          {filtered.map((label, index) => (
            <Fragment key={label.id}>
              {mode === "items" && (index === 0 || filtered[index - 1].group !== label.group) && <div className="label-group-heading">{label.group}</div>}
              <button className={selected.has(label.id) ? "is-selected" : ""} onClick={() => toggle(label.id)}>
                {selected.has(label.id) ? <CheckSquare size={17} /> : <Square size={17} />}
                <span><strong>{label.title}</strong><small>{label.subtitle}</small></span>
              </button>
            </Fragment>
          ))}
          {filtered.length === 0 && <div className="bare-empty"><strong>No {mode}</strong></div>}
        </div>

        {chosen.length > 0 && <div className="print-label-sheet">
          {chosen.map((label) => (
            <article className="print-label" key={label.id}>
              {codes[label.id] ? <img src={codes[label.id]} alt={`QR code for ${label.title}`} /> : <span className="qr-placeholder" />}
              <div><h2>{label.title}</h2><p>{label.subtitle}</p><ul>{label.details.map((detail) => <li key={detail}>{detail}</li>)}</ul><footer><strong>FindEZ</strong><span>Scan to open</span></footer></div>
            </article>
          ))}
        </div>}
      </div>
    </section>
  );
}
