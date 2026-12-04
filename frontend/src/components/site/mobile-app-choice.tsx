"use client";

import { useEffect, useRef, useState } from "react";
import { usePathname } from "next/navigation";
import { Dialog, DialogClose, DialogContent, DialogDescription, DialogTitle } from "@/components/ui/dialog";
import { APP_STORE_URL, HOME_APP_CHOICE_COOKIE, isIosDevice, openAppUniversalLink } from "@/lib/app-store";
import { isProtectedPath } from "@/lib/protected-routes";
import "./brand-edge.css";
import styles from "./mobile-app-choice.module.css";

const sessionKey = "findez-home-app-choice-made";

export function MobileAppChoice() {
  const pathname = usePathname();
  const [platform, setPlatform] = useState<"ios" | "android" | null>(null);
  const chosen = useRef(false);

  useEffect(() => {
    const fromHome = document.cookie.split("; ").includes(`${HOME_APP_CHOICE_COOKIE}=1`);
    if (fromHome) document.cookie = `${HOME_APP_CHOICE_COOKIE}=; Max-Age=0; Path=/; SameSite=Lax`;
    if (pathname !== "/" && !(fromHome && isProtectedPath(pathname))) return;
    if (chosen.current) return;
    try {
      if (sessionStorage.getItem(sessionKey)) return;
    } catch { /* The visitor can still choose with device storage disabled. */ }
    if (isIosDevice(navigator.userAgent, navigator.maxTouchPoints)) setPlatform("ios");
    else if (/Android/i.test(navigator.userAgent)) setPlatform("android");
  }, [pathname]);

  function rememberChoice() {
    chosen.current = true;
    try { sessionStorage.setItem(sessionKey, "1"); } catch { /* The in-memory choice still applies. */ }
  }

  function dismiss() {
    rememberChoice();
    setPlatform(null);
  }

  if (!platform) return null;
  const ios = platform === "ios";
  return (
    <Dialog open onOpenChange={(open) => { if (!open) dismiss(); }}>
      <DialogContent showCloseButton={false} className={styles.card} style={{ background: "var(--panel)", color: "var(--ink)", border: "1px solid var(--line)" }} data-workspace={pathname !== "/" || undefined}>
        <div className={styles.intro}>
          <img src="/brand/findez-app-icon-180.png" width="44" height="44" alt="" className={styles.icon} />
          <div>
            <DialogTitle className={styles.title}>{ios ? "FindEZ mobile app" : "Use FindEZ on Android"}</DialogTitle>
            <DialogDescription className={styles.description}>
              {ios ? "Scan shelves and barcodes with your camera."
                : "Manage your inventory in the web app on this device."}
            </DialogDescription>
          </div>
        </div>
        <div className={styles.actions}>
          {ios ? <>
            <a className="brand-edge" href={openAppUniversalLink(window.location.hostname)} onClick={rememberChoice}>Open FindEZ app</a>
            <a className={styles.secondary} href={APP_STORE_URL} onClick={rememberChoice}>Get it on the App Store</a>
          </> : pathname === "/" ?
            <a className="brand-edge" href="/signin" onClick={rememberChoice}>Open web app</a> :
            <DialogClose className="brand-edge">Continue in web app</DialogClose>}
          {(ios || pathname === "/") && <DialogClose className={styles.stay}>Continue on website</DialogClose>}
        </div>
      </DialogContent>
    </Dialog>
  );
}
