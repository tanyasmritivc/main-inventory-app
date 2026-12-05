import { redirect } from "next/navigation";
import { requireUser } from "@/lib/auth-guard";
import { readAnswers } from "@/lib/onboarding-answers";
import { FinishOnboarding } from "@/components/onboarding/finish";

export default async function FinishPage({searchParams}: {searchParams:Promise<Record<string,string|string[]|undefined>>}) {
  const params = new URLSearchParams();
  for (const [key,value] of Object.entries(await searchParams)) if (typeof value === "string") params.set(key,value);
  const user = await requireUser("/onboarding/finish?"+params);
  const answers = readAnswers(params), attempt = Number(params.get("at")), created = Date.parse(user.created_at);
  if (!answers || !Number.isFinite(created) || !(attempt > 0) || created < attempt-5000 || created > attempt+86400000) redirect("/worlds");
  return <FinishOnboarding account={user.id} answers={answers} referral={(params.get("ref") || "").slice(0,160)}
    attempt={attempt} />;
}
