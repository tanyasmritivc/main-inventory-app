"use client";

import { useId, useState, type ReactNode } from "react";
import { ChevronDown } from "lucide-react";
import styles from "./api-docs.module.css";

export function DocsSidebar({ children }: { children: ReactNode }) {
  const [open, setOpen] = useState(false);
  const id = useId();
  return (
    <aside className={styles.sidebar}>
      <button className={styles.contentsToggle} type="button" aria-expanded={open}
        aria-controls={id} onClick={() => setOpen(!open)}>
        On this page <ChevronDown size={16} aria-hidden="true" />
      </button>
      <div className={styles.contentsLinks} id={id} data-open={open}>{children}</div>
    </aside>
  );
}
