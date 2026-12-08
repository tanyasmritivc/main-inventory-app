import './home.css';
import './solutions.css';
import {HeaderMarkup,FooterMarkup} from './home-content';
import {HeaderMotion,ScrollMotion} from './home-motion';
import {SolutionsHero,AudienceCards,InventoryMorph,SolutionsEnd} from './solutions-content';
import {InventoryMapMotion,InventoryMorphMotion} from './solutions-motion';
export function SolutionsPage(){return <div className="landing-home solutions-page" id="top">
<HeaderMarkup theme="light" cadHref="/cad-intelligence" currentPage="solutions"/>
<main id="main"><SolutionsHero/><AudienceCards/><InventoryMorph/><SolutionsEnd/></main>
<FooterMarkup theme="light" cadHref="/cad-intelligence"/>
<HeaderMotion/><ScrollMotion/><InventoryMapMotion/><InventoryMorphMotion/>
</div>;}
