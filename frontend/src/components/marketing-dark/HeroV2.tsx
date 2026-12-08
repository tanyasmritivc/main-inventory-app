'use client';
import Image from 'next/image';
import {useEffect,useLayoutEffect,useRef,useState} from 'react';

type Scene={cat:string;word:string;org:string;space:string;q:string;a:string;rows?:string[][];photo?:boolean};
const scenes:Scene[]=[
 {cat:'Warehouse',word:'warehouse',org:'Northline Goods',space:'Warehouse',q:'Which products sell out before the next delivery?',
  a:'3 products run out before Thursday\'s delivery at the current sales pace.',
  rows:[['Canvas tote, natural','SKU TT-NAT · 22 left','Out Tue','a'],['Linen napkins, set of 4','SKU LN-4 · 15 left','Out Tue','a'],['Ceramic mug, 12oz','SKU MG-12 · 40 left','Out Wed','a'],['Cedar candle','SKU CD-01 · 180 left','Fine','fine']]},
 {cat:'Shop stock',word:'stock',org:'Corner Market',space:'Stockroom',q:'What should I reorder before the weekend?',
  a:'At this week\'s pace, 3 items run out before Saturday.',
  rows:[['Oat milk, 1L','6 cases left','Order 18','a'],['12oz hot cups','140 left','Order 500','a'],['Cold brew filters','1 box left','Order 3','a'],['Receipt paper','24 rolls','Fine','fine']]},
 {cat:'Machines',word:'machines',org:'Ridgeline Fabrication',space:'Equipment',q:'Which machines are due for service?',
  a:'2 machines are due this month.',
  rows:[['CNC mill 2','1,940 run hours','Due Dec 12','a'],['Horizontal band saw','Blade at 80% wear','Due Dec 20','a'],['Lathe 1','Serviced Nov 30','Fine','fine']]},
 {cat:'Engineering',word:'parts',org:'Halcyon Labs',space:'Hardware',q:'Can we build 20 sensor boards with what we have?',
  a:'Not yet. You\'re short on 2 parts.',
  rows:[['10k resistors, 0603','1,200 on hand','Ready','fine'],['USB-C connectors','12 of 20','Short 8','a'],['ESP32 modules','14 of 20','Short 6','a']]},
 {cat:'Robotics',word:'shelves',org:'Team Voltage',space:'Pit cart',photo:true,q:'Add everything on this bench',
  a:'Found 6 kinds of parts and saved 51 items to Pit cart.'}];
