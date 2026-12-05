'use client';

import { useEffect, useRef } from 'react';
import styles from './cad-intelligence-section.module.css';

type Vector = readonly [number, number, number];
type Part = { name: string; status: string; offset: Vector; anchor: Vector; label: readonly [number, number] };
const parts: readonly Part[] = [
  { name: 'U-channel, 288mm', status: 'Ready', offset: [0,-1.6,0], anchor: [-.6,-.75,.9], label: [30,700] },
  { name: '5mm hex shaft', status: 'Ready', offset: [0,.9,0], anchor: [3.6,0,0], label: [690,250] },
  { name: '96mm mecanum wheel', status: 'Short 2', offset: [-1.8,0,0], anchor: [-2.8,0,0], label: [30,90] },
  { name: '14T pinion gear', status: 'Ready', offset: [1.4,.5,0], anchor: [1.8,.6,0], label: [690,80] },
  { name: 'Pillow block bearing', status: 'Ready', offset: [0,.5,-1.2], anchor: [1.1,.35,-.35], label: [690,410] },
  { name: 'M4 nylock nut', status: 'Short 24', offset: [1,-.2,1.6], anchor: [2.4,-.7,1.6], label: [30,580] },
];

const cosine = Math.cos(Math.PI / 6);
function project(x: number, y: number, z: number) {
  return [470 + (x-z)*cosine*58, 380 + ((x+z)*.5-y)*58] as const;
}
function stroke(points: Vector[]) {
  return points.map((point, i) => {
    const [x,y] = project(...point);
    return (i ? 'L' : 'M') + x.toFixed(2) + ',' + y.toFixed(2);
  }).join(' ');
}
function ring(x: number, y: number, z: number, radius: number, steps = 48) {
  return stroke(Array.from({length: steps+1}, (_,i) => {
    const angle = 2*Math.PI*i/steps;
    return [x, y+radius*Math.cos(angle), z+radius*Math.sin(angle)];
  }));
}
function box(x0: number,y0: number,z0: number,x1: number,y1: number,z1: number) {
  const corners: Vector[] = [[x0,y0,z0],[x1,y0,z0],[x1,y1,z0],[x0,y1,z0],[x0,y0,z1],[x1,y0,z1],[x1,y1,z1],[x0,y1,z1]];
  return [[0,1],[1,2],[2,3],[3,0],[4,5],[5,6],[6,7],[7,4],[0,4],[1,5],[2,6],[3,7]]
    .map(([a,b]) => stroke([corners[a],corners[b]])).join(' ');
}
function wheel(x: number) {
  const ribs = Array.from({length:10}, (_,i) => {
    const angle = i*Math.PI/5;
    return stroke([[x-.3,Math.cos(angle),Math.sin(angle)],[x+.3,Math.cos(angle+.45),Math.sin(angle+.45)]]);
  });
  return [ring(x-.3,0,0,1),ring(x+.3,0,0,1),ring(x-.3,0,0,.32),...ribs].join(' ');
}
function gear(x: number, radius: number) {
  const teeth = stroke(Array.from({length:57}, (_,i) => {
    const angle = i*Math.PI/28;
    const r = i%4<2 ? radius : radius*.84;
    return [x,r*Math.cos(angle),r*Math.sin(angle)];
  }));
  return teeth + ring(x,0,0,radius*.25);
}
function nut(x: number,y: number,z: number,r: number) {
  return ring(x,y,z,r,6) + ring(x,y,z,r*.45,20);
}

// In an isometric projection a 3D translation is also a 2D translation.
// Keep the outlines fixed and move only their groups and leader endpoints.
const outlines = [
  {part:0, path:box(-3,-1.1,-.9,3,-.75,.9)+box(-3,-.75,-.9,3,-.15,-.75)+box(-3,-.75,.75,3,-.15,.9)},
  {part:1, path:nut(3.9,0,0,.12)},
  {part:2, path:wheel(-3.4)},
  {part:2, path:wheel(3.4), mirrored:true},
  {part:3, path:gear(1.6,.5)},
  {part:4, path:box(-1.2,-.75,-.35,-.6,.35,.35)+box(.8,-.75,-.35,1.4,.35,.35)},
  {part:5, path:Array.from({length:4},(_,i)=>nut(-2.2+i*1.4,-.95,1.1,.16)).join(' ')},
];
function translation(part: Part, amount: number, mirrored = false) {
  const [x,y,z] = part.offset;
  const [px,py] = project((mirrored ? -x : x)*amount,y*amount,z*amount);
  return `translate(${(px-470).toFixed(3)} ${(py-380).toFixed(3)})`;
}
function endpoint(part: Part, amount: number) {
  const [x,y,z] = part.anchor;
  const [dx,dy,dz] = part.offset;
  return project(x+dx*amount,y+dy*amount,z+dz*amount);
}
function explodeAmount(elapsed: number) {
  const t = (elapsed % 9000)/1000;
  let k = 0;
  if (t >= 1.2 && t < 2.8) k = (t-1.2)/1.6;
  else if (t >= 2.8 && t < 6.2) k = 1;
  else if (t >= 6.2 && t < 7.8) k = 1-(t-6.2)/1.6;
  return .25 + .6*(k < .5 ? 4*k*k*k : 1-Math.pow(-2*k+2,3)/2);
}
const initialAmount = .25;

