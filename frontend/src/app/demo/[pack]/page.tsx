import { notFound, redirect } from "next/navigation";
import { DemoInstaller } from "@/components/demo/demo-installer";
import { campaignParams, isPack } from "@/lib/demo-packs";
import { createSupabaseServerClient } from "@/lib/supabase/server";

export const dynamic = "force-dynamic";
export const metadata = { title: "Open a FindEZ demo", robots: { index: false, follow: false } };

export default async function DemoPage({ params, searchParams }: {
  params: Promise<{ pack: string }>;
  searchParams: Promise<Record<string, string | string[] | undefined>>;
}) {
  const { pack } = await params;
  if (!isPack(pack)) notFound();
  const campaign = campaignParams(await searchParams).toString();
  const path = `/demo/${pack}${campaign ? "?" + campaign : ""}`;
  const auth = await createSupabaseServerClient();
  const { data: { user } } = await auth.auth.getUser();
  if (!user) redirect(`/signup?${new URLSearchParams({ redirect: path })}`);
  return <DemoInstaller key={user.id + pack} accountId={user.id} pack={pack} campaign={campaign} />;
}
