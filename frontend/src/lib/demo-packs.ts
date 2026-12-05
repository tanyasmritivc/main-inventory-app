export const demoPacks = {
  bearings: {
    title: "Bearings demo", loading: "Setting up your bearings...",
    signup: "Sign up to open the bearings from the video.",
    questions: [
      { label: "Combined loads", question: "Which bearing takes weight and a sideways push?" },
      { label: "Low stock", question: "What's running low?" },
      { label: "Fastest bearing", question: "Which bearing is the fastest?" },
    ],
  },
  gears: {
    title: "Gears demo", loading: "Setting up your gearbox...",
    signup: "Sign up to open the gearbox from the video.",
    questions: [
      { label: "Gear noise", question: "Which gear makes the whine?" },
      { label: "Low stock", question: "What's running low?" },
      { label: "Helical gears", question: "What do helical gears need?" },
    ],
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