export function CadIntelligenceSection() {
  const section = useRef<HTMLElement>(null);
  useEffect(() => {
    const root = section.current;
    if (!root) return;
    const groups = root.querySelectorAll<SVGGElement>('[data-shape]');
    const leaders = root.querySelectorAll<SVGLineElement>('[data-leader]');
    const dots = root.querySelectorAll<SVGCircleElement>('[data-dot]');
    const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
    let visible = false, frame = 0, elapsed = 0, previousTime: number | null = null;
    let previousAmount = initialAmount;
    function draw(amount: number) {
      if (amount === previousAmount) return;
      previousAmount = amount;
      outlines.forEach(({part,mirrored},i) => groups[i].setAttribute('transform',translation(parts[part],amount,mirrored)));
      parts.forEach((part,i) => {
        const [x,y] = endpoint(part,amount).map(value=>value.toFixed(2));
        leaders[i].setAttribute('x1',x);
        leaders[i].setAttribute('y1',y);
        dots[i].setAttribute('cx',x);
        dots[i].setAttribute('cy',y);
      });
    }
    function tick(now: number) {
      if (previousTime !== null) elapsed += now-previousTime;
      previousTime = now;
      draw(explodeAmount(elapsed));
      frame = requestAnimationFrame(tick);
    }
    function sync() {
      cancelAnimationFrame(frame);
      previousTime = null;
      if (reduced.matches) draw(1);
      else if (visible && !document.hidden) frame = requestAnimationFrame(tick);
    }
    const observer = new IntersectionObserver(([entry]) => { visible = entry.isIntersecting; sync(); });
    observer.observe(root);
    reduced.addEventListener('change',sync);
    document.addEventListener('visibilitychange',sync);
    sync();
    return () => {
      observer.disconnect();
      cancelAnimationFrame(frame);
      reduced.removeEventListener('change',sync);
      document.removeEventListener('visibilitychange',sync);
    };
  }, []);

  return <section id="cad" ref={section} className={styles.band} aria-labelledby="cad-h">
    <div className={styles.wrap}>
      <div>
        <h2 id="cad-h">Design it.<br/>Find it.<br/><span>Build it.</span></h2>
        <p className={styles.question}>Can you build it with what you already own?</p>
        <p className={styles.copy}>Bring your Autodesk Fusion assembly into FindEZ. Compare its parts with your inventory, see what&apos;s available, and find what&apos;s missing.</p>
        <a className={styles.cta} href="/cad-intelligence">Explore CAD Intelligence →</a>
        <p className={styles.availability}>Available for <b>Autodesk Fusion</b> · Preview</p>
      </div>
      <div>
        <div className={styles.sheet}>
          <span className={styles.caption}><b>drivetrain_v4</b><span> · exported from Fusion</span></span>
          <div className={styles.summary}><span className={styles.ready}>6 ready</span><span className={styles.short}>2 short</span></div>
          <svg className={styles.drawing} viewBox="0 0 1000 840" preserveAspectRatio="xMidYMid meet" role="img" aria-label="Exploded drivetrain assembly. Missing 2 wheels and 24 nuts.">
            <path className={styles.axis} d={stroke([[-4.2,0,0],[4.6,0,0]])}/>
            {outlines.map(({part,path,mirrored},i) => <g key={i} data-shape="" transform={translation(parts[part],initialAmount,mirrored)}
              className={parts[part].status === 'Ready' ? styles.line : styles.shortLine}>
              {part === 1 && <path d={stroke([[-3.6,0,0],[3.9,0,0]])} strokeWidth="3"/>}
              <path d={path}/>
            </g>)}
            {parts.map(part => {
              const [x,y] = endpoint(part,initialAmount);
              const [lx,ly] = part.label;
              const right = lx > 500;
              return <g key={part.name} className={part.status === 'Ready' ? styles.callout : styles.shortCallout}>
                <line data-leader="" x1={x} y1={y} x2={right ? lx-10 : lx+310} y2={ly+16}/>
                <circle data-dot="" cx={x} cy={y} r="4"/>
                <foreignObject x={lx} y={ly-4} width="300" height="44">
                  <div className={styles.label} style={{justifyContent:right ? 'flex-start' : 'flex-end'}}>
                    {part.name}<span className={part.status === 'Ready' ? styles.ready : styles.short}>{part.status}</span>
                  </div>
                </foreignObject>
              </g>;
            })}
          </svg>
          <div className={styles.titleBlock}>
            <div className={styles.assembly}><span><small>Assembly</small><b>drivetrain_v4</b></span><span className={styles.short}>Can&apos;t build yet</span></div>
            <div><small>Source</small><b>Autodesk Fusion</b></div><div><small>Components</small><b>8</b></div>
            <div><small>Matched to</small><b>Team inventory</b></div><div><small>Missing</small><b className={styles.missing}>2 wheels, 24 nuts</b></div>
          </div>
        </div>
        <ul className={styles.list}>{parts.map(part=><li key={part.name}><span>{part.name}</span><span className={part.status === 'Ready' ? styles.ready : styles.short}>{part.status}</span></li>)}</ul>
      </div>
    </div>
  </section>;
}
