import {PartnersSection} from '../partners/PartnersSection';
import './home.css';
import {BackgroundMarkup,HeaderMarkup,PinnedMarkup,FooterMarkup} from './home-content';
import {HeaderMotion,ScrollMotion,BackgroundMotion,PinnedMotion} from './home-motion';
import {CadIntelligenceSection} from './cad-intelligence-section';
import {HeroV2} from './HeroV2';
import './hero-v2.css';
import {ProofStrip} from './ProofStrip';
export function HomePage(){return <div className="landing-home" id="top">
  <BackgroundMarkup/><HeaderMarkup/>
  <main id="main"><div className="hero-story"><HeroV2/><ProofStrip/></div><CadIntelligenceSection/><PinnedMarkup/><PartnersSection/></main>
  <FooterMarkup/>
  <HeaderMotion/><ScrollMotion/><BackgroundMotion/><PinnedMotion/>
</div>;}
