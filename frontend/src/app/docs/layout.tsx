import type { ReactNode } from "react";

export default function DocumentationLayout({ children }: { children: ReactNode }) {
  return (
    <>
      <span hidden data-findez-documentation="" />
      {children}
    </>
  );
}
