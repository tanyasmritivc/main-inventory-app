"use client";
import { onboardingPhoto, setOnboardingPhoto, type FirstAction } from "@/lib/onboarding-answers";
import { InventoryEnrichmentLink, InventoryReadError } from "./inventory-enrichment-link";
import { intelligenceEnabled } from "@/lib/inventory-intelligence";
import { PhotoScanHint } from "./photo-scan-hint";
import { DemoAsk } from "@/components/demo/demo-ask";
import { isPack } from "@/lib/demo-packs";
import { SpaceExtraction } from "./space-extraction";
import { SpaceInfoLine } from "./web-refresh-ui";
import { ResourceArt } from "./app-theme-ui";
import { usePermissionRefresh } from "@/lib/use-permission-refresh";
import {worldHref} from "@/lib/world-navigation";
import { purchaseSource } from "@/lib/purchase-source";
import { privateImageSrc } from "@/lib/private-image";
import { csvCell } from "@/lib/csv-export";
import { importedSheetFor, importedSheetCsv, importedCellText } from "@/lib/imported-spreadsheet";
import sheetStyles from "./imported-spreadsheet.module.css";

import toolbarStyles from "./inventory-toolbar.module.css";
import { activeInventory, assertInventory, canDeleteSpace, canEditInventory } from "@/lib/inventory-selection";
import { useInventoryRouter } from "@/components/site/inventory-link";

import React, { useEffect, useMemo, useRef, useState } from "react";
import Image from "next/image";
import Link from "@/components/site/inventory-link";

import { ArrowRight, Boxes, Camera, ChevronRight, Download, MoreHorizontal, Search, Share2, UploadCloud } from "lucide-react";
import { getAccessToken } from "@/lib/session";
import type { InventoryItem, Space } from "@/lib/api";
import {
  addItem,
  apiRequest,
  bulkCreate,
  checkoutItem,
  createSpace,
  deleteItem,
  extractFromImageMulti,
  getActiveCheckouts,
  getJoinedShares,
  getItemCheckouts,
  getMyShares,
  getReviewItems,
  getSpaces,
  itemDisplayDescription,
  itemDisplayName,
  joinShare,
  processBarcode,
  renameSpace,
  searchItems,
  updateItem,
  updateReviewItem,
} from "@/lib/api";
import { buildSpaceIndex, groupItemsBySpace, itemsInSpace, normalizeLocationName, resolveDisplaySpaces, spaceNameForItem } from "@/lib/spaces";
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from "@/components/ui/dropdown-menu";
import { SpreadsheetImportModal } from "@/components/site/spreadsheet-import-modal";
import { ShareSpaceModal } from "@/components/site/share-space-modal";
import { BarcodeScanner } from "@/components/site/zxing-scanner";
import { useAppDialog } from "@/components/site/app-dialog-provider";

// ── Style constants ──────────────────────────────────────────────────────────
import { ItemPhotoGallery } from "@/components/site/item-photo-gallery";
import { ResourceRemovalDialog } from "./resource-removal-dialog";
import { ItemDetails } from "@/components/site/item-details";
import { useApiSession } from "@/lib/use-api-session";
import { useRestock } from "@/lib/use-restock";
import { userFacingError } from "@/lib/user-facing-error";
import { needsBuying } from "@/lib/restock-plan";

const FONT = "var(--font-main)";

const inputStyle: React.CSSProperties = {
  background: 'var(--light-panel)',
  border: '1px solid var(--light-line)',
  borderRadius: 8,
  padding: '9px 12px',
  fontSize: 13,
  color: 'var(--text-primary)',
  width: '100%',
  outline: 'none',
  fontFamily: FONT,
  boxSizing: 'border-box',
};

const labelStyle: React.CSSProperties = {
  fontSize: 12,
  fontWeight: 510,
  color: 'var(--text-secondary)',
  letterSpacing: '-0.01em',
  marginBottom: 4,
  display: 'block',
};

const primaryBtnStyle: React.CSSProperties = {
  background: 'var(--primary-fill)',
  color: 'var(--primary-ink)',
  borderRadius: 999,
  minHeight: 38,
  boxShadow: 'var(--primary-shadow)',
  padding: '9px 20px',
  fontSize: 13,
  fontWeight: 510,
  border: 'none',
  cursor: 'pointer',
  fontFamily: FONT,
};

const cancelBtnStyle: React.CSSProperties = {
  background: 'transparent',
  border: '1px solid var(--light-line)',
  borderRadius: 6,
  padding: '9px 16px',
  fontSize: 13,
  color: 'var(--text-secondary)',
  cursor: 'pointer',
  fontFamily: FONT,
};

const toolbarBtnStyle: React.CSSProperties = {
  background: 'var(--light-panel)',
  border: '1px solid var(--light-line)',
  borderRadius: 3,
  padding: '9px 15px',
  fontSize: 12,
  fontWeight: 500,
  letterSpacing: '-0.012em',
  color: 'var(--text-secondary)',
  cursor: 'pointer',
  fontFamily: FONT,
  transition: 'background 160ms ease, border-color 160ms ease',
  display: 'inline-flex',
  alignItems: 'center',
  gap: '6px',
  whiteSpace: 'nowrap' as const,
};

const itemActionsTriggerStyle: React.CSSProperties = {
  display: 'inline-flex',
  alignItems: 'center',
  justifyContent: 'center',
  width: 30,
  height: 30,
  padding: 0,
  color: 'var(--text-secondary)',
  background: 'var(--light-panel)',
  border: '1px solid var(--light-line)',
  borderRadius: 3,
  cursor: 'pointer',
};

const thStyle: React.CSSProperties = {
  fontSize: 10,
  fontWeight: 500,
  color: 'var(--text-secondary)',
  textTransform: 'uppercase',
  letterSpacing: '0.07em',
  textAlign: 'left',
  padding: '0 0 10px',
};

// ── Item detail fields ───────────────────────────────────────────────────────
// Field set, order and labels mirror the mobile item detail sheet
// (mobile/lib/features/inventory/item_detail_sheet.dart). Mobile is the source
// of truth for how an item is presented — if you change anything here, change it
// because mobile changed, not the other way round.
//
// Mobile order: Category, Location, Quantity, Brand, Barcode, Part number,
// Subcategory, Date added, AI confidence — then Notes, Tags, Where to buy.
// Category, Location and Quantity always render on mobile even when thin, so
// they are given a placeholder rather than being filtered out.

type DetailField = { label: string; value: string | null | undefined };

type DetailItemShape = {
  category?: string | null;
  location?: string | null;
  quantity?: number | null;
  brand?: string | null;
  barcode?: string | null;
  part_number?: string | null;
  subcategory?: string | null;
  created_at?: string | null;
  confidence?: number | null;
  notes?: string | null;
  tags?: string[] | null;
  purchase_source?: string | null;
};

function itemDetailFields(item: DetailItemShape): DetailField[] {
  const tags = Array.isArray(item.tags) ? item.tags.filter(Boolean) : [];
  return [
    { label: 'Category', value: item.category?.trim() || '—' },
    { label: 'Location', value: item.location?.trim() || '—' },
    { label: 'Quantity', value: String(item.quantity ?? 0) },
    { label: 'Brand', value: item.brand },
    { label: 'Barcode', value: item.barcode },
    { label: 'Part number', value: item.part_number },
    { label: 'Subcategory', value: item.subcategory },
    {
      label: 'Date added',
      value: item.created_at ? new Date(item.created_at).toLocaleDateString() : null,
    },
    {
      label: 'AI confidence',
      value:
        typeof item.confidence === 'number'
          ? `${Math.round(item.confidence * 100)}%`
          : null,
    },
    { label: 'Notes', value: item.notes },
    { label: 'Tags', value: tags.length ? tags.join(', ') : null },
    { label: 'Where to buy', value: purchaseSource(item) },
  ];
}

function InventoryStats({
  items,
  spaces,
  lowStock,
}: {
  items: InventoryItem[];
  spaces: string[];
  lowStock: number;
}) {
  const totalUnits = items.reduce((sum, item) => sum + Math.max(0, item.quantity ?? 0), 0);

  return (
    <section className={`inventory-stats ${toolbarStyles.totals}`} aria-label="Inventory totals">
      <span><strong>{items.length.toLocaleString()}</strong> items</span>
      <span><strong>{totalUnits.toLocaleString()}</strong> units</span>
      <span><strong>{spaces.length.toLocaleString()}</strong> Spaces</span>
      <span className={lowStock > 0 ? "has-alert" : ""}><strong>{lowStock.toLocaleString()}</strong> low stock</span>
    </section>
  );
}

