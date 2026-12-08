import {ProofStrip} from './ProofStrip';
import './shelf-to-photo.css';

export function ShelfToPhoto({children}) {
  return <section className="pm shelf-morph" id="pm">
    <div className="pm-st">
      <div className="hero-story shelf-paper">
        <ProofStrip/>
        <div className="shelf-flight" aria-hidden="true" inert/>
      </div>
      {children}
    </div>
  </section>;
}

const clamp = value => Math.max(0, Math.min(1, value));
const mix = (a,b,t) => a+(b-a)*t;
const smooth = (a,b,v) => {const t=clamp((v-a)/(b-a)); return t*t*(3-2*t);};
const ease = t => t < .5 ? 4*t*t*t : 1-Math.pow(-2*t+2,3)/2;
const palette = ['#2a2622','#ffffff','#ffffff','#5a6a84','#141416','#e6eae2','#ffffff','#3a3836','#f7f1e8'];
const rgb = color => [1,3,5].map(i=>parseInt(color.slice(i,i+2),16));

// All coordinates for flight are local to the sticky stage. The pinned
// renderer supplies its real photo rectangle and the same sampled pixels.
export function createShelfMorph(section, canvas) {
  const stage = canvas.parentElement;
  const paper = section.querySelector('.shelf-paper');
  const proof = paper.querySelector('.hv-proof');
  const rail = proof.querySelector('.hv-rail');
  const fly = paper.querySelector('.shelf-flight');
  const corners = [...proof.querySelectorAll('.hv-h')];
  const copy = [...stage.querySelectorAll('.pm-cp h2 b, .pm-ph')];
  const nav = document.getElementById('x-nav');
  const photoCopy=stage.querySelector('.pm-cp');
  let cards=[], marks=[], colors=[], cells=[], measured=null, lastT=-1;
  function reset() {
    cards=[]; marks=[]; colors=[]; measured=null; lastT=-1;
    fly.replaceChildren();
    proof.classList.remove('in-flight');
  }
  function build(frame) {
    reset();
    const origin=stage.getBoundingClientRect(), layer=canvas.getBoundingClientRect();
    const x=layer.left-origin.left+frame.px, y=layer.top-origin.top+frame.py;
    measured={x,y,w:frame.pw,h:frame.ph};
    const bounds=rail.getBoundingClientRect();
    const visible=[...rail.querySelectorAll('.hv-out')].map(el=>({el,r:el.getBoundingClientRect()}))
      .filter(({r})=>r.right>bounds.left && r.left<bounds.right && r.bottom>origin.top && r.top<origin.bottom);
    const distance=({r})=>Math.hypot(r.left+r.width/2-origin.left-x-frame.pw/2,r.top+r.height/2-origin.top-y-frame.ph/2);
    visible.sort((a,b)=>Number(a.el.matches('.hv-o3'))-Number(b.el.matches('.hv-o3')) || distance(b)-distance(a));
    cards=visible.map(({el,r},i)=>{
      const panel=document.createElement('div');
      const clone=el.cloneNode(true);
      clone.removeAttribute('id');
      clone.querySelectorAll('[id]').forEach(e=>e.removeAttribute('id'));
      const color=palette.find((_,i)=>el.matches('.hv-o'+(i+1))) || '#ffffff';
      colors.push(rgb(color));
      panel.className='shelf-panel';
      Object.assign(panel.style,{width:r.width+'px',height:r.height+'px',backgroundColor:color});
      panel.append(clone); fly.append(panel);
      return {panel,clone,x:r.left-origin.left,y:r.top-origin.top,w:r.width,h:r.height,angle:(i%2?1:-1)*(4+i*37%5)};
    });
    marks=corners.map(el=>{
      const r=el.getBoundingClientRect(), mark=document.createElement('i');
      mark.className='shelf-mark';fly.append(mark);
      return {mark,x:r.left-origin.left,y:r.top-origin.top,w:r.width};
    });
    proof.classList.add('in-flight');
  }
  function flight(t) {
    const f=measured;
    cards.forEach(({panel,clone,x,y,w,h,angle},j)=>{
      const k=clamp((t-.05-.19*j/Math.max(1,cards.length-1))/.28);
      const e=ease(k), arc=Math.sin(e*Math.PI);
      panel.style.transform='translate('+mix(x,f.x,e)+'px,'+(mix(y,f.y,e)-arc*stage.clientHeight*.09)+'px) rotate('+angle*arc+'deg) scale('+mix(1,f.w/w,e)+','+mix(1,f.h/h,e)+')';
      clone.style.opacity=1-smooth(0,.5,k);
      panel.style.setProperty('--shadow',String(arc));
      // The reorder card may be outside a manually scrolled rail. In that
      // case the last visible panel bleaches to white just before the handoff.
      panel.style.setProperty('--white',String(j===cards.length-1?smooth(.8,1,k):0));
      panel.style.opacity=t>=.52?0:1;
    });
    const k=ease(clamp((t-.08)/.4));
    marks.forEach(({mark,x,y,w},i)=>{
      mark.style.transform='translate('+mix(x,f.x+(i%2)*f.w-w/2,k)+'px,'+mix(y,f.y+(i>>1)*f.h-w/2,k)+'px) scale('+mix(1,.6,k)+')';
      mark.style.filter='invert('+smooth(.2,.55,t)+')';
      mark.style.opacity=1-smooth(.48,.60,t);
    });
  }
  function pixels(t,ctx,points,f) {
    if(cells.length!==points.length) cells=points.map(q=>({
      delay:.55*(q.u+q.v)/200+.45*Math.random(),layer:Math.random(),color:'rgb('+[q.cr,q.cg,q.cb].join(',')+')'
    }));
    const w=f.pw/60,h=f.ph/80;
    points.forEach((q,i)=>{
      const cell=cells[i], k=clamp((t-.52-cell.delay*.28)/.13);
      const middle=colors[Math.floor(cell.layer*colors.length)] || [255,255,255];
      if(k===1)ctx.fillStyle=cell.color;
      else if(k===0)ctx.fillStyle='#fff';
      else {
        const to=k<.5?middle:[q.cr,q.cg,q.cb],from=k<.5?[255,255,255]:middle;
        ctx.fillStyle='rgb('+to.map((c,j)=>Math.round(mix(from[j],c,k<.5?k*2:k*2-1))).join(',')+')';
      }
      const e=1-(1-k)**3, pop=1+.35*Math.sin(Math.PI*k);
      const sw=mix(w+1.2,w*.82,e)*pop,sh=mix(h+1.2,w*.82,e)*pop;
      const x=f.px+q.u/100*f.pw-sw/2,y=f.py+q.v/100*f.ph-sh/2;
      if(k===1)ctx.fillRect(x,y,sw,sh);
      else {
        const left=Math.max(f.px,x),top=Math.max(f.py,y);
        ctx.fillRect(left,top,Math.min(f.px+f.pw,x+sw)-left,Math.min(f.py+f.ph,y+sh)-top);
      }
    });
  }
  const homepage=section.closest('.landing-home');
  let lastColor='';
  function surface(top,t,reduced) {
    const entry=smooth(0,1,(innerHeight*.95-top)/(innerHeight*.55));
    const fade=reduced?smooth(.44,.56,t):smooth(.14,.60,t);
    const light=entry*(1-fade);
    const color='rgb('+[242,242,240].map(channel=>Math.round(light*channel)).join(',')+')';
    if(color!==lastColor){
      homepage.style.setProperty('--story-color',color);
      homepage.style.setProperty('--story-grain',String(.6*light));
      nav.dataset.theme=light>=.5?'light':'dark';
      nav.dataset.heroNav=light>=.5?'paper':'dark';
      lastColor=color;
    }
  }
  function render(t,reduced,frame) {
    if(t===1 && lastT===1)return;
    const fade=reduced?smooth(.44,.56,t):smooth(.14,.60,t);
    const head=reduced?0:smooth(0,.26,t);
    proof.style.setProperty('--lift',head);
    proof.style.setProperty('--captions',reduced?1:1-smooth(0,.10,t));
    proof.style.opacity=reduced?1-fade:1;
    proof.inert=t>0;
    if(t>0 && !reduced){
      if(!measured)build(frame);
      flight(t);
    } else if(measured)reset();
    copy.forEach((el,i)=>{
      const k=reduced?fade:1-(1-clamp((t-.60-.05*i)/.22))**3;
      el.style.opacity=k;
      el.style.transform='translateY('+(reduced?0:24*(1-k))+'px)';
    });
    canvas.style.opacity=reduced?fade:1;
    photoCopy.inert=t<.6;
    lastT=t;
  }
  return {reset,surface,render,pixels};
}