const bench='/images/landing/hero-bench.jpg';
const boxes=[
  {label:'Traction wheel 1',bounds:[28.5,22,16.5,20]},
  {label:'Extension springs 24',bounds:[12,43,46,32]},
  {label:'30T gear 1',bounds:[71,55,13,16]},
  {label:'Socket head screws 14',bounds:[78,34,13,22]},
  {label:'GT2 pulleys 9',bounds:[14,74,47,26],below:true},
];
function track(name:string,props:Record<string,string>){
  navigator.sendBeacon?.('/api/events',JSON.stringify({name,props}));
}
export function HeroV2(){
  const hero=useRef<HTMLElement>(null);
  const column=useRef<HTMLDivElement>(null);
  const [index,setIndex]=useState(0);
  const [elapsed,setElapsed]=useState(0);
  const clock=useRef(0);
  const [paused,setPaused]=useState(false);
  const [reduced,setReduced]=useState(false);
  const [visible,setVisible]=useState(false);
  const scene=scenes[index];
  const interval=scene.photo?32:26;
  const sendTime=900+interval*scene.q.length+380;
  const answerTime=sendTime+600;
  const complete=answerTime+(scene.photo?2200:(scene.rows?.length??0)*130);
  const duration=complete+3400+400;
  const t=reduced?complete+1:elapsed;
  const typed=Math.max(0,Math.min(scene.q.length,Math.floor((t-900)/interval)));
  const sent=t>=sendTime;
  const fading=!reduced && t>=duration-400;

  useEffect(()=>{
    const el=hero.current;
    if(!el) return;
    const media=matchMedia('(prefers-reduced-motion: reduce)');
    const motion=()=>{
      setReduced(media.matches);
      if(media.matches){clock.current=0;setIndex(0);setElapsed(0);}
    };
    let onScreen=false;
    const visibility=()=>setVisible(onScreen && !document.hidden);
    const observer=new IntersectionObserver(([entry])=>{onScreen=entry.isIntersecting;visibility();});
    observer.observe(el);
    motion();
    media.addEventListener('change',motion);
    document.addEventListener('visibilitychange',visibility);
    return ()=>{observer.disconnect();media.removeEventListener('change',motion);document.removeEventListener('visibilitychange',visibility);};
  },[]);
  useEffect(()=>{
    if(paused || reduced || !visible) return;
    let previous=performance.now();
    const timer=window.setInterval(()=>{
      const now=performance.now();
      clock.current+=now-previous;
      previous=now;
      if(clock.current>=duration){
        clock.current=0;
        setIndex(i=>(i+1)%scenes.length);
      }
      setElapsed(clock.current);
    },32);
    return ()=>clearInterval(timer);
  },[index,paused,reduced,visible,duration]);
  useEffect(()=>{
    const handle=(event:MouseEvent)=>{
      const anchor=event.target instanceof Element?event.target.closest('a'):null;
      if(!anchor)return;
      let cta=anchor.dataset.cta;
      if(!cta && anchor.closest('#x-nav')){
        if(anchor.pathname==='/desktop') cta='nav_download';
        if(anchor.pathname==='/book-demo') cta='nav_demo';
      }
      if(cta) track('hero_cta_click',{cta,scene:scene.cat});
    };
    document.addEventListener('click',handle,true);
    return ()=>document.removeEventListener('click',handle,true);
  },[scene.cat]);
  useEffect(()=>{
    const section=hero.current;
    const wrapper=section?.parentElement;
    const proof=document.getElementById('hv-proof');
    const nav=document.getElementById('x-nav');
    if(!section || !wrapper || !proof || !nav) return;
    const copy=section.querySelector<HTMLElement>('#hv-copy');
    const mark=section.querySelector<SVGElement>('#hv-mk');
    function update(){
      if(!proof || !wrapper || !nav)return;
      const rect=proof.getBoundingClientRect();
      const fraction=Math.min(1,Math.max(0,(innerHeight*.95-rect.top)/(innerHeight*.55)));
      const blend=fraction*fraction*(3-2*fraction);
      const light=rect.bottom>52 && blend>=.5;
      wrapper.style.setProperty('--hero-paper','rgb('+[242,242,240].map(c=>Math.round(c*blend)).join(',')+')');
      wrapper.style.setProperty('--hero-grain',String(.6*blend));
      if(copy)copy.style.opacity=String(1-Math.min(1,scrollY/(innerHeight*.55))*.85);
      if(mark){mark.style.transform=reduced?'none':'translateY('+scrollY*.18+'px)';mark.style.opacity=String(Math.max(0,1-blend*3));}
      nav.dataset.theme=light?'light':'dark';
      if(rect.bottom>52)nav.dataset.heroNav=light?'paper':'dark';
      else delete nav.dataset.heroNav;
    }
    update();window.addEventListener('scroll',update,{passive:true});window.addEventListener('resize',update);
    return ()=>{window.removeEventListener('scroll',update);window.removeEventListener('resize',update);delete nav.dataset.heroNav;nav.dataset.theme='dark';};
  },[reduced]);
  useLayoutEffect(()=>{
    const el=column.current;
    if(!el || !el.parentElement)return;
    const fit=()=>{if(el.parentElement)el.style.transform='translateY('+Math.min(0,el.parentElement.clientHeight-20-el.scrollHeight)+'px)';};
    const observer=new ResizeObserver(fit);
    observer.observe(el);observer.observe(el.parentElement);fit();
    return ()=>observer.disconnect();
  },[index]);
  function choose(i:number){
    track('hero_category_click',{category:scenes[i].cat});
    clock.current=0;setElapsed(0);setIndex(i);
  }
  const messages=<>
    {sent && <div className="hv-msg hv-rt hv-in"><div className="hv-me">{scene.photo&&<Image src={bench} width={40} height={32} alt=""/>}{scene.q}</div></div>}
    {t>=answerTime && (scene.photo?<div className="hv-msg hv-in"><div className="hv-ph">
      <Image src={bench} width={840} height={630} alt="A workbench of parts"/>
      {boxes.map(({label,bounds,below},i)=><div key={label} className={'hv-bx'+(below?' hv-dn':'')+(t>=answerTime+1050+i*150?' hv-in':'')}
        style={{left:bounds[0]+'%',top:bounds[1]+'%',width:bounds[2]+'%',height:bounds[3]+'%'}}><span>{label}</span></div>)}
      {t>=answerTime+200 && <div className="hv-scan hv-go2"/>}
    </div>{t>=complete&&<p className="hv-saved">{scene.a}</p>}</div>:
    <div className="hv-msg hv-in"><div className="hv-ai"><p>{scene.a}</p><div className="hv-res">
      {scene.rows?.map(([name,detail,chip,style],i)=><div className={'hv-r'+(t>=answerTime+i*130?' hv-in':'')} key={name}>
        <span>{name}<br/><small>{detail}</small></span><span className={'hv-chip hv-'+style}>{chip}</span></div>)}
    </div></div></div>)}
  </>;
return <section ref={hero} className="hv-hero hv-pad" data-paused={paused || !visible}><svg width="0" height="0" style={{"position": "absolute"}} aria-hidden="true"><defs><path id="hv-mkp" d="M12 24A12 12 0 0 1 24 12L40.5 12A5 5 0 0 1 45.5 17L45.5 38.5A4.5 4.5 0 0 0 50 43A4.5 4.5 0 0 0 54.5 38.5L54.5 17A5 5 0 0 1 59.5 12L76 12A12 12 0 0 1 88 24L88 40.5A5 5 0 0 1 83 45.5L61.5 45.5A4.5 4.5 0 0 0 57 50A4.5 4.5 0 0 0 61.5 54.5L83 54.5A5 5 0 0 1 88 59.5L88 76A12 12 0 0 1 76 88L59.5 88A5 5 0 0 1 54.5 83L54.5 61.5A4.5 4.5 0 0 0 50 57A4.5 4.5 0 0 0 45.5 61.5L45.5 83A5 5 0 0 1 40.5 88L24 88A12 12 0 0 1 12 76L12 59.5A5 5 0 0 1 17 54.5L38.5 54.5A4.5 4.5 0 0 0 43 50A4.5 4.5 0 0 0 38.5 45.5L17 45.5A5 5 0 0 1 12 40.5Z"/></defs></svg>
 <div className="hv-mkw"><svg className="hv-mk" id="hv-mk" viewBox="0 0 100 100" aria-hidden="true"><g transform="rotate(-12 50 50)"><use href="#hv-mkp"/></g></svg></div>
 <div className="hv-inner" id="hv-copy">
  <h1>The Intelligence behind your physical resources. <span className="hv-g">Scan your <span className={fading ? "hv-sw hv-out" : "hv-sw"}><span id="hv-w">{scene.word}</span></span>. Talk to your inventory. Find what you need.</span></h1>
  <div className="hv-ctas"><a className="hv-btn hv-w hv-lg" href="https://apps.apple.com/us/app/findez-ai/id6760401697" data-cta="download_iphone"><svg viewBox="0 0 24 24" fill="currentColor"><path d="M16.4 12.6c0-2.6 2.1-3.8 2.2-3.9-1.2-1.8-3.1-2-3.7-2-1.6-.2-3.1.9-3.9.9s-2-.9-3.4-.9C5.9 6.8 4.3 7.8 3.4 9.3c-1.8 3.1-.5 7.7 1.3 10.2.9 1.2 1.9 2.6 3.2 2.5 1.3-.1 1.8-.8 3.3-.8s2 .8 3.4.8c1.4 0 2.3-1.3 3.1-2.5 1-1.4 1.4-2.8 1.4-2.9 0 0-2.7-1-2.7-4zM13.9 5c.7-.9 1.2-2 1-3.2-1 0-2.3.7-3 1.6-.7.8-1.2 2-1.1 3.1 1.2.1 2.3-.6 3.1-1.5z"/></svg>Download for iPhone</a><a className="hv-btn hv-d hv-lg" href="/signin" data-cta="open_web_app">Open the web app</a></div>
  <p className="hv-fa">Free through Founders Access</p>
 </div>
 <div className="hv-tourw" id="hv-tourw">
  <div className="hv-tour" id="x-stage" aria-label="FindEZ web app, sample data">
   <div className="hv-sb"><div className="hv-sbh"><div className="hv-brand"><svg viewBox="0 0 100 100"><use href="#hv-mkp" fill="currentColor"/></svg>FindEZ</div><i></i></div>
    <div className="hv-org"><i id="hv-orgI">{scene.org[0]}</i><span id="hv-orgN">{scene.org}</span><em>⌄</em></div>
    <div className="hv-sl">Organization</div><div className="hv-ni hv-on">New chat</div><div className="hv-ni">Spaces</div><div className="hv-ni">Tools</div><div className="hv-ni">CAD Intelligence</div><div className="hv-ni">Connections</div>
    <div className="hv-sl">Manage</div><div className="hv-ni">Workspaces</div><div className="hv-ni">People</div><div className="hv-ni">Organization settings</div>
    <div className="hv-fa2">Founders Access <span>↗</span></div><div className="hv-me2"><i>A</i><div>Alex<small>Profile and settings</small></div></div></div>
   <div className="hv-mn"><div className="hv-tb"><b id="hv-tbN">{scene.org}</b><span className="hv-crumb" id="hv-tbS">/ {scene.space}</span><span className="hv-go">⌕ Go to… ⌘K</span><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#C7C7CC" strokeWidth="1.7"><path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20a2 2 0 0 0 4 0"/></svg><span className="hv-av">A</span></div>
    <div className="hv-chat" id="hv-chat"><div className="hv-empty" id="hv-empty" style={{opacity:sent?0:1}}><div><h4>What&apos;s in your world?</h4></div></div><div ref={column} className="hv-col" key={index}>{messages}</div></div>
    <div className="hv-box"><div className={typed && !sent ? "hv-tx hv-typed":"hv-tx"} id="hv-tx">{typed && !sent ? <>{scene.q.slice(0,typed)}<span className="hv-cur"/></> : "Ask about your inventory…"}</div><div className="hv-row"><span style={{"color": "var(--g1)", "fontSize": "20px", "lineHeight": "1"}}>+</span><span className={scene.photo && typed && !sent ? "hv-att hv-in":"hv-att"} id="hv-att"><Image src={bench} width={52} height={44} alt=""/>bench.jpg</span><span className={typed === scene.q.length && !sent ? "hv-send hv-on" : "hv-send"} id="hv-send"><svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="#000" strokeWidth="2.4"><path d="M12 19V5M5 12l7-7 7 7"/></svg></span></div></div>
   </div>
  </div>
  <div className="hv-under"><button type="button" className={"hv-pill"+(reduced?" hv-pause-hidden":"")} aria-pressed={paused} onClick={()=>setPaused(!paused)}>{paused?"▶ Play":"❚❚ Pause"}</button><div className="hv-cats">{scenes.map((item,i)=><button type="button" disabled={reduced} aria-pressed={i===index} className={i===index?"hv-on":""} key={item.cat} onClick={()=>choose(i)}>{item.cat}</button>)}</div><span className="hv-pill" style={{"cursor": "default"}}>Sample data</span></div>
 </div>
</section>;
}
