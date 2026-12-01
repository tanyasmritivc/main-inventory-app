"use client";

import { useEffect, useRef, useState } from "react";
import { APP_STORE_URL, isIosDevice, openAppUniversalLink } from "@/lib/app-store";
import styles from "@/components/site/mobile-app-choice.module.css";

export function ScannedLabelHandoff({ query }: { query: string }) {
  const timer = useRef<number | undefined>(undefined);
  const [openApp, setOpenApp] = useState<string>();
  const web = `/inventory?${query}&web=1`;
  const cancel = () => window.clearTimeout(timer.current);

  useEffect(() => {
    if (!isIosDevice(navigator.userAgent, navigator.maxTouchPoints)) {
      window.location.replace(web);
      return;
    }
    setOpenApp(`${openAppUniversalLink(window.location.hostname)}?${query}`);
    if (document.visibilityState === "visible") {
      timer.current = window.setTimeout(() => window.location.replace(APP_STORE_URL), 5000);
    }
    // If the user leaves Safari, never take them to the store on their return.
    const onVisibility = () => { if (document.hidden) cancel(); };
    window.addEventListener("pagehide", cancel);
    document.addEventListener("visibilitychange", onVisibility);
    return () => {
      cancel();
      window.removeEventListener("pagehide", cancel);
      document.removeEventListener("visibilitychange", onVisibility);
    };
  }, [query, web]);

  return <main style={{ minHeight: "100dvh", display: "grid", placeItems: "center", padding: 20 }}>
    <section className={styles.card} style={{ background: "#18181b", borderRadius: 20 }}>
      <img src="/brand/findez-app-icon-180.png" width="52" height="52" alt="" className={styles.icon} />
      <h1 className={styles.title}>FindEZ is better in the app</h1>
      <p className={styles.description}>Opening the App Store. After installing FindEZ, scan this label again to open it.</p>
      <div className={styles.actions}>
        <a className={styles.primary} href={APP_STORE_URL} onClick={cancel}>Get FindEZ on the App Store</a>
        {openApp && <a className={styles.secondary} href={openApp} onClick={cancel}>Already installed? Open FindEZ</a>}
        <a className={styles.stay} href={web} onClick={cancel}>Continue on the website</a>
      </div>
    </section>
  </main>;
}
