import { createSupabaseBrowserClient } from "./supabase/browser";

export const goals = {
  find: "Find where things are", counts: "Keep counts accurate",
  shared: "See who has what", dupes: "Check before buying", setup: "Just explore",
} as const;
export type Goal = keyof typeof goals;
export const isGoal = (value: unknown): value is Goal =>
  typeof value === "string" && Object.hasOwn(goals, value);

export function focusPrompt(goal: Goal, space?: string) {
  if (goal === "counts") return space ? `How many units are in ${space}?` : "What is running low?";
  if (goal === "shared") return space ? `Which items in ${space} are checked out?` : "Which items are checked out?";
  if (goal === "dupes") return space ? `What do I already have in ${space}?` : "What do I already have?";
  return space ? `What is in ${space}?` : "Where can I find an item?";
}

export function welcomeMessage(context: { name: string; space?: string; count?: number; canAdd: boolean; goal: Goal; kit: string; source: string }) {
  const { space, count, name, canAdd, goal, kit, source } = context;
  if (space) {
    const inventory = count == null ? `You have access to ${name}.` : `${name} has ${count} ${count === 1 ? "item" : "items"}.`;
    return `${inventory} You can explore ${space}.`;
  }
  if (!canAdd) return "Ask me about the items shared with you.";
  if (goal === "counts") return source === "spreadsheet" ? "Bring in your spreadsheet, then ask me how many you have." : "Start with an item and its count. You can check the quantity here later.";
  if (goal === "shared") return "Start with a shared item. Then you can check who has it.";
  if (goal === "dupes") return "Record what you own so you can check before buying another.";
  if (goal === "find" || kit === "home") return "Tell me where you put something. Next time you can ask me where it is.";
  return "Start with a photo or tell me where you put one item.";
}

export async function workspaceMetadata(account: string) {
  const { data, error } = await createSupabaseBrowserClient().auth.getUser();
  if (error || data.user?.id !== account) throw new Error("Reopen this workspace to refresh your preferences.");
  return data.user.user_metadata;
}

export async function saveWorkspacePreference(account: string, world: string, field: "primary" | "hidden_goal", value: string) {
  const auth = createSupabaseBrowserClient().auth;
  const session = await auth.getSession();
  if (session.data.session?.user.id !== account) throw new Error("Your account changed.");
  const result = await auth.updateUser({data: {[`findez_${field}_${world}`]: value}});
  if (result.error || result.data.user?.id !== account) throw new Error("Could not sync your workspace preference.");
}

export async function saveFocus(account: string, world: string, goal: Goal, kit?: string, source?: string) {
  const auth = createSupabaseBrowserClient().auth;
  const { data } = await auth.getSession();
  if (data.session?.user.id !== account) throw new Error("Your account changed. Reopen your preferences.");
  const metadata = { [`findez_focus_${world}`]: goal,
    ...(kit ? { [`findez_kit_${world}`]: kit } : {}),
    ...(source ? { [`findez_source_${world}`]: source } : {}) };
  const result = await auth.updateUser({ data: metadata });
  if (result.error || result.data.user?.id !== account) throw new Error("Your focus could not be saved.");
}
