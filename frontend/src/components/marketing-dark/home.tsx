import {PartnersSection} from '../partners/PartnersSection';
import './home.css';
import {BackgroundMarkup,HeaderMarkup,PinnedMarkup,FooterMarkup} from './home-content';
import {HeaderMotion,ScrollMotion,BackgroundMotion,PinnedMotion} from './home-motion';
import {CadIntelligenceSection} from './cad-intelligence-section';
import {HeroV2} from './HeroV2';
import './hero-v2.css';
import {ShelfToPhoto} from './ShelfToPhoto';
export function HomePage(){return <div className="landing-home" id="top">
  <BackgroundMarkup/><HeaderMarkup/>
  <main id="main"><div className="shelf-story"><div className="hero-story"><HeroV2/></div><ShelfToPhoto><PinnedMarkup/></ShelfToPhoto></div><PartnersSection/><CadIntelligenceSection/></main>
  <FooterMarkup/>
  <HeaderMotion/><ScrollMotion/><BackgroundMotion/><PinnedMotion/>
</div>;}
