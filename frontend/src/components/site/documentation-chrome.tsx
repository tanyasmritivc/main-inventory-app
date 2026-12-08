"use client";

import { HeaderMarkup, FooterMarkup } from "@/components/marketing-dark/public-chrome";
import { useAppTheme } from "./use-app-theme";

export function DocumentationHeader() {
  const { resolvedTheme } = useAppTheme();
  return <HeaderMarkup theme={resolvedTheme} reserveSpace manageScroll={false} />;
}

export function DocumentationFooter() {
  const { resolvedTheme } = useAppTheme();
  return <FooterMarkup theme={resolvedTheme} />;
}
