import type { CSSProperties } from 'react';
import { DirectoryReveals, Filters, DirectoryInventory, TileMotion, StoryChat, FormRipples, ScrollScenes, Momentum } from './DirectoryMotion';
import { PartnerForm } from './PartnerForm';
import './partners-page.css';

export function PartnerDirectory() {
  return <main id="partners-directory">
<svg width="0" height="0" style={{"position": "absolute"} as CSSProperties} aria-hidden="true"><defs><path id="mk" d="M12 24A12 12 0 0 1 24 12L40.5 12A5 5 0 0 1 45.5 17L45.5 38.5A4.5 4.5 0 0 0 50 43A4.5 4.5 0 0 0 54.5 38.5L54.5 17A5 5 0 0 1 59.5 12L76 12A12 12 0 0 1 88 24L88 40.5A5 5 0 0 1 83 45.5L61.5 45.5A4.5 4.5 0 0 0 57 50A4.5 4.5 0 0 0 61.5 54.5L83 54.5A5 5 0 0 1 88 59.5L88 76A12 12 0 0 1 76 88L59.5 88A5 5 0 0 1 54.5 83L54.5 61.5A4.5 4.5 0 0 0 50 57A4.5 4.5 0 0 0 45.5 61.5L45.5 83A5 5 0 0 1 40.5 88L24 88A12 12 0 0 1 12 76L12 59.5A5 5 0 0 1 17 54.5L38.5 54.5A4.5 4.5 0 0 0 43 50A4.5 4.5 0 0 0 38.5 45.5L17 45.5A5 5 0 0 1 12 40.5Z"/></defs></svg>

<div className="prog" id="prog"></div>
<header className="hero x-in" id="hero">
 <svg className="bgm" id="bgm" viewBox="-20 -20 140 140" aria-hidden="true"><defs><clipPath id="b1"><rect x="-20" y="-20" width="70" height="70"/></clipPath><clipPath id="b2"><rect x="50" y="-20" width="70" height="70"/></clipPath><clipPath id="b3"><rect x="-20" y="50" width="70" height="70"/></clipPath><clipPath id="b4"><rect x="50" y="50" width="70" height="70"/></clipPath></defs><g id="bp1" clipPath="url(#b1)"><use href="#mk" fill="#fff"/></g><g id="bp2" clipPath="url(#b2)"><use href="#mk" fill="#fff"/></g><g id="bp3" clipPath="url(#b3)"><use href="#mk" fill="#fff"/></g><g id="bp4" clipPath="url(#b4)"><use href="#mk" fill="#fff"/></g></svg>
 <div className="tag mono">OUR PARTNERS</div>
 <h1 id="h1"><span className="w1"><span className="wd" style={{"transitionDelay": "0.000s"} as CSSProperties}>Teams</span> <span className="wd" style={{"transitionDelay": "0.045s"} as CSSProperties}>and</span> <span className="wd" style={{"transitionDelay": "0.090s"} as CSSProperties}>companies</span> <span className="wd" style={{"transitionDelay": "0.135s"} as CSSProperties}>that</span> <span className="wd" style={{"transitionDelay": "0.180s"} as CSSProperties}>run</span> <span className="wd" style={{"transitionDelay": "0.225s"} as CSSProperties}>on</span> <span className="wd" style={{"transitionDelay": "0.270s"} as CSSProperties}>FindEZ&nbsp;AI.</span></span></h1>
 <p className="rv">Robotics teams keep their parts on it. Platforms build it into their own products. Here&#8217;s who&#8217;s building with us, and how.</p>
 <div className="ctas rv"><a className="x-p w" href="#join">Become a partner</a><a className="x-p d" href="#stories">Read their stories</a></div>
 <div className="wall rv" id="wall">
  <a className="wt" href="#spj" style={{"--d": "7.5s"} as CSSProperties}><span className="tile sj"><img src="/landing/partners/superpowered-jalapenos.png" alt="Superpowered Jalapeños logo" /></span><span className="n">Superpowered Jalapeños</span><span className="k">Robotics team</span></a>
  <a className="wt" href="#ares" style={{"--d": "8.5s", "--dl": "-2s"} as CSSProperties}><span className="tile"><img src="/landing/partners/ares.svg" alt="ARES logo" /></span><span className="n">ARES</span><span className="k">Platform</span></a>
  <a className="wt" href="#atlas" style={{"--d": "9s", "--dl": "-4s"} as CSSProperties}><span className="tile lt"><img src="/landing/partners/atlas-cnb.svg" alt="Atlas CNB logo" /></span><span className="n">Atlas CNB</span><span className="k">Robotics team</span></a>
  <a className="wt open" href="#join" style={{"--d": "10s", "--dl": "-1s"} as CSSProperties}><span className="tile">+</span><span className="n">Your team</span><span className="k">Join us</span></a>
  <a className="wt open" href="#join" style={{"--d": "11s", "--dl": "-6s"} as CSSProperties}><span className="tile">+</span><span className="n">Your company</span><span className="k">Join us</span></a>
 </div>
</header>

<section className="sec x-in" id="stories">
 <div className="sh rv">
  <div><div className="tag mono">STORIES</div><h2><span className="wd" style={{"transitionDelay": "0.000s"} as CSSProperties}>How</span> <span className="wd" style={{"transitionDelay": "0.045s"} as CSSProperties}>partners</span> <span className="wd" style={{"transitionDelay": "0.090s"} as CSSProperties}>use</span> <span className="wd" style={{"transitionDelay": "0.135s"} as CSSProperties}>FindEZ.</span> <span><span className="wd" style={{"transitionDelay": "0.180s"} as CSSProperties}>Each</span> <span className="wd" style={{"transitionDelay": "0.225s"} as CSSProperties}>one</span> <span className="wd" style={{"transitionDelay": "0.270s"} as CSSProperties}>differently.</span></span></h2></div>
  <div className="filters" role="tablist" aria-label="Filter partners" id="filters"><span className="pill" id="pill"></span><button role="tab" className="on" data-f="all">All</button><button role="tab" data-f="team">Robotics teams</button><button role="tab" data-f="platform">Platforms</button><button role="tab" data-f="company">Companies</button></div>
 </div>
 <div className="list" id="list">
  <article className="st rv" id="spj" data-t="team">
   <div>
    <div className="who"><span className="tile sj"><img src="/landing/partners/superpowered-jalapenos.png" alt="" /></span>Superpowered Jalapeños<span className="chip">Robotics team</span></div>
    <h3>300 fasteners in a spreadsheet. <span>Now they just ask.</span></h3>
    <blockquote className="qt"><p>&#8220;We kept all 300 of our fasteners in an Excel sheet. We imported it into FindEZ AI, and now we just ask, like where our M4 screws are. It tells us the bin, what&#8217;s running low, what to restock and what we can use instead.&#8221;</p><cite>Hardware lead, Superpowered Jalape&#241;os, 2026</cite></blockquote>
   </div>
   <div className="mini"><div className="mh"><svg viewBox="0 0 100 100" width="20" height="20" aria-hidden="true"><use href="#mk" fill="#F5F5F6"/></svg>Ask FindEZ<span className="chip">Example data</span></div>
    <div className="chat stream" id="stream"><div className="mu">Where are my M4 screws?</div><div className="dots3"><i></i><i></i><i></i></div><div className="ma">Hardware wall, Bin A3<small>212 M4 × 20 socket head screws</small><div className="ins"><div><b>Running low</b><span className="low">M4 nylock nuts, 18 left</span></div><div><b>Restock</b><span>Order 200 M4 nylock nuts</span></div><div><b>Alternative</b><span>M4 × 16 screws in Bin A2 also fit</span></div></div></div></div></div>
  </article>
  <article className="st rv" id="ares" data-t="platform">
   <div>
    <div className="who"><span className="tile"><img src="/landing/partners/ares.svg" alt="" /></span>ARES<span className="chip">Platform</span></div>
    <h3>An inventory section, <span>powered by FindEZ AI.</span></h3>
    <p>ARES, the Atlas Resource &amp; Equipment System, uses FindEZ AI as the inventory section of its platform, so every part and tool in ARES can be found, counted and asked about.</p>
    <a className="lnk" href="https://aresftc.uvt.ro" target="_blank" rel="noopener">Visit ARES<svg width="12" height="12" viewBox="0 0 12 12" fill="none" stroke="#A1A1A6" strokeWidth="1.6" strokeLinecap="round" aria-hidden="true"><path d="M3.5 8.5l5-5M4.5 3.5h4v4"/></svg></a>
   </div>
   <div className="mini"><div className="mh"><img src="/landing/partners/ares.svg" alt="" />ARES<span className="ms">Inventory</span><span className="chip">Example data</span></div>
    <div className="mlist" id="mlist"><div className="mr"><span className="mi">M4 × 20 socket head screws</span><span className="ml2">Parts wall · Bin A3</span><span className="mc">212</span></div><div className="mr"><span className="mi">Servo hubs</span><span className="ml2">Workbench · Drawer 2</span><span className="mc low">2 left</span></div><div className="mr"><span className="mi">goBILDA 5203 motors</span><span className="ml2">Drive cabinet · Bin C1</span><span className="mc">6</span></div><div className="mr"><span className="mi">Battery chargers</span><span className="ml2">Electronics shelf</span><span className="mc">3</span></div></div>
    <div className="mf"><svg viewBox="0 0 100 100" width="13" height="13" aria-hidden="true"><use href="#mk" fill="#A1A1A6"/></svg>Inventory powered by <b>FindEZ AI</b></div></div>
  </article>
  <article className="st rv" id="atlas" data-t="team">
   <div>
    <div className="who"><span className="tile lt"><img src="/landing/partners/atlas-cnb.svg" alt="" /></span>Atlas CNB<span className="chip">Robotics team</span></div>
    <h3>The team behind ARES. <span>Their own parts, on FindEZ.</span></h3>
    <p>Atlas CNB built ARES and run their own parts and equipment through it, with FindEZ AI handling the inventory underneath.</p>
   </div>
   <div className="mini"><div className="mh"><img src="/landing/partners/ares.svg" alt="" />ARES<span className="ms">Ask</span><span className="chip">Example data</span></div>
    <div className="chat"><div className="mu">Do we have enough servo hubs for the new arm?</div><div className="ma">Not yet. 2 in Workbench, Drawer 2, and the arm needs 4.<div className="ins"><div><b>Restock</b><span>Order 2 servo hubs</span></div></div></div></div></div>
  </article>
  <div className="empty" id="empty"><h3>No companies listed yet.</h3><p>We&#8217;re starting to work with companies that keep physical stock. Yours could be the first one here.</p><a className="x-p w" href="#join">Become a partner</a></div>
 </div>
</section>

<section className="sec x-in">
 <div className="sh rv"><div><div className="tag mono">WAYS TO PARTNER</div><h2><span className="wd" style={{"transitionDelay": "0.000s"} as CSSProperties}>Three</span> <span className="wd" style={{"transitionDelay": "0.045s"} as CSSProperties}>ways</span> <span className="wd" style={{"transitionDelay": "0.090s"} as CSSProperties}>to</span> <span className="wd" style={{"transitionDelay": "0.135s"} as CSSProperties}>work</span> <span className="wd" style={{"transitionDelay": "0.180s"} as CSSProperties}>with</span> <span className="wd" style={{"transitionDelay": "0.225s"} as CSSProperties}>us.</span></h2></div></div>
 <div className="ways">
  <div className="way rv"><span className="ic"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#F5F5F6" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M4 7h16v12H4zM8 7V4h8v3M4 12h16"/></svg></span><h3>Use FindEZ</h3><p>Put your parts, tools and equipment on FindEZ and let your whole team ask it anything.</p><ul><li>Import your spreadsheet or snap your shelves</li><li>Help setting up your first spaces</li><li>Your story on this page</li></ul><span className="for">For robotics teams, labs and makerspaces</span></div>
  <div className="way rv"><span className="ic"><svg width="20" height="20" viewBox="0 0 100 100" aria-hidden="true"><use href="#mk" fill="#F5F5F6"/></svg></span><h3>Build it in</h3><p>Run the inventory part of your product on FindEZ AI, the way ARES does.</p><ul><li>FindEZ behind your inventory screens</li><li>A &#8220;Powered by FindEZ AI&#8221; badge</li><li>Working directly with our team</li></ul><span className="for">For platforms and software tools</span></div>
  <div className="way rv"><span className="ic"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="#F5F5F6" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M3 21V9l6-4v4l6-4v4l6-4v16zM7 21v-4h4v4"/></svg></span><h3>Roll it out</h3><p>Bring FindEZ to a company that keeps physical stock, from materials and packaging to finished goods.</p><ul><li>Set up across sites and teams</li><li>Import from your current sheets</li><li>A plan built around your stock</li></ul><span className="for">For workshops, manufacturers and brands</span></div>
 </div>
</section>

<section className="x-in" id="join">
 <div className="join rv" id="join-card"><canvas id="jdots" aria-hidden="true"></canvas>
  <div><div className="tag mono">BECOME A PARTNER</div><h2><span className="wd" style={{"transitionDelay": "0.000s"} as CSSProperties}>Build</span> <span className="wd" style={{"transitionDelay": "0.045s"} as CSSProperties}>with</span> <span className="wd" style={{"transitionDelay": "0.090s"} as CSSProperties}>FindEZ&nbsp;AI.</span><span><span className="wd" style={{"transitionDelay": "0.135s"} as CSSProperties}>Tell</span> <span className="wd" style={{"transitionDelay": "0.180s"} as CSSProperties}>us</span> <span className="wd" style={{"transitionDelay": "0.225s"} as CSSProperties}>about</span> <span className="wd" style={{"transitionDelay": "0.270s"} as CSSProperties}>your</span> <span className="wd" style={{"transitionDelay": "0.315s"} as CSSProperties}>team</span> <span className="wd" style={{"transitionDelay": "0.360s"} as CSSProperties}>or</span> <span className="wd" style={{"transitionDelay": "0.405s"} as CSSProperties}>company</span> <span className="wd" style={{"transitionDelay": "0.450s"} as CSSProperties}>and</span> <span className="wd" style={{"transitionDelay": "0.495s"} as CSSProperties}>how</span> <span className="wd" style={{"transitionDelay": "0.540s"} as CSSProperties}>you</span> <span className="wd" style={{"transitionDelay": "0.585s"} as CSSProperties}>keep</span> <span className="wd" style={{"transitionDelay": "0.630s"} as CSSProperties}>track</span> <span className="wd" style={{"transitionDelay": "0.675s"} as CSSProperties}>of</span> <span className="wd" style={{"transitionDelay": "0.720s"} as CSSProperties}>things</span> <span className="wd" style={{"transitionDelay": "0.765s"} as CSSProperties}>today.</span> <span className="wd" style={{"transitionDelay": "0.810s"} as CSSProperties}>We&#8217;ll</span> <span className="wd" style={{"transitionDelay": "0.855s"} as CSSProperties}>get</span> <span className="wd" style={{"transitionDelay": "0.900s"} as CSSProperties}>back</span> <span className="wd" style={{"transitionDelay": "0.945s"} as CSSProperties}>to</span> <span className="wd" style={{"transitionDelay": "0.990s"} as CSSProperties}>you.</span></span></h2></div>
  <PartnerForm />
 </div>
</section>
    <DirectoryReveals />
    <Filters />
    <DirectoryInventory />
    <TileMotion />
    <StoryChat />
    <FormRipples />
    <ScrollScenes />
    <Momentum />
  </main>;
}
