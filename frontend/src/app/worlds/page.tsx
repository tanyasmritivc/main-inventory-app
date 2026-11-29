import { requireUser } from "@/lib/auth-guard";
import { WorldEntry } from "@/components/site/world-entry";
export const metadata = {
  title: "Opening FindEZ",
  robots: { index: false, follow: false },
};
export default async function Page({
  searchParams,
}: {
  searchParams: Promise<{ q?: string; new?: string }>;
}) {
  const { q, new: newChat } = await searchParams;
  const query = q?.slice(0, 4000) || "";
  const retained = new URLSearchParams();
  if (query) retained.set("q", query);
  if (newChat === "1") retained.set("new", "1");
  await requireUser(`/worlds${retained.size ? `?${retained}` : ""}`);
  return <WorldEntry query={query} freshChat={newChat === "1"} />;
}
