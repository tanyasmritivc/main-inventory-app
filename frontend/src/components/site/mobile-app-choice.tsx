"use client";

import { useEffect, useRef, useState } from "react";
import Image from "next/image";
import { usePathname } from "next/navigation";
import { Dialog, DialogClose, DialogContent, DialogDescription, DialogTitle } from "@/components/ui/dialog";
import { APP_STORE_URL, HOME_APP_CHOICE_COOKIE, isIosDevice, openAppUniversalLink } from "@/lib/app-store";
import { isProtectedPath } from "@/lib/protected-routes";
import "./brand-edge.css";
import styles from "./mobile-app-choice.module.css";

const sessionKey = "findez-home-app-choice-made";

export function MobileAppChoice() {
  const pathname = usePathname();
  const [chosen, setChosen] = useState(false);
  return chosen ? null : <MobileAppPrompt key={pathname} pathname={pathname} onChoice={() => setChosen(true)} />;
}

function MobileAppPrompt({ pathname, onChoice }: { pathname: string; onChoice: () => void }) {
  const [platform, setPlatform] = useState<"ios" | "android" | null>(null);
  const fromHomeRedirect = useRef(false);

  useEffect(() => {
    const fromHome = document.cookie.split("; ").includes(`${HOME_APP_CHOICE_COOKIE}=1`);
    if (fromHome) {
      fromHomeRedirect.current = true;
      document.cookie = `${HOME_APP_CHOICE_COOKIE}=; Max-Age=0; Path=/; SameSite=Lax`;
    }
    if (pathname !== "/" && !(fromHomeRedirect.current && isProtectedPath(pathname))) return;
    try {
      if (sessionStorage.getItem(sessionKey)) return;
    } catch { /* The visitor can still choose with device storage disabled. */ }
    const device = isIosDevice(navigator.userAgent, navigator.maxTouchPoints)
      ? "ios" : /Android/i.test(navigator.userAgent) ? "android" : null;
    if (!device) return;
    const timer = window.setTimeout(() => {
      setPlatform(device);
    }, 3000);
    return () => window.clearTimeout(timer);
  }, [pathname]);

  function rememberChoice() {
    onChoice();
    try { sessionStorage.setItem(sessionKey, "1"); } catch { /* The in-memory choice still applies. */ }
  }

  function dismiss() {
    rememberChoice();
  }

  if (!platform) return null;
  const ios = platform === "ios";
  return (
    <Dialog open onOpenChange={(open) => { if (!open) dismiss(); }}>
      <DialogContent showCloseButton={false} className={styles.card} style={{ background: "var(--panel)", color: "var(--ink)", border: "1px solid var(--line)" }} data-workspace={pathname !== "/" || undefined}>
        <div className={styles.intro}>
          <Image unoptimized src="/brand/findez-app-icon-180.png" width="44" height="44" alt="" className={styles.icon} />
          <div>
            <DialogTitle className={styles.title}>{ios ? "FindEZ iPhone app" : "Use FindEZ on Android"}</DialogTitle>
            <DialogDescription className={styles.description}>
              {ios ? "Scan shelves and barcodes with your camera."
                : "Manage your inventory in the web app on this device."}
            </DialogDescription>
          </div>
        </div>
        <div className={styles.actions}>
          {ios ? <>
            <a className={styles.primary} href={openAppUniversalLink(window.location.hostname)} onClick={rememberChoice}>Open FindEZ app</a>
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
