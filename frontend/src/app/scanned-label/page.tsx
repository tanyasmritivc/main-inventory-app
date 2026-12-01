import { notFound } from "next/navigation";
import { requireUser } from "@/lib/auth-guard";
import { scannedLabelQuery } from "@/lib/scanned-label";
import { ScannedLabelHandoff } from "./scanned-label-handoff";

export const metadata = { title: "Open scanned label" };

export default async function ScannedLabelPage({ searchParams }: {
  searchParams: Promise<Record<string, string | string[] | undefined>>;
}) {
  const params = new URLSearchParams();
  for (const [key, value] of Object.entries(await searchParams)) {
    if (typeof value !== "string") notFound();
    params.set(key, value);
  }
  const query = scannedLabelQuery(params);
  if (!query) notFound();
  await requireUser(`/scanned-label?${query}`);
  return <ScannedLabelHandoff query={query} />;
}
