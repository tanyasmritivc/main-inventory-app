import Link from "next/link";
import Image from "next/image";
import {Devices} from "./devices";

export function Symbols() {
  return (
<svg width="0" height="0" style={{position: "absolute"}} aria-hidden="true"><defs>
<path id="mkp" d="M12 24A12 12 0 0 1 24 12L40.5 12A5 5 0 0 1 45.5 17L45.5 38.5A4.5 4.5 0 0 0 50 43A4.5 4.5 0 0 0 54.5 38.5L54.5 17A5 5 0 0 1 59.5 12L76 12A12 12 0 0 1 88 24L88 40.5A5 5 0 0 1 83 45.5L61.5 45.5A4.5 4.5 0 0 0 57 50A4.5 4.5 0 0 0 61.5 54.5L83 54.5A5 5 0 0 1 88 59.5L88 76A12 12 0 0 1 76 88L59.5 88A5 5 0 0 1 54.5 83L54.5 61.5A4.5 4.5 0 0 0 50 57A4.5 4.5 0 0 0 45.5 61.5L45.5 83A5 5 0 0 1 40.5 88L24 88A12 12 0 0 1 12 76L12 59.5A5 5 0 0 1 17 54.5L38.5 54.5A4.5 4.5 0 0 0 43 50A4.5 4.5 0 0 0 38.5 45.5L17 45.5A5 5 0 0 1 12 40.5Z"/>
<symbol id="apl" viewBox="0 0 24 24"><path fill="currentColor" d="M16.4 12.6c0-2.6 2.1-3.8 2.2-3.9-1.2-1.8-3.1-2-3.7-2-1.6-.2-3.1.9-3.9.9s-2-.9-3.4-.9C5.9 6.8 4.3 7.8 3.4 9.3c-1.8 3.1-.5 7.7 1.3 10.2.9 1.2 1.9 2.6 3.2 2.5 1.3-.1 1.8-.8 3.3-.8s2 .8 3.4.8c1.4 0 2.3-1.3 3.1-2.5 1-1.4 1.4-2.8 1.4-2.9 0 0-2.7-1-2.7-4zM13.9 5c.7-.9 1.2-2 1-3.2-1 0-2.3.7-3 1.6-.7.8-1.2 2-1.1 3.1 1.2.1 2.3-.6 3.1-1.5z"/></symbol>
<symbol id="cam" viewBox="0 0 24 24"><g fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M4 8h3l2-2h6l2 2h3v11H4z"/><circle cx="12" cy="13" r="3.4"/></g></symbol>
<symbol id="up" viewBox="0 0 24 24"><path d="M12 19V5M6 11l6-6 6 6" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round"/></symbol>
</defs></svg>
  );
}

export function Actions() {
  return (
<div className="ctas"><a className="btn k lg" data-cta="download_iphone" href="https://apps.apple.com/us/app/findez-ai/id6760401697"><svg><use href="#apl"/></svg>Download for iPhone</a><a className="btn o lg" data-cta="open_web_app" href="/signin">Open the web app</a></div>
  );
}

export function Hero() {
  return (
<section className="pin" id="pin"><div className="stg" id="stg">
 <div className="glow"></div>
 <div className="htx pad" id="htx">
  <h1 className="H">Talk to your<br />inventory<span className="dot">.</span></h1>
  <p className="sub">Scan a shelf or add items, then ask what you have, where it is, and what&apos;s running low.</p>
  <Actions />
  <p className="free">Free through Founders Access</p>
 </div>
    <Devices />
 <div className="cap2" id="capD"><small>On desktop</small><b>See everything in one place.</b><p>Every space, item, photo and count, updated the moment you say it.</p></div>
 <div className="cap2" id="capP"><small>On your phone</small><b>Just tell it.</b><p>Add, edit, move or ask, in plain words.</p></div>
 <p className="fig" id="fig"><span>Halcyon Robotics, a small hardware company. Sample data.</span></p>
</div></section>
  );
}

