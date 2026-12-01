"use client";

import { useEffect, useRef } from "react";
import styles from "./label-print-dialog.module.css";
import { LabelPrintSettings } from "./label-print-settings";
import type { LabelPaper } from "@/lib/item-label";

export function LabelPrintDialog({ open, onClose, onPrint, onChooseItems, count, paper, onChange, layoutHeight }: {
  open: boolean; onClose: () => void; onPrint: () => void; count: number;
  onChooseItems?: () => void;
  paper: LabelPaper | null; onChange: (paper: LabelPaper | null) => void; layoutHeight?: number;
}) {
  const dialog = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const node = dialog.current;
    if (open && node && !node.open) node.showModal();
    if (!open && node?.open) node.close();
  }, [open]);
  return <dialog className={styles.dialog} ref={dialog} aria-label="Choose printer and size" onCancel={onClose}>
    <h2>Choose printer and size</h2>
    <LabelPrintSettings layoutHeight={layoutHeight} onChange={onChange}/>
    <div className={styles.actions}>
      <button type="button" className="text-action" onClick={onClose}>Close</button>
      <button type="button" className="product-button primary" disabled={!paper} onClick={()=>{
        onClose();
        if (count) onPrint();
        else if (onChooseItems) requestAnimationFrame(onChooseItems);
      }}>{count ? "Continue to print" : "Choose items"}</button>
    </div>
  </dialog>;
}