// ── Component ────────────────────────────────────────────────────────────────
export function HomeInventoryClient(props: { mode?: 'home' | 'inventory' | 'spaces'; locationFilter?: string; itemFilter?: string }) {
  const router = useInventoryRouter();
  const { confirmAction, promptValue } = useAppDialog();
  const { accountId } = useApiSession();
  const [removingSpace,setRemovingSpace] = useState<Space|null>(null);
  const restock = useRestock(accountId);
  const { adopt: adoptRestock } = restock;
  const [detailEditing, setDetailEditing] = useState(false);
  const [detailItem, setDetailItem] = useState<InventoryItem | null>(null);
  const [token, setToken] = useState<string | null>(null);
  const [allItems, setAllItems] = useState<InventoryItem[]>([]);
  const [items, setItems] = useState<InventoryItem[]>([]);
  const [query, setQuery] = useState('');
  const [homePrompt, setHomePrompt] = useState('');
  const [activeCheckouts, setActiveCheckouts] = useState<Record<string, unknown>[]>([]);
  const [pendingReviewCount, setPendingReviewCount] = useState(0);
  const [categoryFilter, setCategoryFilter] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [inventoryReadError, setInventoryReadError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const [spaceCapture, setSpaceCapture] = useState<{file: File; inventoryId: string; worldId: string; spaceId: string; spaceName: string}>();
  const [selectedSpace, setSelectedSpace] = useState<string | null>(null);
  const [inventoryViewSpace, setInventoryViewSpace] = useState<string | null>(null);
  const [serverSpaces, setServerSpaces] = useState<Space[]>([]);
  const [spacesLoadError, setSpacesLoadError] = useState<string | null>(null);
  const [initSettled, setInitSettled] = useState(false);
  const [createSpaceOpen, setCreateSpaceOpen] = useState(false);
  const [createSpaceError, setCreateSpaceError] = useState<string | null>(null);
  const [createSpaceLoading, setCreateSpaceLoading] = useState(false);
  const [newSpaceName, setNewSpaceName] = useState('');
  const canEdit = canEditInventory();
  const [joinSpaceOpen, setJoinSpaceOpen] = useState(false);
  const [joinCode, setJoinCode] = useState('');
  const [joinSpaceError, setJoinSpaceError] = useState<string | null>(null);
  const [joinSpaceLoading, setJoinSpaceLoading] = useState(false);
  const [spreadsheetSpace, setSpreadsheetSpace] = useState<string | null>(null);
  const [spreadsheetOpen, setSpreadsheetOpen] = useState(false);
  const [shareSpace, setShareSpace] = useState<string | null>(null);
  const [shareOpen, setShareOpen] = useState(false);
  const [scanOpen, setScanOpen] = useState(false);
  const [barcodeInput, setBarcodeInput] = useState('');
  const [barcodeProgressStep, setBarcodeProgressStep] = useState(0);
  const [historyItem, setHistoryItem] = useState<InventoryItem | null>(null);
  const [checkoutHistory, setCheckoutHistory] = useState<Record<string, unknown>[]>([]);
  const [historyLoading, setHistoryLoading] = useState(false);

  const [draft, setDraft] = useState<InventoryItem>({
    item_id: '', name: '', category: '', quantity: 1, location: '',
    image_url: null, barcode: null, brand: null, part_number: null,
    purchase_source: null, notes: null, created_at: '',
  });
  const [createOpen, setCreateOpen] = useState(false);
  const [editOpen, setEditOpen] = useState(false);
  const [expandedItemId, setExpandedItemId] = useState<string | null>(null);
  const [myShares, setMyShares] = useState<any[]>([])
  const [joinedShares, setJoinedShares] = useState<any[]>([])
  const [sharedSpacesLoading, setSharedSpacesLoading] = useState(false)
  const [viewingSharedSpace, setViewingSharedSpace] = useState<{
    shareId: string
    spaceName: string
    permission: string
    isOwned: boolean
  } | null>(null)
  const [sharedSpaceItems, setSharedSpaceItems] = useState<any[]>([])
  const [sharedSpaceLoading, setSharedSpaceLoading] = useState(false)
  const [sharedCategoryFilter, setSharedCategoryFilter] = useState('')
  const [editItemId, setEditItemId] = useState<string | null>(null);
  const [editDraft, setEditDraft] = useState<InventoryItem>({
    item_id: '', name: '', category: '', quantity: 1, location: '',
    image_url: null, barcode: null, brand: null, part_number: null,
    purchase_source: null, notes: null, created_at: '',
  });
  const [sharedSpaceSearch, setSharedSpaceSearch] = useState('')
  const [expandedSharedItemId, setExpandedSharedItemId] = useState<string | null>(null)

  const uploadImageRef = useRef<HTMLInputElement>(null);

  const activeOwnedShares = useMemo(() => {
    const activeNames = new Set(serverSpaces.map((space) => normalizeLocation(space.name).toLowerCase()));
    return myShares.filter((share) => activeNames.has(normalizeLocation(share.share_name).toLowerCase()));
  }, [myShares, serverSpaces]);

  // ── Helpers ────────────────────────────────────────────────────────────────
  // Name normalization for Space names, share names, and legacy fallback text.
  // Shared Spaces still match by name because `team_shares` has no Space reference.
  function normalizeLocation(value?: string | null) {
    return normalizeLocationName(value);
  }

  function errorMessage(err: unknown, fallback: string): string {
    const message = err instanceof Error ? err.message : typeof err === 'string' ? err : '';
    const normalized = message.toLowerCase();
    if (normalized.includes('share not found') || normalized.includes('revoked')) {
      return "We couldn't find an active space with that code. Ask the owner for a current code and try again.";
    }
    if (normalized.includes('already a member')) return 'You already have access to this space.';
    if (normalized.includes('cannot join your own') || normalized.includes('already own this space')) {
      return 'You already own this space. Send this code to a teammate signed in with a different FindEZ account.';
    }
    if (normalized.includes('session') || normalized.includes('not signed in')) return 'Your session has expired. Please sign in again.';
    if (normalized.includes('network') || normalized.includes('failed to fetch')) return "We couldn't connect to FindEZ. Check your connection and try again.";
    return fallback;
  }

  function handleApiError(err: any): boolean {
    if (err?.limitExceeded || err?.status === 403 || err?.upgrade_required) {
      setError("This action is temporarily unavailable. Your existing inventory was not changed.");
      return true;
    }
    return false;
  }

  // Shared session source (lib/session.ts).
  async function refreshToken(): Promise<string> {
    const inventory=activeInventory();
    const value=(await getAccessToken()) ?? '';
    assertInventory(inventory);
    return value;
  }

  // ── Data loading ───────────────────────────────────────────────────────────
  async function load(currentToken?: string, queryOverride?: string) {
    setError(null);
    setLoading(true);
    try {
      const t = currentToken || token || (await refreshToken());
      if (!t) return;
      const q = (queryOverride ?? query).trim();
      const res = await searchItems({ token: t, query: q });
      setItems(res?.items ?? []);
      setInventoryReadError(null);
      if (!q) { setAllItems(res?.items ?? []); adoptRestock((res?.items ?? []).map(item => item.item_id)); }
    } catch (err: unknown) {
      setInventoryReadError(errorMessage(err, 'Failed to load inventory'));
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    let active=true;
    const init = async () => {
      setLoading(true);
      try {
        const t = (await getAccessToken()) ?? '';
        if (!t || !active) return;
        setToken(t);
        const [itemsResult, spacesResult, checkoutsResult, reviewsResult] = await Promise.allSettled([
          searchItems({ token: t, query: '' }),
          getSpaces({ token: t }),
          getActiveCheckouts({ token: t }),
          getReviewItems({ token: t, limit: 1 }),
        ]);

        if (!active) return;
        if (itemsResult.status === 'fulfilled') {
          setInventoryReadError(null);
          adoptRestock((itemsResult.value?.items ?? []).map(item => item.item_id));
          setAllItems(itemsResult.value?.items ?? []);
          setItems(itemsResult.value?.items ?? []);
        } else {
          console.error('[init] searchItems failed:', itemsResult.reason);
          setInventoryReadError(errorMessage(itemsResult.reason, 'Failed to load inventory'));
        }

        if (spacesResult.status === 'fulfilled') {
          setServerSpaces(spacesResult.value);
        } else {
          const reason = spacesResult.reason;
          console.error('[init] getSpaces failed — status:', (reason as any)?.status, 'body:', reason instanceof Error ? reason.message : reason);
          setSpacesLoadError("Couldn't load your spaces — showing spaces from your items");
        }

        if (checkoutsResult.status === 'fulfilled') {
          setActiveCheckouts(checkoutsResult.value.checkouts ?? []);
        }
        if (reviewsResult.status === 'fulfilled') {
          setPendingReviewCount(reviewsResult.value.pending_count);
        }
      } catch (e) {
        console.error(e);
      } finally {
        if (active) { setLoading(false); setInitSettled(true); }
      }
    };
    void init();
    return () => { active=false; };
  }, [adoptRestock]);

  useEffect(() => {
    if (!query.trim() || !token || selectedSpace) { setLoading(false); return; }
    let active = true;
    const timeout = window.setTimeout(() => {
      setLoading(true); setError(null);
      void searchItems({ token, query: query.trim() }).then((result) => {
        if (active) setItems(result.items ?? []);
      }).catch((reason) => {
        if (active) setError(errorMessage(reason, 'Failed to search inventory'));
      }).finally(() => { if (active) setLoading(false); });
    }, 400);
    return () => { active = false; window.clearTimeout(timeout); };
  }, [query, token, selectedSpace]);

  useEffect(() => {
    if (!props.locationFilter?.trim()) return;
    setSelectedSpace(normalizeLocation(props.locationFilter));
  }, [props.locationFilter]);

  useEffect(() => {
    if (!props.itemFilter || !initSettled || spacesLoadError) return;
    const item = allItems.find((row) => row.item_id === props.itemFilter);
    if (!item) return;
    setSelectedSpace(spaceNameForItem(item, buildSpaceIndex(serverSpaces)));
    setExpandedItemId(item.item_id);
  }, [allItems, initSettled, props.itemFilter, serverSpaces, spacesLoadError]);

  useEffect(() => {
    if (!expandedItemId || expandedItemId !== props.itemFilter) return;
    const frame = requestAnimationFrame(() => document.getElementById(`inventory-item-${expandedItemId}`)?.scrollIntoView({ block: 'center' }));
    return () => cancelAnimationFrame(frame);
  }, [expandedItemId, props.itemFilter, selectedSpace]);

  useEffect(() => {
    if (!token) return
    const loadShares = async () => {
      setSharedSpacesLoading(true)
      try {
        const t = token || await refreshToken()
        if (!t) return
        const [mySharesRes, joinedRes] = await Promise.all([
          getMyShares({ token: t }),
          getJoinedShares({ token: t }),
        ])
        setMyShares(mySharesRes?.shares ?? [])
        setJoinedShares(joinedRes?.shares ?? [])
      } catch (err) {
        console.error('Failed to load shares:', err)
      } finally {
        setSharedSpacesLoading(false)
      }
    }
    void loadShares()
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [token])

  usePermissionRefresh(() => refreshAll(), loading);

  // ── Item mutations ─────────────────────────────────────────────────────────
  async function onUpdateItem(itemId: string, updates: Partial<Omit<InventoryItem, 'item_id' | 'created_at'>>) {
    setError(null);
    setLoading(true);
    try {
      const t = token || (await refreshToken());
      if (!t) { setError('Your session expired. Sign in again before saving.'); return false; }
      const res = await updateItem({ token: t, item_id: itemId, updates });
      setAllItems((prev) => prev.map((it) => (it.item_id === itemId ? res.item : it)));
      setItems((prev) => prev.map((it) => (it.item_id === itemId ? res.item : it)));
      return true;
    } catch (err: unknown) {
      setError(errorMessage(err, 'Failed to update item'));
      return false;
    } finally {
      setLoading(false);
    }
  }

  async function onDelete(itemId: string) {
    setError(null);
    setLoading(true);
    try {
      const t = token || (await refreshToken());
      if (!t) return;
      await deleteItem({ token: t, item_id: itemId });
      setAllItems((prev) => prev.filter((i) => i.item_id !== itemId));
      setItems((prev) => prev.filter((i) => i.item_id !== itemId));
    } catch (err: unknown) {
      setError(errorMessage(err, 'Failed to delete item'));
    } finally {
      setLoading(false);
    }
  }

  function openEdit(it: InventoryItem) {
    setEditItemId(it.item_id);
    setEditDraft({ ...it });
    setEditOpen(true);
  }

  async function onSaveEdit(e: React.FormEvent) {
    e.preventDefault();
    if (!editItemId) return;
    const saved = await onUpdateItem(editItemId, {
      name: editDraft.name,
      category: editDraft.category,
      quantity: editDraft.quantity,
      location: editDraft.location,
      brand: editDraft.brand ?? null,
      part_number: editDraft.part_number ?? null,
      barcode: editDraft.barcode ?? null,
      purchase_source: editDraft.purchase_source ?? null,
      notes: editDraft.notes ?? null,
    });
    if (!saved) return;
    setEditOpen(false);
    if (viewingSharedSpace) {
      await loadSharedSpace(viewingSharedSpace.shareId)
    }
  }

  // ── Image extraction ───────────────────────────────────────────────────────
  async function onExtractMultiImage(file: File, spaceOverride?: string) {
    const targetSpace = spaceOverride ?? selectedSpace;
    if (!targetSpace) { setError('Choose a Space before uploading a photo.'); return; }
    const inventory = activeInventory();
    const space = serverSpaces.find(s => s.name === targetSpace);
    if (!inventory || !space || !accountId || !inventory.can_edit) {
      setError('Open an editable Space before uploading a photo.'); return;
    }
    setSpaceCapture({file, inventoryId: inventory.inventory_id,
      worldId: inventory.workspace.organization_id || 'personal', spaceId: space.id, spaceName: space.name});
  }

  // Wait for the inventory boundary and server-reported Space before opening a tool.
  const [inviteAfterAction, setInviteAfterAction] = useState<string>();
  useEffect(() => {
    const first = new URLSearchParams(window.location.search).get("first");
    const inventory = activeInventory();
    if (!first || !accountId || !token || !inventory?.can_edit || inventory.accountId !== accountId) return;
    const key = "findez.first-action." + accountId;
    const raw = sessionStorage.getItem(key);
    if (!raw) return;
    const action: FirstAction = JSON.parse(raw);
    const space = serverSpaces.find(s => s.id === first);
    if (!space || action.account !== accountId || action.space_id !== first || action.inventory_id !== inventory.inventory_id) return;
    sessionStorage.removeItem(key);
    setSelectedSpace(space.name);
    if (action.start === "sheet") {setSpreadsheetSpace(space.name); setSpreadsheetOpen(true);}
    if (action.start === "snap" && onboardingPhoto?.account === accountId && onboardingPhoto.spaceId === first) {
      setSpaceCapture({file:onboardingPhoto.file, inventoryId:inventory.inventory_id, worldId:inventory.workspace.organization_id || "personal", spaceId:first, spaceName:space.name});
      setOnboardingPhoto();
    }
    if (action.invite) setInviteAfterAction(space.name);
  }, [accountId, token, serverSpaces]);
  useEffect(() => {
    if (!inviteAfterAction || spreadsheetOpen || spaceCapture) return;
    setShareSpace(inviteAfterAction); setShareOpen(true); setInviteAfterAction(undefined);
  }, [inviteAfterAction, spreadsheetOpen, spaceCapture]);

  // ── Barcode ────────────────────────────────────────────────────────────────
  async function onBarcode(barcode: string) {
    setError(null);
    setBarcodeProgressStep(0);
    const step1 = window.setTimeout(() => setBarcodeProgressStep(1), 700);
    const step2 = window.setTimeout(() => setBarcodeProgressStep(2), 2500);
    setDraft((d) => ({ ...d, barcode, location: viewingSharedSpace?.spaceName || selectedSpace || d.location }));
    try {
      const t = token || (await refreshToken());
      if (!t) return;
      const res = await processBarcode({ token: t, barcode });
      const guess = res.result as Record<string, unknown>;
      setDraft((d) => ({
        ...d,
        name: d.name || ((guess.name as string) ?? ''),
        category: d.category || ((guess.category as string) ?? ''),
        brand: d.brand || ((guess.brand as string) ?? null),
        notes: d.notes || ((guess.notes as string) ?? null),
      }));
      setScanOpen(false);
      setCreateOpen(true);
    } catch {
      // non-fatal
    } finally {
      window.clearTimeout(step1);
      window.clearTimeout(step2);
    }
  }

  // ── Space management ───────────────────────────────────────────────────────
  const refreshSequence = useRef(0);
  async function refreshAll(t?: string) {
    const sequence = ++refreshSequence.current;
    const tok = t || token || (await refreshToken());
    if (!tok) return;
    const [itemsResult, spacesResult, reviewsResult, queryResult, checkoutsResult] = await Promise.allSettled([
      searchItems({ token: tok, query: '' }),
      getSpaces({ token: tok }),
      getReviewItems({ token: tok, limit: 1 }),
      query.trim() && !selectedSpace ? searchItems({ token: tok, query: query.trim() }) : Promise.resolve(null),
      getActiveCheckouts({ token: tok }),
    ]);
    if (sequence !== refreshSequence.current) return;
    if (itemsResult.status === 'fulfilled') {
      setAllItems(itemsResult.value?.items ?? []);
      adoptRestock((itemsResult.value?.items ?? []).map(item => item.item_id));
      if (!query.trim() || selectedSpace) setItems(itemsResult.value?.items ?? []);
    }
    if (queryResult.status === 'fulfilled' && queryResult.value) setItems(queryResult.value.items ?? []);
    if (checkoutsResult.status === 'fulfilled') setActiveCheckouts(checkoutsResult.value.checkouts ?? []);
    if (spacesResult.status === 'fulfilled') {
      // A saved ID survives rename; a missing ID means the Space was removed.
      const previous = serverSpaces.find(space => space.name === selectedSpace);
      if (previous) {
        const next = spacesResult.value.find(space => space.id === previous.id);
        setSelectedSpace(next?.name ?? null);
      }
      setServerSpaces(spacesResult.value);
      setSpacesLoadError(null);
    } else {
      const reason = spacesResult.reason;
      console.error('[refreshAll] getSpaces failed:', reason instanceof Error ? reason.message : reason);
      setSpacesLoadError("Couldn't load your spaces — showing spaces from your items");
    }
    if (reviewsResult.status === 'fulfilled') {
      setPendingReviewCount(reviewsResult.value.pending_count);
    }
  }

  async function retryLoadSpaces() {
    const t = token || (await refreshToken());
    if (!t) return;
    await refreshAll(t);
  }

  function openSpace(spaceName: string) {
    setSelectedSpace(spaceName);
    setCategoryFilter('');
    setQuery('');
  }

  async function onCreateSpace() {
    const normalized = normalizeLocation(newSpaceName);
    if (!normalized || normalized === 'Unsorted') return;
    setCreateSpaceLoading(true);
    setCreateSpaceError(null);
    try {
      const t = token || (await refreshToken());
      if (!t) return;
      const res = await createSpace({ token: t, name: normalized });
      setSelectedSpace(res.space.name);
      setDraft((d) => ({ ...d, location: res.space.name }));
      setNewSpaceName('');
      setCreateSpaceOpen(false);
      await refreshAll(t);
    } catch (err: unknown) {
      const e = err as any;
      if (e?.status === 403) {
        setCreateSpaceError("This Space could not be created right now. Your existing inventory was not changed.");
      } else {
        setCreateSpaceError(errorMessage(err, 'Failed to create space'));
      }
    } finally {
      setCreateSpaceLoading(false);
    }
  }

  async function onJoinSpace() {
    const shareCode = joinCode.trim().toUpperCase();
    if (shareCode.length !== 6) {
      setJoinSpaceError('Enter the 6-character code from the space owner.');
      return;
    }

    setJoinSpaceLoading(true);
    setJoinSpaceError(null);
    try {
      const t = token || (await refreshToken());
      if (!t) throw new Error('Please sign in again to join this space.');
      await joinShare({ token: t, share_code: shareCode });
      const joined = await getJoinedShares({ token: t });
      setJoinedShares(joined.shares ?? []);
      setJoinCode('');
      setJoinSpaceOpen(false);
    } catch (err: unknown) {
      setJoinSpaceError(errorMessage(err, 'Unable to join this space. Check the code and try again.'));
    } finally {
      setJoinSpaceLoading(false);
    }
  }

  async function onRenameSpace(space: Space) {
    const inventory=activeInventory();
    const name = (await promptValue({ title: 'Rename Space', label: 'Space name', initialValue: space.name, confirmLabel: 'Rename' }))?.trim();
    if (!name || activeInventory()!==inventory) return;
    const normalized = normalizeLocation(name);
    if (!normalized || normalized === space.name) return;
    setLoading(true);
    setError(null);
    try {
      const t = token || (await refreshToken());
      if (!t) return;
      await renameSpace({ token: t, spaceId: space.id, name: normalized });
      setSelectedSpace((curr) => (curr === space.name ? normalized : curr));
      await refreshAll(t);
    } catch (err: unknown) {
      setError(errorMessage(err, 'Failed to rename space'));
    } finally {
      setLoading(false);
    }
  }

  async function onDeleteSpace(space: Space) {
    if (!canDeleteSpace()) { setError("Only inventory owners and admins can delete a Space."); return; }
    setRemovingSpace(space);
  }

  function openSpreadsheet(spaceName: string) {
    setSpreadsheetSpace(spaceName);
    setSpreadsheetOpen(true);
  }

  function openShare(spaceName: string) {
    setShareSpace(spaceName);
    setShareOpen(true);
  }

  async function loadSharedSpace(shareId: string) {
    setSharedSpaceLoading(true)
    try {
      const data = await apiRequest<unknown>(`/sharing/${encodeURIComponent(shareId)}/inventory`)
      const rows = Array.isArray(data) ? data : (data as { items?: unknown } | null)?.items
      setSharedSpaceItems(Array.isArray(rows) ? rows : [])
    } catch (err) {
      setSharedSpaceItems([])
      setError(errorMessage(err, 'Could not load this shared space.'))
    } finally {
      setSharedSpaceLoading(false)
    }
  }

  async function handleUpdateItem(itemId: string, updates: Record<string, unknown>) {
    const t = token || await refreshToken()
    if (!t) return
    try {
      await updateItem({ token: t, item_id: itemId, updates })
      if (viewingSharedSpace) await loadSharedSpace(viewingSharedSpace.shareId)
    } catch (err) {
      setError(userFacingError(err, 'The item could not be updated.'))
    }
  }

  async function handleDeleteSharedItem(itemId: string) {
    if (!await confirmAction({ title: 'Delete this item?', message: 'This action cannot be undone.', confirmLabel: 'Delete', danger: true })) return
    const t = token || await refreshToken()
    if (!t) return
    try {
      await deleteItem({ token: t, item_id: itemId })
      setSharedSpaceItems((prev: any[]) => prev.filter((i: any) => i.item_id !== itemId))
    } catch (err) {
      setError(userFacingError(err, 'The item could not be deleted.'))
    }
  }

  // ── Derived state ──────────────────────────────────────────────────────────
  // When GET /spaces succeeded, render only canonical server spaces.
  // Items in deleted spaces are routed to 'Unsorted' so they remain reachable.
  const spaces = useMemo(
    () => resolveDisplaySpaces(serverSpaces, allItems, !!spacesLoadError),
    [serverSpaces, allItems, spacesLoadError],
  );

  // Canonical membership: items belong to a Space by `space_id`. Only when the
  // Space list failed to load does grouping fall back to legacy location text.
  const spaceIndex = useMemo(
    () => (spacesLoadError ? null : buildSpaceIndex(serverSpaces)),
    [serverSpaces, spacesLoadError],
  );

  const itemsBySpace = useMemo(() => groupItemsBySpace(allItems ?? [], spaceIndex), [allItems, spaceIndex]);

  const visibleItems = useMemo(() => {
    try {
      const sourceItems = props.mode === 'inventory' && !query.trim() ? allItems : items;
      // Unsorted includes items with no space_id and items whose Space was deleted.
      const needle = query.trim().toLocaleLowerCase();
      const base = selectedSpace
        ? itemsInSpace(allItems ?? [], selectedSpace, spaceIndex).filter((item) => !needle ||
            [item.name, item.part_number, item.brand, item.category, item.notes, item.barcode,
              ...(item.import_data?.fields?.map(field => importedCellText(field.value)) ?? [])]
              .some((value) => typeof value === 'string' && value.toLocaleLowerCase().includes(needle)))
        : (sourceItems ?? []);
      if (!categoryFilter) return base;
      return base.filter((item) => (item.category ?? '').toLowerCase() === categoryFilter.toLowerCase());
    } catch {
      return [];
    }
  }, [allItems, categoryFilter, items, props.mode, query, selectedSpace, spaceIndex]);

  const categories: string[] = useMemo(() => {
    try {
      const spaceItems = selectedSpace
        ? itemsInSpace(allItems ?? [], selectedSpace, spaceIndex)
        : (allItems ?? []);
      const cats = spaceItems.map((i) => i.category).filter((c): c is string => Boolean(c));
      return Array.from(new Set(cats)).sort((a, b) => a.localeCompare(b));
    } catch {
      return [];
    }
  }, [allItems, selectedSpace, spaceIndex]);

  const orderOrg = activeInventory()?.workspace.organization_id;
  const orderSpace = serverSpaces.find(s => s.name === selectedSpace);
  const ordersHref = orderOrg && orderSpace
    ? `/worlds/${encodeURIComponent(orderOrg)}?view=orders&space=${encodeURIComponent(orderSpace.id)}`
    : null;
  const showInventoryTable = !selectedSpace && (query.trim().length > 0 || props.mode === 'inventory');

  const lowStockCount = allItems.filter((item) => needsBuying(restock.plan[item.item_id], item.quantity)).length;
  const overdueCount = activeCheckouts.filter((checkout) => {
    const due = checkout.due_back_at;
    return typeof due === 'string' && new Date(due).getTime() < Date.now();
  }).length;

  function openAssist(event: React.FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const prompt = homePrompt.trim();
    if (!prompt) return;
    router.push(`/assist?q=${encodeURIComponent(prompt)}`);
  }

  const importedSheet = useMemo(() => selectedSpace
    ? importedSheetFor(itemsInSpace(allItems ?? [], selectedSpace, spaceIndex))
    : null, [allItems, selectedSpace, spaceIndex]);
  const showImportedSheet = !!importedSheet && inventoryViewSpace !== selectedSpace;

  const tableColumns = useMemo(() => {
    if (showImportedSheet && importedSheet) return [
      ...importedSheet.headers.map((label, index) => ({ field: `import:${index}`, label })),
    ];
    const spaceItems = visibleItems ?? []
    const cols: { field: string; label: string }[] = [
      { field: 'name', label: 'Part # / Item' },
    ]
    const hasField = (field: string) =>
      spaceItems.some(i => {
        const val = (i as unknown as Record<string, unknown>)[field]
        return val !== null && val !== undefined && String(val).trim() !== ''
      })
    // Labels use the same vocabulary as the mobile item detail sheet, so the two
    // apps never call the same field different things. Abbreviations are fine
    // (Part # / Qty); different words are not — "Vendor" for brand was.
    if (hasField('part_number')) cols.push({ field: 'part_number', label: 'Description' })
    if (hasField('subcategory')) cols.push({ field: 'subcategory', label: 'Subcategory' })
    if (hasField('brand')) cols.push({ field: 'brand', label: 'Brand' })
    if (spaceItems.some(i => purchaseSource(i))) cols.push({ field: 'purchase_source', label: 'Where to buy' })
    if (hasField('category')) cols.push({ field: 'category', label: 'Category' })
    cols.push({ field: 'quantity', label: 'Qty' })
    if (hasField('notes')) cols.push({ field: 'notes', label: 'Notes' })
    if (canEdit) cols.push({ field: 'actions', label: 'Actions' })
    return cols
  }, [visibleItems, canEdit, showImportedSheet, importedSheet])

  const gridTemplate = useMemo(() => {
    return tableColumns.map(col => {
      if (col.field.startsWith('import:')) return /product|description|name/i.test(col.label) ? '340px' : /date/i.test(col.label) ? '220px' : '150px'
      if (col.field === 'name') return '2fr'
      if (col.field === 'actions') return '120px'
      if (col.field === 'quantity') return '56px'
      if (col.field === 'notes') return '2fr'
      if (col.field === 'part_number') return '1fr'
      if (col.field === 'purchase_source') return '1fr'
      return '1fr'
    }).join(' ')
  }, [tableColumns])

  const sharedCategories = useMemo(() =>
    Array.from(new Set(sharedSpaceItems.map((i: any) => i.category).filter(Boolean))).sort() as string[],
  [sharedSpaceItems])

  const filteredSharedItems = useMemo(() => {
    let items = sharedSpaceItems
    if (sharedCategoryFilter) items = items.filter((i: any) => i.category === sharedCategoryFilter)
    if (sharedSpaceSearch.trim()) {
      const q = sharedSpaceSearch.toLowerCase()
      items = items.filter((i: any) =>
        i.name?.toLowerCase().includes(q) ||
        i.part_number?.toLowerCase().includes(q) ||
        i.brand?.toLowerCase().includes(q) ||
        i.notes?.toLowerCase().includes(q)
      )
    }
    return items
  }, [sharedSpaceItems, sharedCategoryFilter, sharedSpaceSearch])

  function exportCsv(rows: InventoryItem[], filename: string, original = false) {
    const fields: Array<keyof InventoryItem> = ['name', 'category', 'subcategory', 'quantity', 'location', 'brand', 'part_number', 'barcode', 'purchase_source', 'notes', 'created_at'];
    const csv = original && importedSheet ? importedSheetCsv(importedSheet, rows) : [fields.join(','), ...rows.map((row) => fields.map((field) => csvCell(row[field])).join(','))].join('\n');
    const url = URL.createObjectURL(new Blob([csv], { type: 'text/csv;charset=utf-8' }));
    const link = document.createElement('a');
    link.href = url; link.download = `${filename.replace(/[^a-z0-9-_]+/gi, '-').toLowerCase() || 'findez-inventory'}.csv`; link.click();
    URL.revokeObjectURL(url);
  }

  async function checkOut(item: InventoryItem) {
    const inventory=activeInventory();
    const borrower = await promptValue({ title: `Check out “${itemDisplayName(item)}”`, label: 'Checked out to', placeholder: 'Person or team', confirmLabel: 'Continue' });
    if (!borrower?.trim()) return;
    const due = await promptValue({ title: 'When is it due back?', message: 'Choose a date, or cancel to leave the due date blank.', label: 'Due date', inputType: 'date', confirmLabel: 'Set due date' });
    if (activeInventory()!==inventory) return;
    const t = token || (await refreshToken());
    if (!t) return;
    try {
      await checkoutItem({ token: t, itemId: item.item_id, checkedOutBy: borrower.trim(), dueBackAt: due?.trim() ? new Date(`${due.trim()}T23:59:59`).toISOString() : undefined });
      setSuccess(`${item.name} checked out to ${borrower.trim()}.`);
    } catch (reason) { setError(errorMessage(reason, 'The item could not be checked out.')); }
  }

  async function showCheckoutHistory(item: InventoryItem) {
    const t = token || (await refreshToken());
    if (!t) return;
    setHistoryItem(item); setCheckoutHistory([]); setHistoryLoading(true);
    try { const result = await getItemCheckouts({ token: t, itemId: item.item_id }); setCheckoutHistory(result.checkouts ?? []); }
    catch (reason) { setError(errorMessage(reason, 'Could not load item history.')); }
    finally { setHistoryLoading(false); }
  }

  const sharedTableColumns = useMemo(() => {
    const items = sharedSpaceItems ?? []
    const cols: { field: string; label: string }[] = [{ field: 'name', label: 'Part # / Item' }]
    const hasField = (f: string) => items.some((i: any) => {
      const v = i[f]; return v !== null && v !== undefined && String(v).trim() !== ''
    })
    // Labels use the same vocabulary as the mobile item detail sheet, so the two
    // apps never call the same field different things. Abbreviations are fine
    // (Part # / Qty); different words are not — "Vendor" for brand was.
    if (hasField('part_number')) cols.push({ field: 'part_number', label: 'Description' })
    if (hasField('subcategory')) cols.push({ field: 'subcategory', label: 'Subcategory' })
    if (hasField('brand')) cols.push({ field: 'brand', label: 'Brand' })
    if (items.some(i => purchaseSource(i))) cols.push({ field: 'purchase_source', label: 'Where to buy' })
    if (hasField('category')) cols.push({ field: 'category', label: 'Category' })
    cols.push({ field: 'quantity', label: 'Qty' })
    if (hasField('notes')) cols.push({ field: 'notes', label: 'Notes' })
    if (viewingSharedSpace?.permission === 'edit') cols.push({ field: 'actions', label: 'Actions' })
    return cols
  }, [sharedSpaceItems, viewingSharedSpace])

  const sharedGridTemplate = useMemo(() =>
    sharedTableColumns.map(col => {
      if (col.field === 'name') return '2fr'
      if (col.field === 'actions') return '130px'
      if (col.field === 'quantity') return '56px'
      if (col.field === 'notes') return '2fr'
      return '1fr'
    }).join(' ')
  , [sharedTableColumns])

  // ── Render ─────────────────────────────────────────────────────────────────
  return (
    <div className="inventory-workspace">

      {/* Header */}
      <div className={`inventory-page-header${selectedSpace ? " refresh-space-heading" : ""}`}>
        {selectedSpace && <ResourceArt tile id={serverSpaces.find(s => s.name === selectedSpace)?.id ?? selectedSpace}><Boxes size={24} /></ResourceArt>}
        <div>
          {selectedSpace && !viewingSharedSpace && (          <button
            type="button"
            onClick={() => { const selected=activeInventory(); if(selected){router.push(worldHref(selected.workspace.world_key || selected.workspace.organization_id || 'personal','spaces'));return;} setSelectedSpace(null); setViewingSharedSpace(null); setCategoryFilter(''); setQuery(''); }}
            style={{ fontSize: 13, color: 'var(--text-secondary)', background: 'transparent', border: 'none', cursor: 'pointer', letterSpacing: '-0.01em', marginBottom: 20, padding: 0, fontFamily: FONT }}
          >
            ← My Spaces
          </button>)}
          <h1>{viewingSharedSpace?.spaceName ?? (selectedSpace ? selectedSpace : props.mode === 'home' ? 'Home' : props.mode === 'spaces' ? 'Spaces' : 'Items')}</h1>
          {selectedSpace && !loading && !inventoryReadError && <div className="refresh-space-summary"><p>{(itemsBySpace[selectedSpace] ?? []).length} items</p><SpaceInfoLine
            units={(itemsBySpace[selectedSpace] ?? []).reduce((sum, item) => sum + item.quantity, 0)}
            low={(itemsBySpace[selectedSpace] ?? []).filter(item => needsBuying(restock.plan[item.item_id], item.quantity)).length}
            addedAt={(itemsBySpace[selectedSpace] ?? []).map(item => item.created_at).filter(Boolean).sort()[0]}
            createdAt={serverSpaces.find(s => s.name === selectedSpace)?.created_at} /></div>}
        </div>
        {!selectedSpace && !viewingSharedSpace && canEdit && (
          <div className="product-actions">
            {props.mode === "inventory" && <Link href="/scan" className="product-button primary">Add items</Link>}
            {!activeInventory() && <button
              type="button"
              onClick={() => { setJoinSpaceError(null); setJoinSpaceOpen(true); }}
              className="product-button"
            >
              Join
            </button>}
            <button
              type="button"
              onClick={() => setCreateSpaceOpen(true)}
              className={`product-button${props.mode === "spaces" ? " primary" : ""}`}
            >
              New Space
            </button>
          </div>
        )}
      </div>

      {props.mode === 'home' && !selectedSpace && (
        <>
          <form className="home-command" onSubmit={openAssist}>
            <Search size={18} aria-hidden="true" />
            <input value={homePrompt} onChange={(event) => setHomePrompt(event.target.value)} placeholder="Ask about your inventory" aria-label="Ask FindEZ" />
            <button disabled={!canEdit} type="button" className="home-command-capture" onClick={() => router.push('/scan')}><Camera size={17} />Capture</button>
            <button type="submit" className="home-command-submit" disabled={!homePrompt.trim()}>Ask<ArrowRight size={16} /></button>
          </form>

          <section className="home-attention" aria-label="Needs your attention">
            <div className="home-section-label"><h2>Needs your attention</h2></div>
            {lowStockCount === 0 && overdueCount === 0 && pendingReviewCount === 0 ? (
              <p className="home-quiet">Nothing needs your attention.</p>
            ) : (
              <div className="home-attention-row">
                {pendingReviewCount > 0 && <Link href="/review"><strong>{pendingReviewCount}</strong><span>uncertain capture{pendingReviewCount === 1 ? '' : 's'} to review</span><ArrowRight size={15} /></Link>}
                {overdueCount > 0 && <Link href="/checkout"><strong>{overdueCount}</strong><span>overdue check-out{overdueCount === 1 ? '' : 's'}</span><ArrowRight size={15} /></Link>}
                {lowStockCount > 0 && <Link href="/restock"><strong>{lowStockCount}</strong><span>low-stock item{lowStockCount === 1 ? '' : 's'}</span><ArrowRight size={15} /></Link>}
              </div>
            )}
          </section>
        </>
      )}

      {/* Global search bar */}
      {!selectedSpace && props.mode !== 'home' && (
        <div className="inventory-search-control">
          <Search size={15} />
          <input
            aria-label="Search items by name, category, or description" placeholder="Search items"
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            className="spaces-search"
          />
        </div>
      )}

      {inventoryReadError && <InventoryReadError message={inventoryReadError} loading={loading} onRetry={() => void load()} />}
      {error ? <p style={{ fontSize: 13, color: 'var(--danger-ink)', marginBottom: 12 }}>{error}</p> : null}
      {success ? <p role="status" style={{ fontSize: 13, color: 'var(--success-ink)', marginBottom: 12 }}>{success}</p> : null}

      {!selectedSpace && props.mode !== 'home' && !showInventoryTable && initSettled && !loading && !inventoryReadError && (
        <InventoryStats items={allItems} spaces={spaces} lowStock={lowStockCount} />
      )}

      {/* ── Search results ──────────────────────────────────────────────── */}
      {showInventoryTable ? (
        <div>
          {props.mode === 'inventory' && (
            <div className={toolbarStyles.filters}>
              <label htmlFor="inventory-category">Category</label>
              <select id="inventory-category" className="product-select" value={categoryFilter} onChange={event => setCategoryFilter(event.target.value)}>
                <option value="">All categories</option>
                {categories.map(category => <option key={category} value={category}>{category}</option>)}
              </select>
              {categoryFilter && <button type="button" className="product-button" onClick={() => setCategoryFilter('')}>Clear filter</button>}
            </div>
          )}
          <p style={{ fontSize: 13, color: 'var(--text-secondary)', marginBottom: 16 }}>{visibleItems.length} {query.trim() ? 'matching' : ''} item{visibleItems.length === 1 ? '' : 's'}</p>
          <div className={toolbarStyles.tableHeader}>
            {['Item', 'Category', 'Qty', 'Space'].map((h) => (
              <div key={h} style={thStyle}>{h}</div>
            ))}
          </div>
          {(visibleItems ?? []).map((item) => (
            <div key={item.item_id} className={toolbarStyles.tableRow}>
              <div style={{ minWidth: 0, display: 'flex', alignItems: 'center', gap: 10 }}>
                {!item.image_url && <span className="refresh-item-tile resource-art g-slate"><Boxes size={18} aria-hidden="true" /></span>}{item.image_url && <Image unoptimized width={42} height={42} src={privateImageSrc(item.image_url, accountId)} alt="" style={{ width: 42, height: 42, objectFit: 'cover', borderRadius: 6, flexShrink: 0 }} />}
                <div style={{ minWidth: 0 }}>
                  <button type="button" style={{ textAlign: "left", background: "transparent", border: 0, padding: 0, fontSize: 13, fontWeight: 590, color: "var(--text-primary)" }} onClick={() => setDetailItem(item)}>{itemDisplayName(item)}</button>
                  {itemDisplayDescription(item) && <div style={{ marginTop: 3, fontSize: 11, color: 'var(--text-secondary)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>{itemDisplayDescription(item)}</div>}
                </div>
              </div>
              <div><small className={toolbarStyles.fieldLabel}>Category</small><span style={{ fontSize: 11, padding: '2px 8px', background: 'var(--light-raised)', borderRadius: 99, color: 'var(--text-secondary)' }}>{item.category}</span></div>
              <div style={{ fontSize: 13, fontWeight: 590, color: needsBuying(restock.plan[item.item_id], item.quantity) ? 'var(--warning-ink)' : 'var(--text-primary)' }}><small className={toolbarStyles.fieldLabel}>Qty</small>{item.quantity}</div>
              <div style={{ fontSize: 12, color: 'var(--text-secondary)' }}><small className={toolbarStyles.fieldLabel}>Space</small>{spaceNameForItem(item, spaceIndex)}</div>
            </div>
          ))}
          {visibleItems.length === 0 ? (
            <div style={{ fontSize: 13, color: 'var(--text-muted)', textAlign: 'center', padding: '40px 0' }}>No matching items found.</div>
          ) : null}
        </div>

      /* ── Space detail view ──────────────────────────────────────────── */
      ) : viewingSharedSpace ? (
        <div>
          <button
            onClick={() => { setViewingSharedSpace(null); setSharedSpaceItems([]); setSharedSpaceSearch(''); setExpandedSharedItemId(null) }}
            style={{ fontSize: 12, color: 'var(--text-secondary)', background: 'transparent', border: 'none', cursor: 'pointer', padding: 0, marginBottom: 20, fontFamily: FONT, letterSpacing: '-0.01em' }}>
            ← My Spaces
          </button>

          <div style={{ fontSize: 12, color: 'var(--text-secondary)', marginBottom: 20, display: 'flex', gap: 16, alignItems: 'center' }}>
            <span>{sharedSpaceLoading ? '…' : `${sharedSpaceItems.length} items`}</span>
            <span style={{ color: 'var(--text-muted)' }}>·</span>
            <span>{viewingSharedSpace.permission === 'edit' ? 'Can edit' : 'View only'}</span>
            <span style={{ color: 'var(--text-muted)' }}>·</span>
            <span>{viewingSharedSpace.isOwned ? 'Shared by you' : 'Joined space'}</span>
          </div>

          {/* Toolbar */}
          <div style={{ display: 'flex', flexWrap: 'wrap' as const, gap: 8, marginBottom: 20, alignItems: 'center' }}>
            {viewingSharedSpace.permission === 'edit' && (
              <>
                <label style={{ ...toolbarBtnStyle, display: 'inline-flex', alignItems: 'center', userSelect: 'none' as const }}>
                  Upload Image
                  <input
                    type="file"
                    accept="image/*"
                    style={{ display: 'none' }}
                    onChange={async e => {
                      const file = e.target.files?.[0]
                      if (!file) return
                      const t = token || await refreshToken()
                      if (!t) return
                      try {
                        const res = await extractFromImageMulti({ token: t, file })
                        if (res.items?.length) {
                          const located = res.items.map((item) => ({ ...item, location: viewingSharedSpace.spaceName }));
                          const uncertain = located.filter((item) => item.scan_evidence?.needs_review);
                          const ready = located.filter((item) => !item.scan_evidence?.needs_review);
                          for (const item of uncertain) {
                            if (!item.review_id) throw new Error('Uncertain capture was not stored safely.');
                            if (item.review_status !== 'pending' && item.review_status !== 'preview') throw new Error('This photo was already reviewed. Take a new photo to capture it again.');
                            await updateReviewItem({ token: t, reviewId: item.review_id, item });
                          }
                          if (ready.length) await bulkCreate({ token: t, items: ready });
                          if (uncertain.length) {
                            setPendingReviewCount((count) => Math.max(count, uncertain.length));
                            setSuccess(`${uncertain.length} uncertain item${uncertain.length === 1 ? '' : 's'} saved in Review.`);
                          }
                          await loadSharedSpace(viewingSharedSpace.shareId)
                        }
                      } catch (err) {
                        console.error('Upload failed:', err)
                      }
                    }}
                  />
                </label>
                <button type="button" onClick={() => openSpreadsheet(viewingSharedSpace.spaceName)} style={toolbarBtnStyle}>Import Spreadsheet</button>
                <button type="button" onClick={() => setScanOpen(true)} style={toolbarBtnStyle}>Scan Barcode</button>
                <button type="button" onClick={() => { setDraft((d) => ({ ...d, location: viewingSharedSpace.spaceName })); setCreateOpen(true); }} style={toolbarBtnStyle}>+ Add Item</button>
              </>
            )}
            <button type="button" onClick={() => openShare(viewingSharedSpace.spaceName)} style={toolbarBtnStyle}>Share Space</button>
            {viewingSharedSpace.permission === 'view' && (
              <span style={{ fontSize: 11, color: 'var(--text-muted)', alignSelf: 'center', marginLeft: 4 }}>View only — contact the owner to make changes</span>
            )}
          </div>

          {viewingSharedSpace.permission === "edit" && <PhotoScanHint />}
          {/* Search bar */}
          <input
            placeholder="Search items…"
            value={sharedSpaceSearch}
            onChange={e => setSharedSpaceSearch(e.target.value)}
            style={{ width: '100%', background: 'var(--surf2)', border: '1px solid var(--line)', borderRadius: 8, padding: '9px 14px', fontSize: 13, color: 'var(--text-primary)', outline: 'none', fontFamily: FONT, letterSpacing: '-0.01em', marginBottom: 12, boxSizing: 'border-box' as const }}
          />

          {/* Loading skeleton */}
          {sharedSpaceLoading && (
            <div style={{ display: 'flex', flexDirection: 'column' as const, gap: 8, marginTop: 16 }}>
              {[1,2,3,4].map(i => (
                <div key={i} className="skeleton" style={{ height: 44, borderRadius: 8 }} />
              ))}
            </div>
          )}

          {!sharedSpaceLoading && sharedSpaceItems.length > 0 && (
            <>
              {/* Category filter pills */}
              <div style={{ display: 'flex', flexWrap: 'wrap' as const, gap: 6, marginBottom: 16 }}>
                <button
                  onClick={() => setSharedCategoryFilter('')}
                  style={{ background: sharedCategoryFilter === '' ? 'var(--light-raised)' : 'var(--surf2)', color: sharedCategoryFilter === '' ? 'var(--text-primary)' : 'var(--text-secondary)', border: sharedCategoryFilter === '' ? '1px solid var(--light-line)' : '1px solid var(--surf2)', borderRadius: 99, padding: '4px 12px', fontSize: 11, cursor: 'pointer', fontFamily: FONT }}>
                  All
                </button>
                {sharedCategories.map(cat => (
                  <button
                    key={cat}
                    onClick={() => setSharedCategoryFilter(cat)}
                    style={{ background: sharedCategoryFilter === cat ? 'var(--light-raised)' : 'var(--surf2)', color: sharedCategoryFilter === cat ? 'var(--text-primary)' : 'var(--text-secondary)', border: sharedCategoryFilter === cat ? '1px solid var(--light-line)' : '1px solid var(--surf2)', borderRadius: 99, padding: '4px 12px', fontSize: 11, cursor: 'pointer', fontFamily: FONT }}>
                    {cat}
                  </button>
                ))}
              </div>

              {/* Dynamic header row */}
              <div className="refresh-table-heading" style={{ display: 'grid', gridTemplateColumns: sharedGridTemplate, gap: 12, paddingBottom: 10, borderBottom: '1px solid var(--line)' }}>
                {sharedTableColumns.map(col => (
                  <div key={col.field} style={{ fontSize: 10, fontWeight: 500, letterSpacing: '0.07em', textTransform: 'uppercase' as const, color: 'var(--text-secondary)' }}>{col.label}</div>
                ))}
              </div>

              {/* Item rows */}
              {filteredSharedItems.map((item: any) => (
                <React.Fragment key={item.item_id}>
                  <div className="inventory-row" style={{ display: 'grid', gridTemplateColumns: sharedGridTemplate, gap: 12, padding: '11px 12px', borderBottom: '1px solid var(--line)', alignItems: 'center' }}>
                    {sharedTableColumns.map(col => {
                      if (col.field === 'name') return (
                        <div
                          key="name"
                          onClick={() => setExpandedSharedItemId(expandedSharedItemId === item.item_id ? null : item.item_id)}
                          style={{ display: 'flex', alignItems: 'center', gap: 9, minWidth: 0, fontSize: 13, fontWeight: 510, color: 'var(--text-primary)', letterSpacing: '-0.015em', cursor: 'pointer', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' as const }}
                          title="Click to see all details"
                        >
                          {!item.image_url && <span className="refresh-item-tile resource-art g-slate"><Boxes size={18} aria-hidden="true" /></span>}{item.image_url && <Image unoptimized width={38} height={38} src={privateImageSrc(item.image_url, accountId)} alt="" style={{ width: 38, height: 38, borderRadius: 6, objectFit: 'cover', flexShrink: 0 }} />}
                          <span style={{ overflow: 'hidden', textOverflow: 'ellipsis' }}>{itemDisplayName(item)}</span>
                        </div>
                      )
                      if (col.field === 'actions') return (
                        <div key="actions" style={{ display: 'flex', justifyContent: 'flex-end' }}>
                          <DropdownMenu>
                            <DropdownMenuTrigger asChild>
                              <button type="button" aria-label={`Actions for ${item.name}`} style={itemActionsTriggerStyle}>
                                <MoreHorizontal size={17} aria-hidden="true" />
                              </button>
                            </DropdownMenuTrigger>
                            <DropdownMenuContent align="end">
                              <DropdownMenuItem onSelect={() => { openEdit(item as InventoryItem); setExpandedSharedItemId(null); }}>Edit item</DropdownMenuItem>
                              <DropdownMenuItem onSelect={() => void handleUpdateItem(item.item_id, { quantity: item.quantity + 1 })}>Add one</DropdownMenuItem>
                              <DropdownMenuItem disabled={item.quantity === 0} onSelect={() => void handleUpdateItem(item.item_id, { quantity: Math.max(0, item.quantity - 1) })}>Remove one</DropdownMenuItem>
                              <DropdownMenuItem disabled={item.quantity === 0} onSelect={() => void handleUpdateItem(item.item_id, { quantity: 0 })}>Mark out of stock</DropdownMenuItem>
                              <DropdownMenuSeparator />
                              <DropdownMenuItem variant="destructive" onSelect={() => void handleDeleteSharedItem(item.item_id)}>Delete item</DropdownMenuItem>
                            </DropdownMenuContent>
                          </DropdownMenu>
                        </div>
                      )
                      if (col.field === 'quantity') return (
                        <div key="quantity" style={{ fontSize: 13, fontWeight: 590, color: needsBuying(restock.plan[item.item_id], item.quantity) ? 'var(--warning-ink)' : 'var(--text-primary)' }}>
                          {item.quantity}
                        </div>
                      )
                      if (col.field === 'category') return (
                        <div key="category">
                          <span style={{ fontSize: 11, padding: '2px 8px', background: 'var(--surf2)', border: '1px solid var(--line)', borderRadius: 99, color: 'var(--text-secondary)' }}>
                            {item.category}
                          </span>
                        </div>
                      )
                      if (col.field === 'part_number') return (
                        <div key="part_number" style={{ fontSize: 11, color: 'var(--text-secondary)', fontFamily: "'SF Mono', ui-monospace, monospace", overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' as const }}>
                          {itemDisplayDescription(item) ?? '—'}
                        </div>
                      )
                      if (col.field === 'notes') return (
                        <div key="notes" style={{ fontSize: 11, color: 'var(--text-secondary)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' as const }} title={item.notes ?? ''}>
                          {item.notes ?? '—'}
                        </div>
                      )
                      const value = col.field === 'purchase_source' ? purchaseSource(item) : item[col.field]
                      return (
                        <div key={col.field} style={{ fontSize: 12, color: 'var(--text-secondary)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' as const }}>
                          {value != null ? String(value) : '—'}
                        </div>
                      )
                    })}
                  </div>

                  {/* Expanded detail panel */}
                  {expandedSharedItemId === item.item_id && (
                    <Dialog open onOpenChange={open => { if (!open && !detailEditing) setExpandedSharedItemId(null); }}><DialogContent className="workspace-dialog refresh-item-panel item-info-panel" aria-describedby={undefined}><DialogTitle>{item.name}</DialogTitle>
                      <ItemDetails showTitle={false} showClose item={item as InventoryItem} context={{kind: "shared", shareId: viewingSharedSpace.shareId}} canEdit={viewingSharedSpace.permission === "edit"} onEditingChange={setDetailEditing} onChanged={next => setSharedSpaceItems(current => current.map(i => i.item_id === next.item_id ? next : i))} />
                      <div className="item-info-actions"><button disabled={viewingSharedSpace.permission !== "edit"} onClick={() => void checkOut(item as InventoryItem)}>Check out</button><button onClick={() => void showCheckoutHistory(item as InventoryItem)}>History</button></div>
                    </DialogContent></Dialog>
                  )}
                </React.Fragment>
              ))}
            </>
          )}

          {!sharedSpaceLoading && sharedSpaceItems.length === 0 && (
            <div style={{ textAlign: 'center', padding: '48px 24px', background: 'var(--surf2)', borderRadius: 12, border: '1px dashed var(--line)' }}>
              <div style={{ fontSize: 13, fontWeight: 590, color: 'var(--text-primary)', marginBottom: 6 }}>No items in this space yet</div>
              <div style={{ fontSize: 12, color: 'var(--text-muted)' }}>
                {viewingSharedSpace?.permission === 'edit' ? 'Use the toolbar above to add items.' : "The owner hasn't added any items yet."}
              </div>
            </div>
          )}
        </div>

      ) : selectedSpace ? (
        <div>
          {orderSpace && isPack(orderSpace.demo_pack) && accountId &&
            <DemoAsk key={accountId + orderSpace.id} pack={orderSpace.demo_pack} spaceId={orderSpace.id}
              accountId={accountId} onRemove={canDeleteSpace() ? () => void onDeleteSpace(orderSpace) : undefined} />}


          {/* Toolbar */}
          <div className="refresh-space-actions" style={{ display: 'flex', flexWrap: 'wrap', gap: 8, marginTop: 20, marginBottom: 20 }}>
            {canEdit && <>
            <label style={{ ...toolbarBtnStyle, display: 'inline-flex', alignItems: 'center', userSelect: 'none' }}>
              Upload Image
              <input
                ref={uploadImageRef}
                type="file"
                accept="image/*"
                style={{ display: 'none' }}
                onChange={(e) => { const f = e.target.files?.[0]; if (f) void onExtractMultiImage(f); }}
              />
            </label>
            <button type="button" onClick={() => openSpreadsheet(selectedSpace ?? '')} style={toolbarBtnStyle}>Import Spreadsheet</button>
            <button type="button" onClick={() => { setScanOpen(true); }} style={toolbarBtnStyle}>Scan Barcode</button>
            <button type="button" onClick={() => { setDraft((d) => ({ ...d, location: selectedSpace })); setCreateOpen(true); }} style={toolbarBtnStyle}>+ Add Item</button>
            {!activeInventory()?.team_id && <button type="button" onClick={() => { openShare(selectedSpace); }} style={toolbarBtnStyle}>Share Space</button>}
            </>}
            {orderOrg && orderSpace && <Link href={`/worlds/${encodeURIComponent(orderOrg)}?view=labels&space=${encodeURIComponent(orderSpace.id)}`} style={toolbarBtnStyle}>Print labels</Link>}
            {ordersHref && <Link href={ordersHref} style={toolbarBtnStyle}>{canEdit ? "Import orders" : "View orders"}</Link>}
            <button type="button" onClick={() => exportCsv(visibleItems, selectedSpace || 'findez-inventory', showImportedSheet)} style={toolbarBtnStyle}><Download size={14} />Export CSV</button>
          </div>

          {importedSheet && <>
            <div className={sheetStyles.switcher} role="group" aria-label="Space view">
              <button type="button" style={toolbarBtnStyle} aria-pressed={showImportedSheet} onClick={() => setInventoryViewSpace(null)}>Imported spreadsheet</button>
              <button type="button" style={toolbarBtnStyle} aria-pressed={!showImportedSheet} onClick={() => setInventoryViewSpace(selectedSpace)}>Inventory</button>
            </div>
            {showImportedSheet && <p className={sheetStyles.hint}>
              {importedSheet.filename}{importedSheet.sheet ? ` / ${importedSheet.sheet}` : ''}. Original imported values, including quantities and order statuses. Stock edits are shown in Inventory. Scroll sideways to see all columns. Export CSV uses this view and the current filters.
            </p>}
          </>}
          {canEdit && <PhotoScanHint />}
          {intelligenceEnabled && <InventoryEnrichmentLink />}

          {/* Space search + category pills */}
          <div style={{ display: 'flex', flexWrap: 'wrap', gap: 10, marginBottom: 12 }}>
            <input
              placeholder="Search items…"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              style={{ flex: 1, minWidth: 200, background: 'var(--light-panel)', border: '1px solid var(--light-line)', borderRadius: 8, padding: '9px 14px', color: 'var(--text-primary)', fontSize: 13, outline: 'none', fontFamily: FONT }}
            />
          </div>
          <div className="refresh-segments" style={{ display: 'flex', flexWrap: 'wrap', gap: 6, marginBottom: 18 }}>
            <button
              type="button"
              onClick={() => setCategoryFilter('')}
              aria-pressed={categoryFilter === ''}
              style={{ background: categoryFilter === '' ? 'var(--light-raised)' : 'var(--light-panel)', color: categoryFilter === '' ? 'var(--text-primary)' : 'var(--text-secondary)', border: categoryFilter === '' ? '1px solid var(--light-line)' : '1px solid var(--light-line)', borderRadius: 99, padding: '4px 12px', fontSize: 11, cursor: 'pointer', fontFamily: FONT }}
            >All</button>
            {(categories ?? []).map((cat) => (
              <button
                key={cat}
                type="button"
                onClick={() => setCategoryFilter(cat)}
                aria-pressed={categoryFilter === cat}
                style={{ background: categoryFilter === cat ? 'var(--light-raised)' : 'var(--light-panel)', color: categoryFilter === cat ? 'var(--text-primary)' : 'var(--text-secondary)', border: categoryFilter === cat ? '1px solid var(--light-line)' : '1px solid var(--light-line)', borderRadius: 99, padding: '4px 12px', fontSize: 11, cursor: 'pointer', fontFamily: FONT }}
              >{cat}</button>
            ))}
          </div>

          {/* Items table */}
          {inventoryReadError && visibleItems.length === 0 ? null : visibleItems.length === 0 && !loading ? (
            <div style={{ textAlign: 'center', padding: '48px 24px', background: 'var(--light-panel)', borderRadius: 12, border: '1px dashed var(--light-line-strong)' }}>
              <p style={{ fontSize: 13, color: 'var(--text-secondary)', margin: '0 0 4px' }}>{query.trim() || categoryFilter ? 'No matching items in this Space' : 'No items in this space yet'}</p>
              {query.trim() || categoryFilter ? <p style={{ fontSize: 12, color: 'var(--text-muted)', margin: 0 }}>Try another search or clear the filters.</p> : canEdit && <p style={{ fontSize: 12, color: 'var(--text-muted)', margin: 0 }}>Use the toolbar above to add items</p>}
            </div>
          ) : (
            <div className={showImportedSheet ? sheetStyles.scroll : undefined} tabIndex={showImportedSheet ? 0 : undefined} role={showImportedSheet ? "region" : undefined} aria-label={showImportedSheet ? "Original spreadsheet columns" : undefined}>
            <div className={showImportedSheet ? sheetStyles.table : "refresh-inventory-table"}>
              <div className="refresh-table-heading" style={{ display: 'grid', gridTemplateColumns: gridTemplate, gap: 12, paddingBottom: 10, borderBottom: '1px solid var(--line)' }}>
                {tableColumns.map(col => (
                  <div key={col.field} style={{ fontSize: 10, fontWeight: 500, letterSpacing: '0.07em', textTransform: showImportedSheet ? 'none' as const : 'uppercase' as const, color: 'var(--text-secondary)' }}>
                    {col.label}
                  </div>
                ))}
              </div>
              {(visibleItems ?? []).map((item) => (
                <React.Fragment key={item.item_id}>
                  <div id={`inventory-item-${item.item_id}`} className="inventory-row" style={{ display: 'grid', gridTemplateColumns: gridTemplate, gap: 12, padding: '11px 12px', borderBottom: '1px solid var(--line)', alignItems: 'center' }}>
                    {tableColumns.map(col => {
                      if (col.field.startsWith('import:')) {
                        const index = Number(col.field.slice(7));
                        const value = importedCellText(item.import_data?.fields?.[index]?.value);
                        return <div key={col.field} className={sheetStyles.cell}>
                          {index === 0 ? <button type="button" className={sheetStyles.open} onClick={() => setExpandedItemId(item.item_id)} aria-label={`Open item ${item.name}`}>{value || '\u00a0'}</button> : value}
                        </div>;
                      }
                      if (col.field === 'actions') return (
                        <div key="actions" style={{ display: 'flex', justifyContent: 'flex-end' }}>
                          <DropdownMenu>
                            <DropdownMenuTrigger asChild>
                              <button type="button" aria-label={`Actions for ${item.name}`} disabled={loading} style={itemActionsTriggerStyle}>
                                <MoreHorizontal size={17} aria-hidden="true" />
                              </button>
                            </DropdownMenuTrigger>
                            <DropdownMenuContent align="end">
                              <DropdownMenuItem onSelect={() => openEdit(item)}>Edit item</DropdownMenuItem>
                              <DropdownMenuItem onSelect={() => router.push(`/labels?item=${encodeURIComponent(item.item_id)}`)}>Print part label</DropdownMenuItem>
                              <DropdownMenuItem onSelect={() => void onUpdateItem(item.item_id, { quantity: item.quantity + 1 })}>Add one</DropdownMenuItem>
                              <DropdownMenuItem disabled={item.quantity === 0} onSelect={() => void onUpdateItem(item.item_id, { quantity: Math.max(0, item.quantity - 1) })}>Remove one</DropdownMenuItem>
                              <DropdownMenuItem disabled={item.quantity === 0} onSelect={() => void onUpdateItem(item.item_id, { quantity: 0 })}>Mark out of stock</DropdownMenuItem>
                              <DropdownMenuSeparator />
                              <DropdownMenuItem variant="destructive" onSelect={() => void onDelete(item.item_id)}>Delete item</DropdownMenuItem>
                            </DropdownMenuContent>
                          </DropdownMenu>
                        </div>
                      )
                      if (col.field === 'name') return (
                        <div
                          key="name"
                          onClick={() => setExpandedItemId(expandedItemId === item.item_id ? null : item.item_id)}
                          style={{ display: 'flex', alignItems: 'center', gap: 9, minWidth: 0, fontSize: 13, fontWeight: 510, color: 'var(--text-primary)', letterSpacing: '-0.015em', cursor: 'pointer', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' as const }}
                          title="Click to expand"
                        >
                          {!item.image_url && <span className="refresh-item-tile resource-art g-slate"><Boxes size={18} aria-hidden="true" /></span>}{item.image_url && <Image unoptimized width={38} height={38} src={privateImageSrc(item.image_url, accountId)} alt="" style={{ width: 38, height: 38, borderRadius: 6, objectFit: 'cover', flexShrink: 0 }} />}
                          <span style={{ overflow: 'hidden', textOverflow: 'ellipsis' }}>{itemDisplayName(item)}</span>
                        </div>
                      )
                      if (col.field === 'quantity') return (
                        <div key="quantity" style={{ fontSize: 13, fontWeight: 590, color: needsBuying(restock.plan[item.item_id], item.quantity) ? 'var(--warning-ink)' : 'var(--text-primary)' }}>
                          {item.quantity}
                        </div>
                      )
                      if (col.field === 'category') return (
                        <div key="category">
                          <span style={{ fontSize: 11, padding: '2px 8px', background: 'var(--surf2)', border: '1px solid var(--line)', borderRadius: 99, color: 'var(--text-secondary)' }}>
                            {item.category}
                          </span>
                        </div>
                      )
                      if (col.field === 'part_number') return (
                        <div key="part_number" style={{ fontSize: 11, color: 'var(--text-secondary)', fontFamily: "'SF Mono', ui-monospace, monospace", overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' as const }}>
                          {itemDisplayDescription(item) ?? '—'}
                        </div>
                      )
                      if (col.field === 'notes') return (
                        <div key="notes" style={{ fontSize: 11, color: 'var(--text-secondary)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' as const }} title={item.notes ?? ''}>
                          {item.notes ?? '—'}
                        </div>
                      )
                      const value = col.field === 'purchase_source' ? purchaseSource(item) : (item as unknown as Record<string, unknown>)[col.field]
                      return (
                        <div key={col.field} style={{ fontSize: 12, color: 'var(--text-secondary)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' as const }}>
                          {value != null ? String(value) : '—'}
                        </div>
                      )
                    })}
                  </div>
                  {expandedItemId === item.item_id && (
                    <Dialog open onOpenChange={open => { if (!open && !detailEditing) setExpandedItemId(null); }}><DialogContent className="workspace-dialog refresh-item-panel item-info-panel" aria-describedby={undefined}><DialogTitle>{item.name}</DialogTitle>
                      <ItemDetails showTitle={false} showClose item={item} canEdit={canEdit} onEditingChange={setDetailEditing} onChanged={next => { setAllItems(current => current.map(i => i.item_id === next.item_id ? next : i)); setItems(current => current.map(i => i.item_id === next.item_id ? next : i)); }} />
                    </DialogContent></Dialog>
                  )}
                </React.Fragment>
              ))}
            </div>
            </div>
          )}
        </div>

      /* ── Spaces grid ────────────────────────────────────────────────── */
      ) : !initSettled || loading ? (
        <div className="inventory-space-grid">
          {[1, 2, 3, 4].map((i) => (
            <div key={i} className="skeleton" style={{ height: 110, borderRadius: 12 }} />
          ))}
        </div>
      ) : (
        <>
        {spacesLoadError && (
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', background: 'var(--surf2)', border: '1px solid var(--line2)', borderRadius: 10, padding: '10px 16px', marginBottom: 12, marginTop: 8 }}>
            <span style={{ fontSize: 13, color: 'var(--warning-ink)' }}>{spacesLoadError}</span>
            <button
              type="button"
              onClick={() => void retryLoadSpaces()}
              style={{ fontSize: 12, color: 'var(--warning-ink)', background: 'var(--surf2)', border: '1px solid var(--line2)', borderRadius: 7, padding: '4px 12px', cursor: 'pointer', flexShrink: 0, marginLeft: 12 }}
            >
              Retry
            </button>
          </div>
        )}
        {props.mode !== 'spaces' && <div className="inventory-section-heading"><div><h2>Spaces</h2></div><span>{spaces.length}</span></div>}
        <div className="inventory-space-list">
          {(spaces ?? []).map((space) => {
            const spaceObj = serverSpaces.find((s) => s.name === space) ?? null;
            const itemsInSpace = itemsBySpace[space] ?? [];
            const lowStock = itemsInSpace.filter((item) => needsBuying(restock.plan[item.item_id], item.quantity)).length;
            return (
              <div
                key={space}
                className="inventory-space-card"
                role="button" tabIndex={0} aria-label={`Open Space ${space}`}
                onKeyDown={event => { if (event.target === event.currentTarget && (event.key === "Enter" || event.key === " ")) { event.preventDefault(); openSpace(space); } }}
                onClick={() => openSpace(space)}
              >
                <ResourceArt id={spaceObj?.id ?? `${activeInventory()?.inventory_id ?? ""}:${space}`}>{itemsInSpace.length} items</ResourceArt>
                <span className="space-card-icon"><Boxes size={17} /></span>
                <div className="space-card-copy">
                  <strong>{space}</strong>
                  {spaceObj?.demo_pack && <small>Sample inventory</small>}
                  <SpaceInfoLine units={itemsInSpace.reduce((sum, item) => sum + item.quantity, 0)} low={lowStock} addedAt={itemsInSpace.map(item => item.created_at).filter(Boolean).sort()[0]} createdAt={spaceObj?.created_at} />
                </div>
                <div className="space-card-actions">
                  {/* Upload image */}
                  {canEdit && <label
                    style={{ width: 24, height: 24, borderRadius: '50%', background: 'transparent', border: 'none', color: 'var(--text-muted)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer', transition: 'color 120ms', flexShrink: 0 }}
                    onClick={(e) => e.stopPropagation()}
                    onMouseEnter={(e) => { (e.currentTarget as HTMLElement).style.color = 'var(--text-secondary)'; }}
                    onMouseLeave={(e) => { (e.currentTarget as HTMLElement).style.color = 'var(--text-muted)'; }}
                  >
                    <UploadCloud size={14} />
                    <input
                      type="file"
                      accept="image/*"
                      style={{ display: 'none' }}
                      onChange={(e) => { const f = e.target.files?.[0]; if (f) void onExtractMultiImage(f, space); }}
                    />
                  </label>}
                  {/* Share */}
                  {canEdit && !activeInventory()?.team_id && <button
                    type="button"
                    onClick={(e) => { e.stopPropagation(); openShare(space); }}
                    style={{ width: 24, height: 24, borderRadius: '50%', background: 'transparent', border: 'none', color: 'var(--text-muted)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer', transition: 'color 120ms', flexShrink: 0 }}
                    onMouseEnter={(e) => { (e.currentTarget as HTMLButtonElement).style.color = 'var(--text-secondary)'; }}
                    onMouseLeave={(e) => { (e.currentTarget as HTMLButtonElement).style.color = 'var(--text-muted)'; }}
                  >
                    <Share2 size={14} />
                  </button>}
                  {/* Rename/Delete only for canonical spaces that have a server record */}
                  {spaceObj && canEdit && (
                    <DropdownMenu>
                      <DropdownMenuTrigger asChild>
                        <button
                          type="button"
                          aria-label={`Actions for ${space}`}
                          onClick={(e) => e.stopPropagation()}
                          style={{ width: 24, height: 24, borderRadius: '50%', background: 'transparent', border: 'none', color: 'var(--text-muted)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer', transition: 'color 120ms', flexShrink: 0 }}
                          onMouseEnter={(e) => { (e.currentTarget as HTMLButtonElement).style.color = 'var(--text-secondary)'; }}
                          onMouseLeave={(e) => { (e.currentTarget as HTMLButtonElement).style.color = 'var(--text-muted)'; }}
                        >
                          <MoreHorizontal size={14} aria-hidden="true" />
                        </button>
                      </DropdownMenuTrigger>
                      <DropdownMenuContent align="end" side="top">
                        <DropdownMenuItem onSelect={() => void onRenameSpace(spaceObj)}>Rename space</DropdownMenuItem>
                        <DropdownMenuSeparator />
                        {canDeleteSpace() && <DropdownMenuItem variant="destructive" onSelect={() => void onDeleteSpace(spaceObj)}>Delete space</DropdownMenuItem>}
                      </DropdownMenuContent>
                    </DropdownMenu>
                  )}
                </div>
                <ChevronRight className="space-card-chevron" size={16} />
              </div>
            );
          })}
        </div>

        {activeOwnedShares.length > 0 && (
          <div style={{ marginTop: 32 }}>
            <div style={{ fontSize: 10, fontWeight: 510, letterSpacing: '0.08em', textTransform: 'uppercase' as const, color: 'var(--text-secondary)', marginBottom: 12 }}>
              Shared by me
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(220px, 1fr))', gap: 12 }}>
              {activeOwnedShares.map(share => (
                <Link
                  key={share.share_id ?? share.id}
                  href={`/sharing/${share.share_id ?? share.id}`}
                  style={{
                    display: 'block',
                    textDecoration: 'none',
                    background: 'var(--surf2)',
                    border: '1px solid var(--line)',
                    borderRadius: 12,
                    padding: '18px 20px',
                    transition: 'all 0.16s',
                    position: 'relative',
                  }}
                  onMouseEnter={e => { (e.currentTarget as HTMLElement).style.borderColor = 'var(--line2)'; (e.currentTarget as HTMLElement).style.transform = 'translateY(-1px)'; }}
                  onMouseLeave={e => { (e.currentTarget as HTMLElement).style.borderColor = 'var(--line)'; (e.currentTarget as HTMLElement).style.transform = ''; }}
                >
                  <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 8 }}>
                    <div style={{ fontSize: 14, fontWeight: 590, color: 'var(--text-primary)', letterSpacing: '-0.02em' }}>
                      {share.share_name}
                    </div>
                    <span style={{ fontSize: 10, padding: '2px 8px', borderRadius: 99, background: 'var(--surf2)', border: '1px solid var(--line2)', color: 'var(--success-ink)', flexShrink: 0, marginLeft: 8 }}>
                      shared
                    </span>
                  </div>
                  <div style={{ fontSize: 11, color: 'var(--text-secondary)', letterSpacing: '-0.005em' }}>
                    Code: <span style={{ fontFamily: "'SF Mono', ui-monospace, monospace", letterSpacing: '0.06em', color: 'var(--text-secondary)' }}>{share.share_code ?? share.code}</span>
                  </div>
                  <div style={{ fontSize: 11, color: 'var(--text-secondary)', marginTop: 3 }}>
                    {share.permission === 'edit' ? 'Can edit' : 'View only'}
                  </div>
                </Link>
              ))}
            </div>
          </div>
        )}

        {joinedShares.length > 0 && (
          <div style={{ marginTop: 24 }}>
            <div style={{ fontSize: 10, fontWeight: 510, letterSpacing: '0.08em', textTransform: 'uppercase' as const, color: 'var(--text-secondary)', marginBottom: 12 }}>
              Joined spaces
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(220px, 1fr))', gap: 12 }}>
              {joinedShares.map(share => (
                <Link
                  key={share.share_id ?? share.id ?? share.member_id}
                  href={`/sharing/${share.share_id ?? share.id}`}
                  style={{
                    display: 'block',
                    textDecoration: 'none',
                    background: 'var(--surf2)',
                    border: '1px solid var(--line)',
                    borderRadius: 12,
                    padding: '18px 20px',
                    transition: 'all 0.16s',
                  }}
                  onMouseEnter={e => { (e.currentTarget as HTMLElement).style.borderColor = 'var(--line2)'; (e.currentTarget as HTMLElement).style.transform = 'translateY(-1px)'; }}
                  onMouseLeave={e => { (e.currentTarget as HTMLElement).style.borderColor = 'var(--line)'; (e.currentTarget as HTMLElement).style.transform = ''; }}
                >
                  <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between', marginBottom: 8 }}>
                    <div style={{ fontSize: 14, fontWeight: 590, color: 'var(--text-primary)', letterSpacing: '-0.02em' }}>
                      {share.share_name}
                    </div>
                    <span style={{ fontSize: 10, padding: '2px 8px', borderRadius: 99, background: 'var(--surf2)', border: '1px solid var(--line2)', color: 'var(--copper)', flexShrink: 0, marginLeft: 8 }}>
                      joined
                    </span>
                  </div>
                  <div style={{ fontSize: 11, color: 'var(--text-secondary)', marginTop: 2 }}>
                    {share.permission === 'edit' ? '· Can edit' : '· View only'}
                  </div>
                  {share.owner && (
                    <div style={{ fontSize: 11, color: 'var(--text-muted)', marginTop: 2 }}>
                      by {share.owner}
                    </div>
                  )}
                </Link>
              ))}
            </div>
          </div>
        )}
        </>
      )}

      {/* ── Dialogs ───────────────────────────────────────────────────────── */}

      {/* New Space */}
      <Dialog open={createSpaceOpen} onOpenChange={(open) => { setCreateSpaceOpen(open); if (!open) { setCreateSpaceError(null); setNewSpaceName(''); } }}>
        <DialogContent className="findez-form-dialog" style={{ maxWidth: 560 }}>
          <DialogHeader>
            <DialogTitle>Create a Space</DialogTitle>
            <DialogDescription>A Space is a real location, like a room, cabinet, shelf, or parts bin.</DialogDescription>
          </DialogHeader>
          <div className="findez-form-body">
            <div className="findez-form-row">
              <label htmlFor="new-space-name">Name</label>
              <div><input id="new-space-name" value={newSpaceName} onChange={(e) => setNewSpaceName(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') void onCreateSpace(); }} placeholder="Fastener cabinet" autoFocus disabled={createSpaceLoading} /><small>Use the name people already use for this location.</small></div>
            </div>
            {createSpaceError && (
              <p className="findez-form-error">{createSpaceError}</p>
            )}
            <div className="findez-form-actions">
              <button className="product-button" type="button" onClick={() => { setCreateSpaceOpen(false); setCreateSpaceError(null); setNewSpaceName(''); }} disabled={createSpaceLoading}>Cancel</button>
              <button className="product-button primary" type="button" onClick={() => void onCreateSpace()} disabled={createSpaceLoading || !newSpaceName.trim()}>{createSpaceLoading ? 'Creating…' : 'Create Space'}</button>
            </div>
          </div>
        </DialogContent>
      </Dialog>

      {/* Join a shared space */}
      <Dialog open={joinSpaceOpen} onOpenChange={(open) => { setJoinSpaceOpen(open); if (!open) { setJoinSpaceError(null); setJoinCode(''); } }}>
        <DialogContent style={{ background: 'var(--light-panel)', border: '1px solid var(--light-line)', borderRadius: 4, padding: 28, maxWidth: 440 }}>
          <DialogHeader>
            <DialogTitle style={{ fontSize: 17, fontWeight: 620, letterSpacing: '-0.025em', color: 'var(--text-primary)' }}>Join a space</DialogTitle>
          </DialogHeader>
          <div style={{ marginTop: 16 }}>
            <p style={{ fontSize: 13, color: 'var(--text-secondary)', lineHeight: 1.5, margin: '0 0 16px' }}>Enter the 6-character code shared by the space owner.</p>
            <label style={labelStyle}>Join code</label>
            <input
              value={joinCode}
              onChange={(e) => { setJoinCode(e.target.value.toUpperCase().replace(/[^A-Z0-9]/g, '').slice(0, 6)); setJoinSpaceError(null); }}
              onKeyDown={(e) => { if (e.key === 'Enter') void onJoinSpace(); }}
              placeholder="ABC123"
              autoComplete="one-time-code"
              autoFocus
              disabled={joinSpaceLoading}
              style={{ ...inputStyle, letterSpacing: '0.16em', textTransform: 'uppercase', fontFamily: "'SF Mono', ui-monospace, monospace" }}
            />
            {joinSpaceError && <p role="alert" style={{ fontSize: 12, color: 'var(--danger-ink)', marginTop: 8, lineHeight: 1.4 }}>{joinSpaceError}</p>}
            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, marginTop: 20 }}>
              <button type="button" onClick={() => setJoinSpaceOpen(false)} style={cancelBtnStyle} disabled={joinSpaceLoading}>Cancel</button>
              <button type="button" onClick={() => void onJoinSpace()} style={{ ...primaryBtnStyle, opacity: joinSpaceLoading ? 0.6 : 1, cursor: joinSpaceLoading ? 'not-allowed' : 'pointer' }} disabled={joinSpaceLoading}>{joinSpaceLoading ? 'Joining…' : 'Join space'}</button>
            </div>
          </div>
        </DialogContent>
      </Dialog>

      {spaceCapture && accountId && <SpaceExtraction {...spaceCapture} accountId={accountId}
        onClose={() => setSpaceCapture(undefined)} onSaved={() => void load(token ?? undefined, query)}/>}
      {/* Spreadsheet import */}
      <Dialog open={spreadsheetOpen} onOpenChange={(open) => { setSpreadsheetOpen(open); if (!open) setSpreadsheetSpace(null); }}>
        <DialogContent style={{ background: 'var(--light-panel)', border: '1px solid var(--light-line)', borderRadius: 14, padding: 28, maxWidth: 600 }}>
          <DialogHeader>
            <DialogTitle style={{ fontSize: 16, fontWeight: 590, letterSpacing: '-0.025em', color: 'var(--text-primary)' }}>Import Spreadsheet</DialogTitle>
          </DialogHeader>
          {spreadsheetSpace ? (
            <SpreadsheetImportModal
              spaceName={spreadsheetSpace}
              spaceId={serverSpaces.find(s => s.name === spreadsheetSpace)?.id}
              token={token ?? ''}
              onSuccess={() => void load(token ?? undefined, query)}
            />
          ) : null}
        </DialogContent>
      </Dialog>

      {/* Barcode scan */}
      <Dialog open={scanOpen} onOpenChange={setScanOpen}>
        <DialogContent style={{ background: 'var(--light-panel)', border: '1px solid var(--line)', borderRadius: 16, padding: 28, maxWidth: 500, backdropFilter: 'blur(24px)' }}>
          <DialogHeader>
            <DialogTitle style={{ fontSize: 17, fontWeight: 590, letterSpacing: '-0.025em', color: 'var(--text-primary)', marginBottom: 4 }}>Scan Barcode</DialogTitle>
          </DialogHeader>
          <div style={{ marginTop: 16 }}>
            <div style={{ marginBottom: 8 }}>
              <label style={{ fontSize: 10, fontWeight: 510, letterSpacing: '0.08em', textTransform: 'uppercase' as const, color: 'var(--text-secondary)', marginBottom: 8, display: 'block' }}>Enter barcode manually</label>
              <div style={{ display: 'flex', gap: 8 }}>
                <input
                  value={barcodeInput}
                  onChange={(e) => setBarcodeInput(e.target.value)}
                  onKeyDown={(e) => { if (e.key === 'Enter' && barcodeInput.trim()) void onBarcode(barcodeInput.trim()); }}
                  placeholder="e.g. 012345678901"
                  style={{ flex: 1, background: 'var(--surf2)', border: '1px solid var(--line)', borderRadius: 8, padding: '10px 14px', fontSize: 13, color: 'var(--text-primary)', outline: 'none', fontFamily: FONT, letterSpacing: '-0.01em', transition: 'border-color 0.15s' }}
                  onFocus={e => { (e.currentTarget as HTMLElement).style.borderColor = 'var(--line2)'; }}
                  onBlur={e => { (e.currentTarget as HTMLElement).style.borderColor = 'var(--line)'; }}
                />
                <button
                  type="button"
                  onClick={() => { if (barcodeInput.trim()) void onBarcode(barcodeInput.trim()); }}
                  style={{ background: 'var(--primary-fill)', color: 'var(--primary-ink)', border: 'none', borderRadius: 8, padding: '10px 18px', fontSize: 13, fontWeight: 510, cursor: 'pointer', fontFamily: FONT, whiteSpace: 'nowrap' as const, transition: 'opacity 0.15s' }}
                  onMouseEnter={e => { (e.currentTarget as HTMLElement).style.opacity = '0.85'; }}
                  onMouseLeave={e => { (e.currentTarget as HTMLElement).style.opacity = '1'; }}
                >
                  Look up
                </button>
              </div>
              {barcodeProgressStep > 0 ? (
                <div style={{ marginTop: 10, fontSize: 12, color: 'var(--text-secondary)', display: 'flex', gap: 12 }}>
                  <span style={{ color: barcodeProgressStep >= 1 ? 'var(--success-ink)' : 'var(--text-muted)' }}>✓ Scanning</span>
                  <span style={{ color: barcodeProgressStep >= 2 ? 'var(--success-ink)' : 'var(--text-muted)' }}>✓ Fetching details</span>
                </div>
              ) : null}
            </div>
            <div style={{ height: 1, background: 'var(--surf2)', margin: '20px 0' }} />
            <div style={{ fontSize: 11, fontWeight: 510, letterSpacing: '0.08em', textTransform: 'uppercase' as const, color: 'var(--text-secondary)', marginBottom: 12 }}>Camera scan</div>
            <BarcodeScanner
              onDetected={(code: string) => {
                void onBarcode(code);
              }}
            />
            <button
              type="button"
              onClick={() => setScanOpen(false)}
              style={{ marginTop: 16, width: '100%', background: 'var(--surf2)', border: '1px solid var(--line)', borderRadius: 8, padding: '9px', fontSize: 13, color: 'var(--text-secondary)', cursor: 'pointer', fontFamily: FONT, transition: 'background 0.15s' }}
              onMouseEnter={e => { (e.currentTarget as HTMLElement).style.background = 'var(--surf2)'; }}
              onMouseLeave={e => { (e.currentTarget as HTMLElement).style.background = 'var(--surf2)'; }}
            >
              Cancel
            </button>
          </div>
        </DialogContent>
      </Dialog>

      {/* Edit item */}
      <Dialog open={editOpen} onOpenChange={setEditOpen}>
        <DialogContent style={{ background: 'var(--light-panel)', border: '1px solid var(--light-line)', borderRadius: 14, padding: 28, maxWidth: 520 }}>
          <DialogHeader>
            <DialogTitle style={{ fontSize: 16, fontWeight: 590, letterSpacing: '-0.025em', color: 'var(--text-primary)' }}>Edit Item</DialogTitle>
          </DialogHeader>
          <form onSubmit={(e) => { void onSaveEdit(e); }} style={{ marginTop: 20 }}>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 14 }}>
              <div>
                <label htmlFor="edit-item-name" style={labelStyle}>Name *</label>
                <input id="edit-item-name" value={editDraft.name} onChange={(e) => setEditDraft((d) => ({ ...d, name: e.target.value }))} style={inputStyle} required />
              </div>
              <div>
                <label htmlFor="edit-item-category" style={labelStyle}>Category *</label>
                <input id="edit-item-category" value={editDraft.category} onChange={(e) => setEditDraft((d) => ({ ...d, category: e.target.value }))} style={inputStyle} required />
              </div>
              <div>
                <label htmlFor="edit-item-brand" style={labelStyle}>Brand</label>
                <input id="edit-item-brand" value={editDraft.brand ?? ''} onChange={(e) => setEditDraft((d) => ({ ...d, brand: e.target.value }))} style={inputStyle} />
              </div>
              <div>
                <label htmlFor="edit-item-part_number" style={labelStyle}>Part number</label>
                <input id="edit-item-part_number" value={editDraft.part_number ?? ''} onChange={(e) => setEditDraft((d) => ({ ...d, part_number: e.target.value }))} style={inputStyle} />
              </div>
              <div>
                <label htmlFor="edit-item-quantity" style={labelStyle}>Quantity *</label>
                <input id="edit-item-quantity" type="number" min={0} value={editDraft.quantity} onChange={(e) => setEditDraft((d) => ({ ...d, quantity: Number.parseInt(e.target.value || '0', 10) }))} style={inputStyle} required />
              </div>
              <div>
                <label htmlFor="edit-item-location" style={labelStyle}>Location</label>
                <input id="edit-item-location" value={editDraft.location} onChange={(e) => setEditDraft((d) => ({ ...d, location: e.target.value }))} style={inputStyle} />
              </div>
            </div>
            <div style={{ marginTop: 14 }}>
              <label htmlFor="edit-item-notes" style={labelStyle}>Notes</label>
                <textarea
                id="edit-item-notes" value={editDraft.notes ?? ''}
                onChange={(e) => setEditDraft((d) => ({ ...d, notes: e.target.value }))}
                rows={3}
                style={{ ...inputStyle, resize: 'vertical' }}
              />
            </div>
            {error && <p role="alert" style={{ color: 'var(--danger-ink)', marginTop: 12 }}>{error}</p>}
            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, marginTop: 20 }}>
              <button type="button" onClick={() => setEditOpen(false)} style={cancelBtnStyle}>Cancel</button>
              <button type="submit" disabled={loading} style={{ ...primaryBtnStyle, opacity: loading ? 0.5 : 1 }}>Save</button>
            </div>
          </form>
        </DialogContent>
      </Dialog>

      {accountId && removingSpace && <ResourceRemovalDialog kind="space" id={removingSpace.id} name={removingSpace.name} accountId={accountId} onClose={()=>setRemovingSpace(null)} onDone={()=>{setRemovingSpace(null);setSelectedSpace(null);setCategoryFilter('');setQuery('');void refreshToken().then(async t=>{if(t)await refreshAll(t);});}}/>}
      <Dialog open={!!detailItem} onOpenChange={open => { if (!open && !detailEditing) setDetailItem(null); }}><DialogContent className="workspace-dialog refresh-item-panel item-info-panel" aria-describedby={undefined}><DialogTitle className="sr-only">Item details</DialogTitle>{detailItem && <><ItemDetails showClose item={detailItem} canEdit={canEdit} onEditingChange={setDetailEditing} onChanged={next => { setDetailItem(next); setAllItems(current => current.map(i => i.item_id === next.item_id ? next : i)); setItems(current => current.map(i => i.item_id === next.item_id ? next : i)); }}/></>}</DialogContent></Dialog>
      {/* Add item */}
      <Dialog open={createOpen} onOpenChange={setCreateOpen}>
        <DialogContent style={{ background: 'var(--light-panel)', border: '1px solid var(--light-line)', borderRadius: 14, padding: 28, maxWidth: 520 }}>
          <DialogHeader>
            <DialogTitle style={{ fontSize: 16, fontWeight: 590, letterSpacing: '-0.025em', color: 'var(--text-primary)' }}>Add Item</DialogTitle>
          </DialogHeader>
          <form
            onSubmit={async (e) => {
              e.preventDefault();
              setError(null);
              setLoading(true);
              try {
                const t = token || (await refreshToken());
                if (!t) { setError('Session expired. Please refresh the page.'); return; }
                if (!draft.name?.trim()) throw new Error('Name is required');
                if (!draft.category?.trim()) throw new Error('Category is required');
                const destination = viewingSharedSpace?.spaceName || selectedSpace || draft.location?.trim();
                if (!destination) throw new Error('Choose a Space for this item.');
                const res = await addItem({
                  token: t,
                  item: {
                    name: draft.name.trim(),
                    category: draft.category.trim(),
                    quantity: draft.quantity ?? 1,
                    location: destination,
                    image_url: draft.image_url ?? null,
                    barcode: draft.barcode ?? null,
                    brand: draft.brand ?? null,
                    part_number: draft.part_number ?? null,
                    purchase_source: draft.purchase_source ?? null,
                    notes: draft.notes ?? null,
                  },
                });
                setAllItems((prev) => [res.item, ...(prev ?? [])]);
                setItems((prev) => [res.item, ...(prev ?? [])]);
                setDraft({ item_id: '', name: '', category: '', quantity: 1, location: selectedSpace ?? '', image_url: null, barcode: null, brand: null, part_number: null, purchase_source: null, notes: null, created_at: '' });
                setCreateOpen(false);
                if (viewingSharedSpace) {
                  await loadSharedSpace(viewingSharedSpace.shareId)
                }
              } catch (err: any) {
                if (!handleApiError(err)) {
                  setError(errorMessage(err, 'Failed to add item'));
                }
              } finally {
                setLoading(false);
              }
            }}
            style={{ marginTop: 20 }}
          >
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 14 }}>
              <div>
                <label htmlFor="create-item-name" style={labelStyle}>Name *</label>
                <input id="create-item-name" value={draft.name} onChange={(e) => setDraft((d) => ({ ...d, name: e.target.value }))} style={inputStyle} required autoFocus />
              </div>
              <div>
                <label htmlFor="create-item-category" style={labelStyle}>Category *</label>
                <input id="create-item-category" value={draft.category} onChange={(e) => setDraft((d) => ({ ...d, category: e.target.value }))} style={inputStyle} required />
              </div>
              <div>
                <label htmlFor="create-item-brand" style={labelStyle}>Brand</label>
                <input id="create-item-brand" value={draft.brand ?? ''} onChange={(e) => setDraft((d) => ({ ...d, brand: e.target.value }))} style={inputStyle} />
              </div>
              <div>
                <label htmlFor="create-item-part_number" style={labelStyle}>Part number</label>
                <input id="create-item-part_number" value={draft.part_number ?? ''} onChange={(e) => setDraft((d) => ({ ...d, part_number: e.target.value }))} style={inputStyle} />
              </div>
              <div>
                <label htmlFor="create-item-quantity" style={labelStyle}>Quantity</label>
                <input id="create-item-quantity" type="number" min={0} value={draft.quantity} onChange={(e) => setDraft((d) => ({ ...d, quantity: Number.parseInt(e.target.value || '0', 10) }))} style={inputStyle} />
              </div>
              <div>
                <label htmlFor="create-item-location" style={labelStyle}>Space *</label>
                <select id="create-item-location" disabled={!!selectedSpace || !!viewingSharedSpace} value={viewingSharedSpace?.spaceName || selectedSpace || draft.location || ''} onChange={(e) => setDraft((d) => ({ ...d, location: e.target.value }))} style={inputStyle} required>
                  <option value="">Choose a Space</option>
                  {serverSpaces.filter((row) => row.name !== 'Unsorted').map((row) => <option key={row.id} value={row.name}>{row.name}</option>)}
                  <option value="Unsorted">Unsorted (only if chosen)</option>
                </select>
              </div>
            </div>
            <div style={{ marginTop: 14 }}>
              <label htmlFor="create-item-notes" style={labelStyle}>Notes</label>
                <textarea
                id="create-item-notes" value={draft.notes ?? ''}
                onChange={(e) => setDraft((d) => ({ ...d, notes: e.target.value }))}
                rows={3}
                style={{ ...inputStyle, resize: 'vertical' }}
              />
            </div>
            {error ? <p style={{ fontSize: 12, color: 'var(--danger-ink)', marginTop: 10 }}>{error}</p> : null}
            <div style={{ display: 'flex', justifyContent: 'flex-end', gap: 8, marginTop: 20 }}>
              <button type="button" onClick={() => setCreateOpen(false)} style={cancelBtnStyle}>Cancel</button>
              <button type="submit" disabled={loading} style={{ ...primaryBtnStyle, opacity: loading ? 0.5 : 1 }}>Save Item</button>
            </div>
          </form>
        </DialogContent>
      </Dialog>

      {/* Share space — rendered outside all conditionals so it works from both grid and detail */}
      <ShareSpaceModal
        open={shareOpen}
        onOpenChange={setShareOpen}
        spaceName={shareSpace ?? selectedSpace ?? ''}
        token={token ?? ''}
      />

      <Dialog open={Boolean(historyItem)} onOpenChange={(open) => { if (!open) setHistoryItem(null); }}>
        <DialogContent>
          <DialogHeader><DialogTitle>{historyItem?.name} history</DialogTitle></DialogHeader>
          <div style={{ display: 'flex', flexDirection: 'column', gap: 8, maxHeight: 420, overflowY: 'auto' }}>
            {historyLoading && <div style={{ color: 'var(--text-secondary)', padding: 20 }}>Loading history…</div>}
            {!historyLoading && checkoutHistory.length === 0 && <div style={{ color: 'var(--text-secondary)', padding: 20 }}>No check-out history yet.</div>}
            {checkoutHistory.map((entry, index) => <div key={String(entry.checkout_id ?? index)} style={{ padding: 12, border: '1px solid var(--line)', borderRadius: 10 }}><div style={{ color: 'var(--text-primary)', fontSize: 13 }}>{String(entry.checked_out_by ?? 'Team member')}</div><div style={{ marginTop: 4, color: 'var(--text-secondary)', fontSize: 11 }}>{entry.is_active ? 'Currently checked out' : 'Returned'} · {entry.checked_out_at ? new Date(String(entry.checked_out_at)).toLocaleString() : ''}</div></div>)}
          </div>
        </DialogContent>
      </Dialog>

    </div>
  );
}