export function ProofStrip() {
  return (
<section className="proof" id="proof"><div className="pst">
 <div className="phd pad"><h2 className="H">One shelf in. <span>Everything out<span className="dot">.</span></span></h2><p>Labels, reorder lists, service dates, CAD checks and answers. Real things FindEZ makes for shops, warehouses, workshops and labs.</p></div>
 <div className="strip"><i className="h" style={{left: "max(4vw,16px)", top: "6px"}}></i><i className="h" style={{right: "max(4vw,16px)", top: "6px"}}></i><i className="h" style={{left: "max(4vw,16px)", bottom: "34px"}}></i><i className="h" style={{right: "max(4vw,16px)", bottom: "34px"}}></i>
  <div className="rail" id="prail">
   <figure className="cd"><div className="out o1"><Image unoptimized width={300} height={250} src="/landing-talk/card-parts-tray.jpg" alt="A parts tray with detection boxes" /><div className="bx" style={{left: "28.5%", top: "23%", width: "16.5%", height: "17%"}}><span>Traction wheel 1</span></div><div className="bx" style={{left: "12%", top: "43%", width: "46%", height: "32%"}}><span>Extension springs 24</span></div><div className="bx" style={{left: "70%", top: "54%", width: "14%", height: "16%"}}><span>30T gear 1</span></div></div><figcaption>Robotics · Auto extract</figcaption></figure>
   <figure className="cd"><div className="out o2"><div className="lab"><div style={{display: "flex", justifyContent: "space-between", alignItems: "flex-start", gap: "10px"}}><div><small style={{color: "#8E8E93"}}>Finished goods</small><br /><b>Oud eau de parfum, 50ml</b><div style={{marginTop: "6px"}}>Box of 12</div></div><svg className="qr" viewBox="0 0 9 9" shapeRendering="crispEdges"><rect x="0" y="0" width="1" height="1"></rect><rect x="1" y="0" width="1" height="1"></rect><rect x="2" y="0" width="1" height="1"></rect><rect x="4" y="0" width="1" height="1"></rect><rect x="6" y="0" width="1" height="1"></rect><rect x="7" y="0" width="1" height="1"></rect><rect x="8" y="0" width="1" height="1"></rect><rect x="0" y="1" width="1" height="1"></rect><rect x="1" y="1" width="1" height="1"></rect><rect x="2" y="1" width="1" height="1"></rect><rect x="4" y="1" width="1" height="1"></rect><rect x="6" y="1" width="1" height="1"></rect><rect x="7" y="1" width="1" height="1"></rect><rect x="8" y="1" width="1" height="1"></rect><rect x="0" y="2" width="1" height="1"></rect><rect x="1" y="2" width="1" height="1"></rect><rect x="2" y="2" width="1" height="1"></rect><rect x="4" y="2" width="1" height="1"></rect><rect x="5" y="2" width="1" height="1"></rect><rect x="6" y="2" width="1" height="1"></rect><rect x="7" y="2" width="1" height="1"></rect><rect x="8" y="2" width="1" height="1"></rect><rect x="1" y="3" width="1" height="1"></rect><rect x="2" y="3" width="1" height="1"></rect><rect x="3" y="3" width="1" height="1"></rect><rect x="6" y="3" width="1" height="1"></rect><rect x="7" y="3" width="1" height="1"></rect><rect x="0" y="4" width="1" height="1"></rect><rect x="2" y="4" width="1" height="1"></rect><rect x="3" y="4" width="1" height="1"></rect><rect x="6" y="4" width="1" height="1"></rect><rect x="7" y="4" width="1" height="1"></rect><rect x="8" y="4" width="1" height="1"></rect><rect x="0" y="5" width="1" height="1"></rect><rect x="1" y="5" width="1" height="1"></rect><rect x="2" y="5" width="1" height="1"></rect><rect x="5" y="5" width="1" height="1"></rect><rect x="0" y="6" width="1" height="1"></rect><rect x="1" y="6" width="1" height="1"></rect><rect x="2" y="6" width="1" height="1"></rect><rect x="5" y="6" width="1" height="1"></rect><rect x="6" y="6" width="1" height="1"></rect><rect x="7" y="6" width="1" height="1"></rect><rect x="8" y="6" width="1" height="1"></rect><rect x="0" y="7" width="1" height="1"></rect><rect x="1" y="7" width="1" height="1"></rect><rect x="2" y="7" width="1" height="1"></rect><rect x="5" y="7" width="1" height="1"></rect><rect x="0" y="8" width="1" height="1"></rect><rect x="1" y="8" width="1" height="1"></rect><rect x="2" y="8" width="1" height="1"></rect><rect x="3" y="8" width="1" height="1"></rect><rect x="7" y="8" width="1" height="1"></rect><rect x="8" y="8" width="1" height="1"></rect></svg></div><div style={{display: "flex", justifyContent: "space-between", fontWeight: "600"}}><span>SKU OUD-50</span><span>240 units</span></div></div></div><figcaption>Product brand · Shelf label</figcaption></figure>
   <figure className="cd"><div className="out o3"><div className="t"><b>Reorder before Saturday</b></div><small>Maison Oud, at this week&apos;s sales pace</small><div className="rl"><span>Glass bottles, 50ml</span><em>Order 500</em></div><div className="rl"><span>Atomizer caps</span><em>Order 500</em></div><div className="rl"><span>Gift boxes, black</span><em>Order 120</em></div><div className="rl"><span>Shipping cartons</span><em className="f">Fine</em></div></div><figcaption>Product brand · Reorder list</figcaption></figure>
   <figure className="cd"><div className="out o4"><q>“How many 12oz mugs do we have across both locations?”</q><p><b>64 total.</b> 40 in Warehouse, 24 at the Shop.</p></div><figcaption>Warehouse · Ask</figcaption></figure>
   <figure className="cd"><div className="out o5"><div className="hd2"><span>drivetrain_v4 · CAD check</span><span>8 parts</span></div><div className="rr"><span>5mm hex shaft</span><span>4</span><span>6</span><span className="stt">Ready</span></div><div className="rr"><span>96mm mecanum wheel</span><span>4</span><span>2</span><span className="stt s">Short 2</span></div><div className="rr"><span>Pillow block bearing</span><span>8</span><span>12</span><span className="stt">Ready</span></div><div className="rr"><span>M4 nylock nut</span><span>64</span><span>40</span><span className="stt s">Short 24</span></div><div className="rr"><span>U-channel, 288mm</span><span>2</span><span>3</span><span className="stt">Ready</span></div></div><figcaption>Engineering · CAD check</figcaption></figure>
   <figure className="cd"><div className="out o9"><div className="t"><b>Service schedule</b><small>Ridgeline Fabrication</small></div><div className="sv2"><span>CNC mill 2<small>1,940 run hours</small></span><i className="a">Due Dec 12</i></div><div className="sv2"><span>Horizontal band saw<small>Blade at 80% wear</small></span><i className="a">Due Dec 20</i></div><div className="sv2"><span>Forklift<small>Last check Oct 3</small></span><i>Jan 4</i></div><div className="sv2"><span>Lathe 1<small>Serviced Nov 30</small></span><i>Fine</i></div></div><figcaption>Machines · Service</figcaption></figure>
   <figure className="cd"><div className="out o6"><b style={{fontSize: "14px"}}>Who has it?</b><div style={{color: "#6E6E73", marginBottom: "8px"}}>Shared tools</div><div className="row"><span>Cordless drill</span><span>Sam</span></div><div className="row"><span>Label maker</span><span>Priya</span></div><div className="row"><span>Torque wrench</span><span>In</span></div><div style={{marginTop: "12px", fontWeight: "600"}}>2 out, due back Friday</div></div><figcaption>Workshop · Check out</figcaption></figure>
   <figure className="cd"><div className="out o7"><div style={{display: "flex", justifyContent: "space-between", fontSize: "13px"}}><b style={{fontWeight: "600"}}>12oz hot cups</b><span style={{color: "#B06F14", fontWeight: "600"}}>Running low</span></div><svg viewBox="0 0 300 150" preserveAspectRatio="none" className="line"><line x1="0" x2="300" y1="68.57894736842104" y2="68.57894736842104" stroke="#E0942E" strokeDasharray="4 4" strokeWidth="1.5"></line><text x="8" y="84.57894736842104" fontSize="11" fill="#9A5B10" fontFamily="inherit">Needed for the weekend: 420</text><polyline fill="none" stroke="#0B0B0C" strokeWidth="2.2" strokeLinejoin="round" points="8,20.42105263157896 33.81818181818181,25.23684210526315 59.63636363636363,33.26315789473685 85.45454545454545,38.07894736842104 111.27272727272727,46.10526315789474 137.0909090909091,52.526315789473685 162.9090909090909,60.55263157894737 188.72727272727272,71.78947368421053 214.54545454545453,83.02631578947368 240.36363636363637,94.26315789473685 266.1818181818182,103.89473684210526 292,113.52631578947368"></polyline><circle cx="292" cy="113.52631578947368" r="5" fill="#E0942E"></circle><text x="284" y="131.5263157894737" textAnchor="end" fontSize="12" fontWeight="600" fill="#0B0B0C" fontFamily="inherit">140 left</text></svg></div><figcaption>Shop stock · Running low</figcaption></figure>
   <figure className="cd"><div className="out o8"><Image unoptimized width={240} height={290} src="/landing-talk/card-pulley-bin.jpg" alt="A bin of GT2 pulleys" /><div className="bx" style={{left: "6%", top: "8%", width: "82%", height: "62%"}}><span>GT2 timing pulleys 38</span></div></div><figcaption>Engineering · Auto extract</figcaption></figure>
  </div>
 </div>
 <p className="psample">Sample data</p>
</div></section>
  );
}

export function FoundersPanel() {
  return (
<section className="pad" style={{paddingBottom: "clamp(80px,10vw,140px)"}}><div className="fa" id="fa"><h2 className="H">Get in early<span className="dot" style={{color: "#7E8FE6"}}>.</span></h2><p>Every feature, free while we get ready for launch.</p><Actions /><p className="fine">Paid plans may come later. Changes are always announced in advance.</p></div></section>
  );
}

export function Footer() {
  return (
<footer className="pad" style={{borderTop: "1px solid var(--ln)"}}><Link href="/" className="brand" style={{fontSize: "16px"}}><svg viewBox="0 0 100 100"><use href="#mkp" fill="currentColor"/></svg>FindEZ AI</Link><div className="fl"><a href="/solutions">Solutions</a><a href="/cad-intelligence">CAD Intelligence</a><a href="/docs/api">Developers</a><a href="/privacy">Privacy</a><a href="/terms">Terms</a></div><span>© 2026 AI Robots Inc.</span></footer>
  );
}
