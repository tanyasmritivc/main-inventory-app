'use client';

import Image from 'next/image';
import {useEffect, useLayoutEffect, useRef} from 'react';
import styles from './ProofStrip.module.css';

const cadRows = [
  ['5mm hex shaft', '4', '6', 'Ready'],
  ['96mm mecanum wheel', '4', '2', 'Short 2'],
  ['Pillow block bearing', '8', '12', 'Ready'],
  ['M4 nylock nut', '64', '40', 'Short 24'],
  ['U-channel, 288mm', '2', '3', 'Ready'],
];

const imports = [['Pipette tips', '960'], ['Beakers, 250 mL', '14'], ['Multimeters', '3']];
const stock = [120, 118, 112, 110, 96, 94, 88, 70, 66, 60, 52, 40];
const chartY = (quantity: number) => 136 - quantity / 130 * 122;
const stockPoints = stock.map((value, index) => [8 + index * 284 / (stock.length - 1), chartY(value)].join(',')).join(' ');

// The sample usage grid and QR share the reference design's seeded sequence.
function samplePatterns() {
  let seed = 7;
  function next() {
    seed = seed * 16807 % 2147483647;
    return seed / 2147483647;
  }
  const cells = Array.from({length: 84}, () => {
    const value = next();
    if (value > 0.82) return styles.blue;
    if (value > 0.74) return styles.gray;
    return undefined;
  });
  const squares = [];
  for (let y = 0; y < 9; y++) {
    for (let x = 0; x < 9; x++) {
      const finder = (x < 3 && (y < 3 || y >= 6)) || (x >= 6 && y < 3);
      if (finder || next() > 0.55) squares.push({x, y});
    }
  }
  return {cells, squares};
}
const {cells, squares} = samplePatterns();

