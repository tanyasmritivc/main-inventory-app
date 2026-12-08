import type { Metadata } from "next";
import { Inter_Tight } from "next/font/google";
import { HeaderMarkup } from "@/components/marketing-dark/public-chrome";
import { Hero, ProofStrip, FoundersPanel, Footer, Symbols } from "@/components/landing-talk/sections";
import { LandingMotion } from "@/components/landing-talk/motion";
import { socialText } from "@/lib/marketing-social";
import "@/components/landing-talk/talk.css";

const heading = Inter_Tight({subsets:["latin"], weight:"600", variable:"--talk-heading", display:"swap"});
const title = "FindEZ AI | Talk to your inventory";
const description = "Scan a shelf or add items, then ask what you have, where it is, and what's running low.";
export const metadata: Metadata = {
  title: {absolute: title}, description, alternates: {canonical: "/"},
  ...socialText(title, description, "/"),
};

export default function Page() {
  return <div className={`talk-page ${heading.variable}`}>
    <HeaderMarkup theme="light" manageScroll={false} />
    <div className="talk-surface">
      <Symbols />
      <main id="main"><Hero /><ProofStrip /><FoundersPanel /></main>
      <Footer />
    </div>
    <LandingMotion />
  </div>;
}
