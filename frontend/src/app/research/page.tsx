import {marketingMetadata} from '@/lib/marketing-social';
import {HeaderMarkup, FooterMarkup} from "@/components/marketing-dark/public-chrome";
import { publicFonts } from "@/components/landing-v5/fonts";
import { ResearchContent } from "@/components/research/ResearchContent";
import { ResearchMotion } from "@/components/research/ResearchMotion";
import "@/components/landing-v5/landing.css";
import "@/components/pages-ui/pages.css";
import "@/components/research/research.css";

export const metadata = marketingMetadata("FIND Research", "Explore FIND, our research into identifying physical inventory on crowded benches and stockroom shelves.", "/research");

export default function ResearchPage() {
 return <div className={`research-shell ${publicFonts}`}>
  <HeaderMarkup theme="light"/>
  <ResearchMotion><ResearchContent /></ResearchMotion>
  <FooterMarkup theme="light"/>
 </div>;
}
