export const demoPacks = {
  bearings: {
    title: "Bearings demo", loading: "Setting up your bearings...",
    signup: "Sign up to open the bearings from the video.",
    questions: ["Which bearing takes weight and a sideways push?", "What's running low?", "Which bearing is the fastest?"],
  },
  gears: {
    title: "Gears demo", loading: "Setting up your gearbox...",
    signup: "Sign up to open the gearbox from the video.",
    questions: ["Which gear makes the whine?", "What's running low?", "What do helical gears need?"],
  },
} as const;
export type PackKey = keyof typeof demoPacks;
export function isPack(value: unknown): value is PackKey {
  return value === "bearings" || value === "gears";
}
export function packFromDestination(value: string) {
  const match = /^\/demo\/(bearings|gears)(?:\?|$)/.exec(value);
  return isPack(match?.[1]) ? match[1] : null;
}
export function campaignParams(input: Record<string, string | string[] | undefined>) {
  const result = new URLSearchParams();
  for (const [key, value] of Object.entries(input)) {
    if (/^(?:ref|utm_(?:source|medium|campaign|content|term|id))$/.test(key) && typeof value === "string")
      result.set(key, value.slice(0, 160));
  }
  return result;
}