export function ProofStrip() {
  const section = useRef<HTMLElement>(null);
  const rail = useRef<HTMLDivElement>(null);
  useLayoutEffect(() => {
    const element = rail.current;
    if (element && window.innerWidth > 700) {
      element.scrollLeft = (element.scrollWidth - element.clientWidth) / 2;
    }
  }, []);

  useEffect(() => {
    const paper = section.current;
    if (!paper) return;
    const motion = window.matchMedia('(prefers-reduced-motion: no-preference)');
    let frame = 0;
    let previousEntry = '';
    let previousExit = '';

    function smoothstep(fraction: number) {
      const t = Math.max(0, Math.min(1, fraction));
      return (t * t * (3 - 2 * t)).toFixed(4);
    }

    function update() {
      frame = 0;
      if (!paper || !motion.matches) return;
      const height = Math.max(1, window.innerHeight);
      const bounds = paper.getBoundingClientRect();
      const remaining = smoothstep((bounds.top / height - 0.5) * 2);
      if (remaining !== previousEntry) {
        paper.style.setProperty('--entry-remaining', remaining);
        previousEntry = remaining;
      }
      const reveal = smoothstep((1 - bounds.bottom / height) / 0.75);
      if (reveal !== previousExit) {
        paper.style.setProperty('--cad-reveal', reveal);
        previousExit = reveal;
      }
    }

    function schedule() {
      if (motion.matches && !frame) frame = window.requestAnimationFrame(update);
    }

    update();
    window.addEventListener('scroll', schedule, {passive: true});
    window.addEventListener('resize', schedule);
    motion.addEventListener('change', schedule);
    return () => {
      window.cancelAnimationFrame(frame);
      window.removeEventListener('scroll', schedule);
      window.removeEventListener('resize', schedule);
      motion.removeEventListener('change', schedule);
    };
  }, []);

  return (
    <section ref={section} className={`${styles.paper} ${styles.proof}`} aria-label="What FindEZ makes">
      <div className={`${styles.heading} ${styles.padded}`}>
        <h2>One shelf in. <span>Everything out.</span></h2>
        <p>Labels, counts, CAD checks and answers. These are real things FindEZ makes from a single photo of a shelf.</p>
      </div>
      <div className={styles.strip}>
        {Array.from({length: 4}, (_, i) => <i key={i} className={styles.handle} aria-hidden="true" />)}
        <div className={styles.rail} ref={rail} tabIndex={0} role="region" aria-label="Inventory examples">
          <div className={`${styles.card} ${styles.tray}`}>
            <Image src="/images/landing/shelf-tray.jpg" alt="A parts tray with detection boxes" fill sizes="300px" />
            <div className={styles.box} style={{left:'28.5%', top:'23%', width:'16.5%', height:'17%'}}><span>Traction wheel 1</span></div>
            <div className={styles.box} style={{left:'12%', top:'43%', width:'46%', height:'32%'}}><span>Extension springs 24</span></div>
            <div className={styles.box} style={{left:'70%', top:'54%', width:'14%', height:'16%'}}><span>30T gear 1</span></div>
          </div>
          <div className={`${styles.card} ${styles.labelCard}`}>
            <div className={styles.label}>
              <div className={styles.labelTop}>
                <div><small>Parts wall</small><br/><b>M3 × 10</b><p>Socket head screw</p></div>
                <svg className={styles.qr} viewBox="0 0 9 9" shapeRendering="crispEdges" aria-hidden="true">
                  {squares.map(({x,y}) => <rect key={y * 9 + x} x={x} y={y} width="1" height="1"/>)}
                </svg>
              </div>
              <div className={styles.labelFooter}><span>PN-F83</span><span>56 in bin</span></div>
            </div>
          </div>
          <div className={`${styles.card} ${styles.usage}`}>
            <div className={styles.usageHeading}><b>Parts used</b><em>40</em></div>
            <small>Pit cart, last 10 weeks</small>
            <div className={styles.grid} aria-hidden="true">{cells.map((color, i) => <i key={i} className={color}/>)}</div>
          </div>
          <div className={`${styles.card} ${styles.ask}`}>
            <q>“Do we have enough servo hubs for the new arm?”</q>
            <p>Not yet. <b>2 in Workbench</b>, the arm needs 4.</p>
          </div>
          <div className={`${styles.card} ${styles.cad}`}>
            <div className={styles.cadHeading}><span>drivetrain_v4 · CAD check</span><span>8 parts</span></div>
            {cadRows.map(([part, needed, available, status]) => (
              <div className={styles.cadRow} key={part}>
                <span>{part}</span><span>{needed}</span><span>{available}</span>
                <span className={status === 'Ready' ? styles.status : `${styles.status} ${styles.short}`}>{status}</span>
              </div>
            ))}
          </div>
          <div className={`${styles.card} ${styles.sheet}`}>
            <b>parts_list.csv</b>
            <div className={styles.sheetSubtitle}>Importing to Lab shelf</div>
            {imports.map(([item, count]) => <div className={styles.sheetRow} key={item}><span>{item}</span><span>{count}</span></div>)}
            <div className={styles.progress}><i/></div>
            <div className={styles.importCount}>214 items added</div>
          </div>
          <div className={`${styles.card} ${styles.stock}`}>
            <div className={styles.stockHeading}><b>M4 nylock nuts</b><span>Running low</span></div>
            <svg viewBox="0 0 300 150" preserveAspectRatio="none" role="img" aria-label="M4 nylock nuts fell from 120 to 40. Needed for build: 64.">
              <line x1="0" x2="300" y1={chartY(64)} y2={chartY(64)} stroke="#E0942E" strokeDasharray="4 4" strokeWidth="1.5"/>
              <text x="296" y={chartY(64)-6} textAnchor="end" fontSize="11" fill="#9A5B10">Needed for build: 64</text>
              <polyline fill="none" stroke="#0B0B0C" strokeWidth="2.2" strokeLinejoin="round" points={stockPoints}/>
              <circle cx="292" cy={chartY(40)} r="5" fill="#E0942E"/>
              <text x="284" y={chartY(40)+20} textAnchor="end" fontSize="12" fontWeight="600" fill="#0B0B0C">40 left</text>
            </svg>
          </div>
          <div className={`${styles.card} ${styles.pulleys}`}>
            <Image src="/images/landing/pulley-bin.jpg" alt="A bin of GT2 pulleys" fill sizes="240px" />
            <div className={styles.box} style={{left:'6%', top:'8%', width:'82%', height:'62%'}}><span>GT2 timing pulleys 38</span></div>
          </div>
        </div>
      </div>
    </section>
  );
}
