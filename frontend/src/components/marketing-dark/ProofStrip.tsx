'use client';
import Image from 'next/image';
import {useRef,useLayoutEffect} from 'react';

const y = (value:number) => 136 - value / 760 * 122;
const points = [720,690,640,610,560,520,470,400,330,260,200,140].map((v,i) => (8+i*284/11)+','+y(v)).join(' ');
const qrCells = (() => {
  let seed=7;
  const cells=[];
  for (let y=0;y<9;y++) for (let x=0;x<9;x++) {
    const finder=(x<3 && (y<3 || y>=6)) || (x>=6 && y<3);
    if (finder || (seed=seed*16807%2147483647)/2147483647>.55)
      cells.push(<rect key={y*9+x} x={x} y={y} width="1" height="1"/>);
  }
  return cells;
})();
export function ProofStrip(){
  const rail=useRef<HTMLDivElement>(null);
  useLayoutEffect(()=>{
    const el=rail.current;
    if(el && window.innerWidth>700) el.scrollLeft=(el.scrollWidth-el.clientWidth)/2;
  },[]);
  return <section className="hv-proof" id="hv-proof" aria-label="What FindEZ makes">
 <div className="hv-hd hv-pad"><h2>One shelf in. <span>Everything out.</span></h2><p>Labels, reorder lists, service dates, CAD checks and answers. Real things FindEZ makes for shops, warehouses, workshops and labs.</p></div>
 <div className="hv-strip">
  <i className="hv-h" style={{"left": "max(4vw,16px)", "top": "14px"}}></i><i className="hv-h" style={{"right": "max(4vw,16px)", "top": "14px"}}></i><i className="hv-h" style={{"left": "max(4vw,16px)", "bottom": "20px"}}></i><i className="hv-h" style={{"right": "max(4vw,16px)", "bottom": "20px"}}></i>
  <div className="hv-rail" ref={rail} id="hv-rail" tabIndex={0} role="region" aria-label="Inventory examples">
   <figure className="hv-cd"><div className="hv-out hv-o1"><Image src="/images/landing/shelf-tray.jpg" width={300} height={250} alt="A parts tray with detection boxes" /><div className="hv-bx" style={{"left": "28.5%", "top": "23%", "width": "16.5%", "height": "17%"}}><span>Traction wheel 1</span></div><div className="hv-bx" style={{"left": "12%", "top": "43%", "width": "46%", "height": "32%"}}><span>Extension springs 24</span></div><div className="hv-bx" style={{"left": "70%", "top": "54%", "width": "14%", "height": "16%"}}><span>30T gear 1</span></div></div><figcaption>Robotics · Auto extract</figcaption></figure>
   <figure className="hv-cd"><div className="hv-out hv-o2"><div className="hv-lab"><div style={{"display": "flex", "justifyContent": "space-between", "alignItems": "flex-start", "gap": "10px"}}><div><small style={{"color": "#8E8E93"}}>Stockroom</small><br/><b>Oat milk, 1L</b><div style={{"marginTop": "6px"}}>Case of 6</div></div><svg className="hv-qr" id="hv-qr" viewBox="0 0 9 9" shapeRendering="crispEdges">{qrCells}</svg></div><div style={{"display": "flex", "justifyContent": "space-between", "fontWeight": "600"}}><span>SKU OM-1L</span><span>6 cases</span></div></div></div><figcaption>Shop stock · Shelf label</figcaption></figure>
   <figure className="hv-cd"><div className="hv-out hv-o3"><div className="hv-t"><b>Reorder before Saturday</b></div><small>Corner Market, at this week&apos;s pace</small>
    <div className="hv-rl"><span>Oat milk, 1L</span><em>18 cases</em></div><div className="hv-rl"><span>12oz hot cups</span><em>500</em></div><div className="hv-rl"><span>Cold brew filters</span><em>3 boxes</em></div><div className="hv-rl"><span>Receipt paper</span><em className="hv-f">Fine</em></div></div><figcaption>Shop stock · Reorder list</figcaption></figure>
   <figure className="hv-cd"><div className="hv-out hv-o4"><q>“How many 12oz mugs do we have across both locations?”</q><p><b>64 total.</b> 40 in Warehouse, 24 at the Shop.</p></div><figcaption>Warehouse · Ask</figcaption></figure>
   <figure className="hv-cd"><div className="hv-out hv-o5"><div className="hv-hd2"><span>drivetrain_v4 · CAD check</span><span>8 parts</span></div>
    <div className="hv-rr"><span>5mm hex shaft</span><span>4</span><span>6</span><span className="hv-st">Ready</span></div><div className="hv-rr"><span>96mm mecanum wheel</span><span>4</span><span>2</span><span className="hv-st hv-s">Short 2</span></div><div className="hv-rr"><span>Pillow block bearing</span><span>8</span><span>12</span><span className="hv-st">Ready</span></div><div className="hv-rr"><span>M4 nylock nut</span><span>64</span><span>40</span><span className="hv-st hv-s">Short 24</span></div><div className="hv-rr"><span>U-channel, 288mm</span><span>2</span><span>3</span><span className="hv-st">Ready</span></div></div><figcaption>Engineering · CAD check</figcaption></figure>
   <figure className="hv-cd"><div className="hv-out hv-o9"><div className="hv-t"><b>Service schedule</b><small>Ridgeline Fabrication</small></div>
    <div className="hv-sv2"><span>CNC mill 2<small>1,940 run hours</small></span><i className="hv-a">Due Dec 12</i></div><div className="hv-sv2"><span>Horizontal band saw<small>Blade at 80% wear</small></span><i className="hv-a">Due Dec 20</i></div><div className="hv-sv2"><span>Forklift<small>Last check Oct 3</small></span><i>Jan 4</i></div><div className="hv-sv2"><span>Lathe 1<small>Serviced Nov 30</small></span><i>Fine</i></div></div><figcaption>Machines · Service</figcaption></figure>
   <figure className="hv-cd"><div className="hv-out hv-o6"><b style={{"fontSize": "14px"}}>Who has it?</b><div style={{"color": "#5E6B58", "marginBottom": "8px"}}>Shared tools</div><div className="hv-row"><span>Cordless drill</span><span>Sam</span></div><div className="hv-row"><span>Label maker</span><span>Priya</span></div><div className="hv-row"><span>Torque wrench</span><span>In</span></div><div style={{"marginTop": "12px", "fontWeight": "600"}}>2 out, due back Friday</div></div><figcaption>Workshop · Check out</figcaption></figure>
   <figure className="hv-cd"><div className="hv-out hv-o7"><div style={{"display": "flex", "justifyContent": "space-between", "fontSize": "13px"}}><b style={{"fontWeight": "600"}}>12oz hot cups</b><span style={{"color": "#B06F14", "fontWeight": "600"}}>Running low</span></div><svg viewBox="0 0 300 150" preserveAspectRatio="none" aria-label="Hot cup inventory fell from 720 to 140" role="img"><line x1="0" x2="300" y1={y(420)} y2={y(420)} stroke="#E0942E" strokeDasharray="4 4" strokeWidth="1.5"/><text x="8" y={y(420)+16} fontSize="11" fill="#9A5B10">Needed for the weekend: 420</text><polyline fill="none" stroke="#0B0B0C" strokeWidth="2.2" strokeLinejoin="round" points={points}/><circle cx="292" cy={y(140)} r="5" fill="#E0942E"/><text x="284" y={y(140)+18} textAnchor="end" fontSize="12" fontWeight="600" fill="#0B0B0C">140 left</text></svg></div><figcaption>Shop stock · Running low</figcaption></figure>
   <figure className="hv-cd"><div className="hv-out hv-o8"><Image src="/images/landing/pulley-bin.jpg" width={240} height={290} alt="A bin of GT2 pulleys" /><div className="hv-bx" style={{"left": "6%", "top": "8%", "width": "82%", "height": "62%"}}><span>GT2 timing pulleys 38</span></div></div><figcaption>Engineering · Auto extract</figcaption></figure>
  </div>
 </div>
 <p className="hv-sample hv-pad">Sample data</p>
 </section>;
}
