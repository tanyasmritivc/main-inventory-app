export const categoryNames = {
  workshop: "Workshop", robotics: "Pit cart", lab: "Lab shelf", business: "Stockroom", home: "Home",
} as const;
export const needChips = {
  find: "Where is …?", counts: "What's running low?", shared: "Who has the …?",
  dupes: "Do I already have …?", setup: "What do I have here?",
} as const;
export type Answers = {
  category: keyof typeof categoryNames;
  people: "solo" | "household" | "team" | "org";
  need: keyof typeof needChips;
  start: "snap" | "sheet" | "sample";
};
export const defaults: Answers = { category: "workshop", people: "solo", need: "find", start: "snap" };
export const draftKey = "findez.signup.v2";
export function readAnswers(params: URLSearchParams): Answers | null {
  const category = params.get("category"), people = params.get("people"),
    need = params.get("need"), start = params.get("start");
  if (!category || !Object.hasOwn(categoryNames, category) || !need || !Object.hasOwn(needChips, need) ||
    !["solo","household","team","org"].includes(people || "") ||
    !["snap","sheet","sample"].includes(start || "") || (start === "sample" && category !== "robotics")) return null;
  return { category, people, need, start } as Answers;
}
export function suggestions(need: string | null) {
  if (!need || !Object.hasOwn(needChips, need)) return [];
  return [...new Set([needChips[need as Answers["need"]], needChips.counts, needChips.setup])];
}
export type FirstSpace = { space: string; space_id: string; inventory_id: string };
export type FirstAction = FirstSpace & { account: string; start: Answers["start"]; invite: boolean };
// The camera File stays in memory during client navigation, never in persistent storage.
export let onboardingPhoto: { account: string; spaceId: string; file: File } | undefined;
export function setOnboardingPhoto(photo?: typeof onboardingPhoto) { onboardingPhoto = photo; }
