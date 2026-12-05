import {PartnersSection} from '../partners/PartnersSection';
import './home.css';
import {BackgroundMarkup,HeaderMarkup,HeroMarkup,PinnedMarkup,FooterMarkup} from './home-content';
import {HeaderMotion,TourMotion,ScrollMotion,BackgroundMotion,PinnedMotion} from './home-motion';
import {CadIntelligenceSection} from './cad-intelligence-section';
import {ProofStrip} from './ProofStrip';
export function HomePage(){return <div className="landing-home" id="top">
  <BackgroundMarkup/><HeaderMarkup/>
  <main id="main"><HeroMarkup/><ProofStrip/><CadIntelligenceSection/><PinnedMarkup/><PartnersSection/></main>
  <FooterMarkup/>
  <HeaderMotion/><TourMotion/><ScrollMotion/><BackgroundMotion/><PinnedMotion/>
</div>;}
