import {marketingMetadata} from '@/lib/marketing-social';
import './solutions-founders.css';
import type { Metadata } from 'next';
import { pageContent } from './sections';
import {HeaderMarkup, FooterMarkup} from './public-chrome';
import { Markup } from './markup';
import { Motion } from './motion';
import { TITLES, ROUTES, type PageKey, type Audience } from './data';
const descriptions: Partial<Record<PageKey, string>> = {
  "solutions": "Explore inventory workflows for shops, product brands, workshops, engineering teams and robotics clubs.",
  "sol:robotics": "Find robot parts, tools and spares in plain words. See what you have, where it is and what's running low.",
  "sol:workshops": "Workshop inventory for tooling, consumables and spare parts that doesn't depend on someone's memory.",
  "sol:makers": "Shared components, materials and tools in one place, so everyone can find what they need.",
  "sol:labs": "Record and search shared lab equipment and consumables across courses, projects and people.",
  "founders": "Join Founders Access to try photo capture, spreadsheet imports and inventory questions for free during early access.",
  "plans": "Compare current free access with planned options for teams and businesses, including what happens to saved stock records."
};
export function pageMetadata(page: PageKey): Metadata {
  const path=page.startsWith('sol:')?ROUTES['/'+page.slice(4)]:page==='home'?'/':page==='plans'?'/pricing':'/'+page;
  return marketingMetadata(TITLES[page].split(' | ')[0], descriptions[page] ?? 'Organize recorded stock by location and ask what is available.', path);
}
export function LandingPage({page}: {page:PageKey}) {
  const content=pageContent(page);
  return <><HeaderMarkup theme="light" currentPage={page}/><Motion key={page} page={page}>
    <main id="main" className={page==='solutions'||page==='founders'?'solutions-founders':undefined}><Markup html={content.html} audience={(content.k||'robotics') as Audience}/></main>
  </Motion><FooterMarkup theme="light"/></>;
}
