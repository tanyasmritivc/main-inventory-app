import type { CSSProperties } from 'react';
import { HomeReveals, Constellation, SpreadsheetDemo, HomeInventory } from './HomeMotion';
import './landing-partners-section.css';

export function PartnersSection() {
  return <div id="partners-home">
<section className="pt ph-pt" id="partners" aria-labelledby="pt-h">
 <div className="x-in">
  <div className="ph-pt-head" id="head">
   <div>
    <div className="ph-pt-tag ph-mono">OUR PARTNERS</div>
    <h2 className="ph-pt-h" id="pt-h"><span><span className="ph-wd" style={{"transitionDelay": "0.000s"} as CSSProperties}>Partnering</span> <span className="ph-wd" style={{"transitionDelay": "0.055s"} as CSSProperties}>with</span> <span className="ph-wd" style={{"transitionDelay": "0.110s"} as CSSProperties}>robotics</span> <span className="ph-wd" style={{"transitionDelay": "0.165s"} as CSSProperties}>teams</span> <span className="ph-wd" style={{"transitionDelay": "0.220s"} as CSSProperties}>around</span> <span className="ph-wd" style={{"transitionDelay": "0.275s"} as CSSProperties}>the</span> <span className="ph-wd" style={{"transitionDelay": "0.330s"} as CSSProperties}>world.</span></span> <span className="ph-g"><span className="ph-wd" style={{"transitionDelay": "0.385s"} as CSSProperties}>Teams</span> <span className="ph-wd" style={{"transitionDelay": "0.440s"} as CSSProperties}>and</span> <span className="ph-wd" style={{"transitionDelay": "0.495s"} as CSSProperties}>platforms</span> <span className="ph-wd" style={{"transitionDelay": "0.550s"} as CSSProperties}>that</span> <span className="ph-wd" style={{"transitionDelay": "0.605s"} as CSSProperties}>run</span> <span className="ph-wd" style={{"transitionDelay": "0.660s"} as CSSProperties}>on</span> <span className="ph-wd" style={{"transitionDelay": "0.715s"} as CSSProperties}>FindEZ&nbsp;AI.</span></span></h2>
   </div>
   <div className="ph-side ph-rv">
    <p>Robotics teams run their parts on FindEZ AI, and platforms like ARES build it into their own products. If your team or tool needs an inventory that answers back, build with us.</p>
    <div className="ph-x-ctas"><a className="x-p w" href="/partners">See all partners <span aria-hidden="true">&#8594;</span></a><a className="x-p d" href="/book-demo">Become a partner</a></div>
   </div>
  </div>

  <div className="ph-sky" id="sky" aria-label="FindEZ AI and its partners">
   <div className="ph-dots"></div>
   <div className="ph-ring" id="r1"></div><div className="ph-ring" id="r2"></div>
   <canvas id="lines" aria-hidden="true"></canvas>
   <div className="ph-core" id="core"><svg viewBox="0 0 100 100" role="img" aria-label="FindEZ AI"><defs><clipPath id="q1"><rect x="0" y="0" width="50" height="50"/></clipPath><clipPath id="q2"><rect x="50" y="0" width="50" height="50"/></clipPath><clipPath id="q3"><rect x="0" y="50" width="50" height="50"/></clipPath><clipPath id="q4"><rect x="50" y="50" width="50" height="50"/></clipPath><path id="mk" d="M12 24A12 12 0 0 1 24 12L40.5 12A5 5 0 0 1 45.5 17L45.5 38.5A4.5 4.5 0 0 0 50 43A4.5 4.5 0 0 0 54.5 38.5L54.5 17A5 5 0 0 1 59.5 12L76 12A12 12 0 0 1 88 24L88 40.5A5 5 0 0 1 83 45.5L61.5 45.5A4.5 4.5 0 0 0 57 50A4.5 4.5 0 0 0 61.5 54.5L83 54.5A5 5 0 0 1 88 59.5L88 76A12 12 0 0 1 76 88L59.5 88A5 5 0 0 1 54.5 83L54.5 61.5A4.5 4.5 0 0 0 50 57A4.5 4.5 0 0 0 45.5 61.5L45.5 83A5 5 0 0 1 40.5 88L24 88A12 12 0 0 1 12 76L12 59.5A5 5 0 0 1 17 54.5L38.5 54.5A4.5 4.5 0 0 0 43 50A4.5 4.5 0 0 0 38.5 45.5L17 45.5A5 5 0 0 1 12 40.5Z"/></defs><g id="p1" clipPath="url(#q1)"><use href="#mk" fill="#F5F5F6"/></g><g id="p2" clipPath="url(#q2)"><use href="#mk" fill="#F5F5F6"/></g><g id="p3" clipPath="url(#q3)"><use href="#mk" fill="#F5F5F6"/></g><g id="p4" clipPath="url(#q4)"><use href="#mk" fill="#F5F5F6"/></g></svg></div>
   <div className="ph-core-l">FindEZ AI</div>
   <div className="ph-fl" id="fS" data-p="22,30" data-m="50,10" style={{"--d": "7.5s"} as CSSProperties}><div className="ph-in"><span className="ph-tile ph-sj"><img src="/landing/partners/superpowered-jalapenos.png" alt="Superpowered Jalapeños logo" /></span><span><span className="ph-n" style={{"display": "block"} as CSSProperties}>Superpowered Jalapeños</span><span className="ph-r" style={{"display": "block"} as CSSProperties}>Robotics team · 23292</span></span></div></div>
   <div className="ph-fl" id="fC" data-p="21,74" data-m="50,75" style={{"--d": "8.5s", "--dl": "-2s"} as CSSProperties}><div className="ph-in"><span className="ph-tile ph-lt"><img src="/landing/partners/atlas-cnb.svg" alt="Atlas CNB logo" /></span><span><span className="ph-n" style={{"display": "block"} as CSSProperties}>Atlas CNB</span><span className="ph-r" style={{"display": "block"} as CSSProperties}>Robotics team</span></span></div></div>
   <div className="ph-fl" id="fA" data-p="79,36" data-m="50,25" style={{"--d": "9s", "--dl": "-4s"} as CSSProperties}><div className="ph-in"><span className="ph-tile"><img src="/landing/partners/ares.svg" alt="ARES logo" /></span><span><span className="ph-n" style={{"display": "block"} as CSSProperties}>ARES</span><span className="ph-r" style={{"display": "block"} as CSSProperties}>Inventory powered by FindEZ AI</span></span></div></div>
   <div className="ph-fl open" id="fO1" data-p="80,76" data-m="50,90" style={{"--d": "10s", "--dl": "-1s"} as CSSProperties}><div className="ph-in"><span className="ph-tile">+</span><span className="ph-n">Your team next</span></div></div>
   <div className="ph-fl open" id="fO2" data-p="50,12" data-m="hide" style={{"--d": "11s", "--dl": "-6s"} as CSSProperties}><div className="ph-in"><span className="ph-tile">+</span><span className="ph-n">Your platform</span></div></div>
  </div>

  <div className="ph-story" id="story">
   <div className="ph-rv">
    <div className="ph-who"><span className="ph-tile ph-sj"><img src="/landing/partners/superpowered-jalapenos.png" alt="Superpowered Jalapeños logo" /></span>Superpowered Jalapeños</div>
    <h3>300 fasteners in a spreadsheet. <span>Now they just ask.</span></h3>
    <blockquote className="ph-qt"><p>&#8220;We kept all 300 of our fasteners in an Excel sheet. We imported it into FindEZ AI, and now we just ask, like where our M4 screws are. It tells us the bin, what&#8217;s running low, what to restock and what we can use instead.&#8221;</p><cite>Hardware lead, Superpowered Jalape&#241;os, 2026</cite></blockquote>
    <div className="ph-steps" role="tablist" aria-label="Story steps">
     <button className="ph-st on" data-s="0" role="tab"><b>1</b>The spreadsheet</button>
     <button className="ph-st" data-s="1" role="tab"><b>2</b>Imported into FindEZ</button>
     <button className="ph-st" data-s="2" role="tab"><b>3</b>Ask, and get more than a location</button>
    </div>
   </div>
   <div className="ph-demo ph-rv" id="demo">
    <div className="ph-bar"><i></i><i></i><i></i><span className="ph-ttl" id="dttl">fasteners.xlsx</span><span className="ph-tag">Example data</span></div>
    <div className="ph-scene on" id="s0"><div className="ph-sheet"><div className="ph-h"><span>Part</span><span>Qty</span><span>Location</span></div><div id="rows"><div className="ph-rw" style={{"transitionDelay": "0.00s"} as CSSProperties}><span>M4 × 20 socket head screw</span><span>212</span><span>Hardware wall, Bin A3</span></div><div className="ph-rw" style={{"transitionDelay": "0.07s"} as CSSProperties}><span>M4 nylock nut</span><span>18</span><span>Hardware wall, Bin A4</span></div><div className="ph-rw" style={{"transitionDelay": "0.14s"} as CSSProperties}><span>M4 × 16 socket head screw</span><span>140</span><span>Hardware wall, Bin A2</span></div><div className="ph-rw" style={{"transitionDelay": "0.21s"} as CSSProperties}><span>M3 × 8 button head screw</span><span>96</span><span>Hardware wall, Bin B1</span></div><div className="ph-rw" style={{"transitionDelay": "0.28s"} as CSSProperties}><span>M5 washer</span><span>300</span><span>Hardware wall, Bin C2</span></div><div className="ph-rw" style={{"transitionDelay": "0.35s"} as CSSProperties}><span>M3 standoff, 20 mm</span><span>44</span><span>Drawer 3</span></div><div className="ph-rw" style={{"transitionDelay": "0.42s"} as CSSProperties}><span>Shaft collar, 8 mm</span><span>12</span><span>Drawer 5</span></div><div className="ph-rw" style={{"transitionDelay": "0.49s"} as CSSProperties}><span>M4 T-nut</span><span>60</span><span>Bin D1</span></div></div><div className="ph-more">+ 292 more rows</div></div></div>
    <div className="ph-scene" id="s1"><div className="ph-imp"><div className="ph-file"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#A1A1A6" strokeWidth="1.6" aria-hidden="true"><path d="M6 3h8l4 4v14H6z"/><path d="M14 3v4h4M9 12h6M9 16h6"/></svg>fasteners.xlsx<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#A1A1A6" strokeWidth="2" strokeLinecap="round" aria-hidden="true"><path d="M5 12h14M13 6l6 6-6 6"/></svg><svg width="18" height="18" viewBox="0 0 100 100" aria-hidden="true"><use href="#mk" fill="#F5F5F6"/></svg>FindEZ AI</div><div className="ph-track"><b></b></div><div className="ph-cnt" id="cnt">0 items</div><div className="ph-sub">Imported from the team's spreadsheet</div></div></div>
    <div className="ph-scene" id="s2"><div className="ph-chat"><div className="ph-mu"><span id="q"></span></div><div className="ph-ma" id="ans" hidden><div className="ph-loc">Hardware wall, Bin A3<small>212 M4 × 20 socket head screws</small></div><div className="ph-ins"><div><b>Running low</b><span className="ph-low">M4 nylock nuts, 18 left</span></div><div><b>Restock</b><span>Order 200 M4 nylock nuts</span></div><div><b>Alternative</b><span>M4 × 16 screws in Bin A2 also fit</span></div></div></div></div></div>
   </div>
  </div>

  <div className="ph-feat ph-rv" id="feat">
   <div>
    <div className="ph-pair"><span className="ph-tile"><img src="/landing/partners/ares.svg" alt="ARES logo" /></span><i aria-hidden="true">&#215;</i><span className="ph-tile ph-fz"><svg viewBox="0 0 100 100" width="26" height="26" aria-label="FindEZ AI" role="img"><use href="#mk" fill="#F5F5F6"/></svg></span></div>
    <span className="ph-fk">Featured collaboration</span>
    <h3>ARES runs its inventory on FindEZ&nbsp;AI. <span>Built by Atlas CNB.</span></h3>
    <p>The Atlas Resource &amp; Equipment System uses FindEZ AI as the inventory section of its platform, so every part and tool in ARES can be found, counted and asked about.</p>
    <a className="ph-lnk" href="https://aresftc.uvt.ro" target="_blank" rel="noopener">Visit ARES<svg width="12" height="12" viewBox="0 0 12 12" fill="none" stroke="#A1A1A6" strokeWidth="1.6" strokeLinecap="round" aria-hidden="true"><path d="M3.5 8.5l5-5M4.5 3.5h4v4"/></svg></a>
   </div>
   <div className="ph-mini" aria-label="Example of the ARES inventory section"><div className="ph-mh"><img src="/landing/partners/ares.svg" alt="" />ARES<span className="ph-ms">Inventory</span><span className="ph-samp">Example data</span></div><div className="ph-mlist" id="mlist"><div className="ph-mr"><span className="ph-mi">M4 × 20 socket head screws</span><span className="ph-ml2">Parts wall · Bin A3</span><span className="ph-mc">212</span></div><div className="ph-mr"><span className="ph-mi">Servo hubs</span><span className="ph-ml2">Workbench · Drawer 2</span><span className="ph-mc ph-low">2 left</span></div><div className="ph-mr"><span className="ph-mi">goBILDA 5203 motors</span><span className="ph-ml2">Drive cabinet · Bin C1</span><span className="ph-mc">6</span></div><div className="ph-mr"><span className="ph-mi">Battery chargers</span><span className="ph-ml2">Electronics shelf</span><span className="ph-mc">3</span></div><div className="ph-mr"><span className="ph-mi">Torque wrench</span><span className="ph-ml2">Tool wall · Hook 4</span><span className="ph-mc">1</span></div></div><div className="ph-mf"><svg viewBox="0 0 100 100" width="13" height="13" aria-hidden="true"><use href="#mk" fill="#A1A1A6"/></svg>Inventory powered by <b>FindEZ AI</b></div></div>
  </div>
 </div>
</section>
    <HomeReveals />
    <Constellation />
    <SpreadsheetDemo />
    <HomeInventory />
  </div>;
}
