/* Live 3D objects. One shared WebGL renderer paints every visible .o3 element.
   The bin fills with things that match the business (or the space), and every
   accent follows the chosen colour scheme. Falls back to the prerendered loops. */
import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';

const RM = matchMedia('(prefers-reduced-motion: reduce)').matches;
const N = 512, TAU = Math.PI * 2, W = TAU / 6;
let R;
try { R = new THREE.WebGLRenderer({ antialias: true, alpha: true }); } catch (e) { R = null; }
if (R) {
R.setPixelRatio(1); R.setSize(N, N, false); R.toneMapping = THREE.ACESFilmicToneMapping; R.toneMappingExposure = 1; R.outputColorSpace = THREE.SRGBColorSpace; R.setScissorTest(true); R.setClearColor(0x000000, 0);
const env = new THREE.PMREMGenerator(R).fromScene(new RoomEnvironment(), .04).texture;

/* materials: the ones marked by scheme get recoloured live */
const M = {
  ink: new THREE.MeshPhysicalMaterial({ color: 0x17171b, metalness: .15, roughness: .28, clearcoat: 1, clearcoatRoughness: .07 }),
  chrome: new THREE.MeshPhysicalMaterial({ color: 0xc4c7ce, metalness: 1, roughness: .22 }),
  porc: new THREE.MeshPhysicalMaterial({ color: 0xf3f3f1, roughness: .32, clearcoat: .8, clearcoatRoughness: .12 }),
  warm: new THREE.MeshPhysicalMaterial({ color: 0xd29a4a, metalness: 1, roughness: .26 }),
  acc: new THREE.MeshPhysicalMaterial({ color: 0x4257C9, metalness: .05, roughness: .25, clearcoat: 1, clearcoatRoughness: .07 }),
  glass: new THREE.MeshPhysicalMaterial({ color: 0xeef3f6, roughness: .04, metalness: 0, clearcoat: 1, transparent: true, opacity: .55, depthWrite: false }),
  liquid: new THREE.MeshPhysicalMaterial({ color: 0xd29a4a, roughness: .15, clearcoat: 1, transparent: true, opacity: .85 }),
  card: new THREE.MeshStandardMaterial({ color: 0xc9a47a, roughness: .85 }),
  tape: new THREE.MeshStandardMaterial({ color: 0xb08a5e, roughness: .6 }),
  dark: new THREE.MeshPhysicalMaterial({ color: 0x0a0a0c, roughness: .05, clearcoat: 1 }),
};
const SCHEMES = {
  indigo: { acc: 0x4257C9, warm: 0xd29a4a },
  cobalt: { acc: 0x1f56e6, warm: 0xd29a4a },
  orange: { acc: 0xf0561d, warm: 0xd8b25c },
  forest: { acc: 0x1f6b50, warm: 0xc89a4a },
  mono: { acc: 0xf3f3f1, warm: 0xd29a4a },
};
function setScheme(k) { const s = SCHEMES[k] || SCHEMES.indigo; M.acc.color.setHex(s.acc); M.warm.color.setHex(s.warm); M.liquid.color.setHex(s.warm); }

/* geometry helpers */
const ext = (sh, d, b = .04) => { const g = new THREE.ExtrudeGeometry(sh, { depth: d, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelSegments: 3, curveSegments: 28 }); g.center(); return g; };
const ring = (ro, ri) => { const s = new THREE.Shape(); s.absarc(0, 0, ro, 0, TAU, false); const p = new THREE.Path(); p.absarc(0, 0, ri, 0, TAU, true); s.holes.push(p); return s; };
const mesh = (g, m, x = 0, y = 0, z = 0) => { const o = new THREE.Mesh(g, m); o.position.set(x, y, z); return o; };
const grp = (...c) => { const g = new THREE.Group(); c.forEach(o => g.add(o)); return g; };
function hexShape(r, hole) { const s = new THREE.Shape(); for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + Math.PI / 6; i ? s.lineTo(r * Math.cos(a), r * Math.sin(a)) : s.moveTo(r * Math.cos(a), r * Math.sin(a)); } if (hole) { const p = new THREE.Path(); p.absarc(0, 0, hole, 0, TAU, true); s.holes.push(p); } return s; }
function gearShape(n, ro, ri, hole) { const s = new THREE.Shape(), w = TAU / n; for (let i = 0; i < n; i++) { const a = i * w; [[-.27, ri], [-.13, ro], [.13, ro], [.27, ri]].forEach(([t, rr], j) => { const x = rr * Math.cos(a + t * w), y = rr * Math.sin(a + t * w); (i || j) ? s.lineTo(x, y) : s.moveTo(x, y); }); s.absarc(0, 0, ri, a + .27 * w, a + .73 * w, false); } const h = new THREE.Path(); h.absarc(0, 0, hole, 0, TAU, true); s.holes.push(h); return s; }
const cyl = (r, h, m, seg = 32) => new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, seg), m);
const rbox = (w, h, d, r, m) => new THREE.Mesh(new RoundedBoxGeometry(w, h, d, 4, r), m);

/* the things that can live in a bin. Each faces +y up when lying in the bin */
const MK = {
  nut: () => { const o = new THREE.Mesh(ext(hexShape(.5, .24), .32, .05), M.chrome); o.rotation.x = -Math.PI / 2; return grp(o); },
  washer: () => { const o = new THREE.Mesh(ext(ring(.5, .22), .07, .025), M.chrome); o.rotation.x = -Math.PI / 2; return grp(o); },
  screw: () => { const g = grp(cyl(.1, 1.1, M.chrome), mesh(new THREE.CylinderGeometry(.2, .2, .18, 32), M.ink, 0, .62, 0)); for (let i = 0; i < 9; i++) { const t = mesh(new THREE.TorusGeometry(.1, .018, 6, 24), M.chrome, 0, -.45 + i * .1, 0); t.rotation.x = Math.PI / 2; g.add(t); } g.rotation.z = Math.PI / 2; return grp(g); },
  gear: () => { const o = new THREE.Mesh(ext(gearShape(16, .55, .46, .14), .18), M.warm); o.rotation.x = -Math.PI / 2; return grp(o); },
  bearing: () => { const a = new THREE.Mesh(ext(ring(.55, .43), .22, .02), M.chrome), b = new THREE.Mesh(ext(ring(.27, .16), .22, .02), M.chrome), s = new THREE.Mesh(ext(ring(.43, .27), .16, .01), M.ink); const g = grp(a, b, s); g.rotation.x = -Math.PI / 2; return grp(g); },
  wheel: () => { const t = new THREE.Mesh(new THREE.TorusGeometry(.42, .2, 24, 48), M.ink); const h = cyl(.3, .3, M.acc); h.rotation.x = Math.PI / 2; const c = cyl(.08, .34, M.chrome); c.rotation.x = Math.PI / 2; const g = grp(t, h, c); for (let i = 0; i < 6; i++) { const sp = mesh(new THREE.BoxGeometry(.06, .3, .1), M.acc); sp.rotation.z = i * Math.PI / 3; g.add(sp); } g.rotation.x = -Math.PI / 2 + .2; return grp(g); },
  servo: () => { const g = grp(rbox(1, .55, .5, .06, M.ink)); const tab = rbox(1.36, .06, .5, .02, M.ink); tab.position.y = .08; g.add(tab); const horn = cyl(.13, .08, M.acc); horn.position.set(.27, .32, 0); g.add(horn); const arm = rbox(.62, .05, .12, .03, M.acc); arm.position.set(.27, .36, 0); arm.rotation.y = .5; g.add(arm); [-.6, .6].forEach(x => { const s = cyl(.04, .08, M.chrome, 12); s.position.set(x, .13, 0); g.add(s); }); return g; },
  zipties: () => { const g = grp(); for (let i = 0; i < 4; i++) { const t = new THREE.Mesh(new THREE.TorusGeometry(.5, .025, 6, 48, 4.6), M.ink); t.rotation.set(Math.PI / 2, 0, i * .35); t.position.y = i * .05; g.add(t); } return g; },
  battery: () => { const g = grp(cyl(.22, 1, M.ink), cyl(.225, .4, M.acc), mesh(new THREE.CylinderGeometry(.08, .08, .08, 20), M.chrome, 0, .54, 0), mesh(new THREE.CylinderGeometry(.21, .21, .03, 32), M.chrome, 0, -.51, 0)); g.rotation.z = Math.PI / 2; return grp(g); },
  pcb: () => { const g = grp(rbox(1.2, .06, .85, .02, M.acc)); const c = rbox(.36, .1, .36, .02, M.ink); c.position.set(-.2, .08, -.05); g.add(c); [[.3, -.2], [.32, .18], [-.38, .26]].forEach(([x, z]) => { const s = rbox(.22, .08, .14, .015, M.ink); s.position.set(x, .07, z); g.add(s); }); for (let i = 0; i < 5; i++) { const p = mesh(new THREE.BoxGeometry(.05, .04, .05), M.warm, -.5 + i * .08, .05, .35); g.add(p); } const k = cyl(.06, .14, M.chrome, 16); k.position.set(.45, .1, -.3); g.add(k); return g; },
  chip: () => { const g = grp(rbox(.7, .16, .32, .03, M.ink)); for (let i = 0; i < 7; i++) [-.2, .2].forEach(z => { const p = mesh(new THREE.BoxGeometry(.04, .03, .12), M.chrome, -.27 + i * .09, -.04, z * 1.05); g.add(p); }); const dot = cyl(.03, .02, M.porc, 12); dot.position.set(-.26, .09, -.08); g.add(dot); return g; },
  bottle: () => { const g = grp(rbox(.62, .78, .36, .08, M.glass), rbox(.5, .52, .26, .06, M.liquid)); g.children[1].position.y = -.08; const neck = cyl(.07, .14, M.chrome); neck.position.y = .46; g.add(neck); const cap = rbox(.3, .3, .3, .06, M.ink); cap.position.y = .66; g.add(cap); const lab = rbox(.34, .2, .02, .01, M.porc); lab.position.set(0, -.02, .185); g.add(lab); return g; },
  box: () => { const g = grp(rbox(.8, .5, .62, .03, M.porc)); const t = rbox(.82, .02, .14, .01, M.acc); t.position.y = .26; g.add(t); const t2 = rbox(.14, .52, .64, .01, M.acc); g.add(t2); return g; },
  carton: () => { const g = grp(rbox(1, .72, .8, .03, M.card)); const t = rbox(.18, .02, .82, .01, M.tape); t.position.y = .365; g.add(t); const l = rbox(.36, .24, .02, .01, M.porc); l.position.set(.2, .05, .405); g.add(l); const b = rbox(.24, .03, .02, .005, M.ink); b.position.set(.2, .02, .418); g.add(b); return g; },
  taperoll: () => { const o = new THREE.Mesh(ext(ring(.45, .27), .3, .03), M.acc), c = new THREE.Mesh(ext(ring(.28, .22), .32, .01), M.card); const g = grp(o, c); g.rotation.x = -Math.PI / 2; return grp(g); },
  tag: () => { const s = new THREE.Shape(); s.moveTo(-.45, -.25); s.lineTo(.3, -.25); s.lineTo(.48, 0); s.lineTo(.3, .25); s.lineTo(-.45, .25); s.lineTo(-.45, -.25); const h = new THREE.Path(); h.absarc(.28, 0, .06, 0, TAU, true); s.holes.push(h); const o = new THREE.Mesh(ext(s, .03, .01), M.porc); o.rotation.x = -Math.PI / 2; const st = new THREE.Mesh(new THREE.TorusGeometry(.2, .012, 6, 32, 4), M.ink); st.rotation.x = -Math.PI / 2; st.position.set(.45, .02, 0); const ln = rbox(.4, .01, .05, .005, M.ink); ln.position.set(-.1, .03, .08); const ln2 = rbox(.26, .01, .05, .005, M.ink); ln2.position.set(-.17, .03, -.06); return grp(o, st, ln, ln2); },
  hexkey: () => { const a = new THREE.Mesh(new THREE.CylinderGeometry(.09, .09, 1.1, 6), M.ink), b = new THREE.Mesh(new THREE.CylinderGeometry(.09, .09, .4, 6), M.ink); a.rotation.z = Math.PI / 2; b.position.set(.55, .17, 0); const j = new THREE.Mesh(new THREE.TorusGeometry(.06, .09, 8, 12, Math.PI / 2), M.ink); j.position.set(.49, -.0, 0); return grp(a, b, j); },
  screwdriver: () => { const h = cyl(.16, .55, M.acc), cap = mesh(new THREE.SphereGeometry(.16, 24, 12, 0, TAU, 0, Math.PI / 2), M.acc, 0, .275, 0), sh = mesh(new THREE.CylinderGeometry(.045, .045, .7, 16), M.chrome, 0, -.62, 0), tip = mesh(new THREE.BoxGeometry(.11, .1, .03), M.chrome, 0, -1, 0); const fer = cyl(.12, .1, M.ink); fer.position.y = -.31; const g = grp(h, cap, sh, tip, fer); g.rotation.z = Math.PI / 2; return grp(g); },
  tapemeasure: () => { const g = grp(rbox(.78, .74, .36, .16, M.acc)); const c = cyl(.22, .04, M.ink); c.rotation.x = Math.PI / 2; c.position.z = .19; g.add(c); const bl = rbox(.5, .03, .16, .01, M.warm); bl.position.set(.6, -.3, 0); g.add(bl); const hk = rbox(.04, .1, .18, .01, M.chrome); hk.position.set(.86, -.27, 0); g.add(hk); const bt = rbox(.2, .1, .14, .03, M.ink); bt.position.set(-.08, .38, 0); g.add(bt); const o = grp(g); o.rotation.x = -.15; return o; },
  wrench: () => { const g = grp(rbox(1.1, .08, .24, .04, M.chrome)); const r = new THREE.Mesh(ext(ring(.17, .09), .06, .01), M.chrome); r.rotation.x = -Math.PI / 2; r.position.x = -.62; g.add(r); const j = new THREE.Mesh(new THREE.TorusGeometry(.14, .055, 10, 24, 4.2), M.chrome); j.rotation.set(-Math.PI / 2, 0, -2.1); j.scale.y = 1; j.position.x = .64; g.add(j); return g; },
  testtube: () => { const g = grp(mesh(new THREE.CylinderGeometry(.14, .14, .9, 32, 1, true), M.glass), mesh(new THREE.SphereGeometry(.14, 32, 16, 0, TAU, Math.PI / 2, Math.PI / 2), M.glass, 0, -.45, 0)); const l = cyl(.12, .4, M.acc); l.position.y = -.25; g.add(l); g.add(mesh(new THREE.SphereGeometry(.12, 24, 12, 0, TAU, Math.PI / 2, Math.PI / 2), M.acc, 0, -.45, 0)); const rim = mesh(new THREE.TorusGeometry(.15, .025, 8, 32), M.porc, 0, .45, 0); rim.rotation.x = Math.PI / 2; g.add(rim); g.rotation.z = Math.PI / 2 - .25; return grp(g); },
  bulb: () => { const g = grp(mesh(new THREE.SphereGeometry(.42, 40, 30), M.glass, 0, .3, 0), cyl(.2, .34, M.chrome), mesh(new THREE.ConeGeometry(.1, .14, 20), M.ink, 0, -.24, 0)); g.children[2].rotation.x = Math.PI; for (let i = 0; i < 3; i++) { const t = mesh(new THREE.TorusGeometry(.2, .025, 8, 32), M.chrome, 0, -.1 + i * .1, 0); t.rotation.x = Math.PI / 2; g.add(t); } const f = mesh(new THREE.TorusGeometry(.12, .015, 8, 24, Math.PI), M.warm, 0, .3, 0); g.add(f); g.rotation.z = 1.1; return grp(g); },
  key: () => { const r = new THREE.Mesh(ext(ring(.28, .13), .05, .015), M.warm); r.rotation.x = -Math.PI / 2; r.position.x = -.45; const s = rbox(.7, .05, .12, .01, M.warm); s.position.x = .15; const g = grp(r, s); [[.3, .1], [.42, .14], [.52, .08]].forEach(([x, d]) => { const t = rbox(.06, .05, d, .005, M.warm); t.position.set(x, 0, .06 + d / 2); g.add(t); }); return g; },
};

/* what fills the bin, per kind of business or per space */
const KITS = {
  mixed: { fill: ['bottle', 'nut', 'hexkey', 'battery', 'box', 'screw', 'taperoll'], fly: ['bottle', 'battery', 'hexkey'] },
  robotics: { fill: ['wheel', 'servo', 'nut', 'screw', 'bearing', 'zipties', 'nut'], fly: ['servo', 'wheel', 'bearing'] },
  products: { fill: ['bottle', 'box', 'bottle', 'tag', 'box', 'taperoll', 'bottle'], fly: ['bottle', 'box', 'tag'] },
  warehouse: { fill: ['carton', 'carton', 'taperoll', 'carton', 'tag'], fly: ['carton', 'taperoll', 'tag'] },
  tools: { fill: ['tapemeasure', 'screwdriver', 'wrench', 'hexkey', 'nut', 'hexkey'], fly: ['tapemeasure', 'screwdriver', 'wrench'] },
  engineering: { fill: ['pcb', 'chip', 'bearing', 'screw', 'battery', 'washer', 'chip'], fly: ['pcb', 'bearing', 'chip'] },
  lab: { fill: ['testtube', 'testtube', 'battery', 'chip', 'box', 'testtube'], fly: ['testtube', 'pcb', 'battery'] },
  home: { fill: ['battery', 'bulb', 'key', 'taperoll', 'battery', 'box'], fly: ['bulb', 'key', 'battery'] },
  fasteners: { fill: ['nut', 'screw', 'washer', 'nut', 'screw', 'washer', 'nut', 'screw'], fly: ['screw', 'nut', 'washer'] },
  motion: { fill: ['wheel', 'gear', 'bearing', 'gear', 'bearing', 'zipties'], fly: ['wheel', 'gear', 'bearing'] },
  electronics: { fill: ['pcb', 'servo', 'battery', 'chip', 'zipties', 'battery'], fly: ['servo', 'battery', 'pcb'] },
};
const BIG = { wheel: .95, servo: 1, carton: .9, pcb: 1, tapemeasure: .82, bottle: .8, bulb: .78, box: .78, taperoll: .74, wrench: 1.05, screwdriver: 1.05, testtube: .95, battery: .85, hexkey: .9, screw: .82, nut: .6, washer: .6, gear: .8, bearing: .72, chip: .72, zipties: .8, tag: .8, key: .85 };

function fit(o, size) { const w = grp(o); const b = new THREE.Box3().setFromObject(w), s = b.getSize(new THREE.Vector3()), c = b.getCenter(new THREE.Vector3()); o.position.sub(c); w.scale.setScalar(size / Math.max(s.x, s.y, s.z)); return w; }
function glowTex() { const c = document.createElement('canvas'); c.width = c.height = 256; const g = c.getContext('2d'), gr = g.createRadialGradient(128, 128, 0, 128, 128, 128); gr.addColorStop(0, 'rgba(255,214,176,.9)'); gr.addColorStop(.4, 'rgba(255,196,150,.28)'); gr.addColorStop(1, 'rgba(255,196,150,0)'); g.fillStyle = gr; g.fillRect(0, 0, 256, 256); return new THREE.CanvasTexture(c); }
const GT = glowTex();
function scene(obj, anim, { y = -1.25, cz = 8.2, tilt = 0 } = {}) {
  const s = new THREE.Scene(); s.environment = env; s.environmentIntensity = .55;
  const key = new THREE.DirectionalLight(0xfff0e4, 1.8); key.position.set(-3, 5, 5); s.add(key);
  const rim = new THREE.DirectionalLight(0xcfdcff, 1.3); rim.position.set(4, 1, -4); s.add(rim);
  const gm = new THREE.MeshBasicMaterial({ map: GT, transparent: true, depthWrite: false }); const gl = new THREE.Mesh(new THREE.PlaneGeometry(3.6, 1.4), gm); gl.position.set(0, y, -.6); s.add(gl);
  const b = new THREE.Box3().setFromObject(obj), sz = b.getSize(new THREE.Vector3()), c = b.getCenter(new THREE.Vector3()); obj.position.sub(c);
  const w = new THREE.Group(); w.add(obj); w.scale.setScalar(2.55 / Math.max(sz.x, sz.y, sz.z)); w.rotation.x = tilt; s.add(w);
  const cam = new THREE.PerspectiveCamera(28, 1, .1, 100); cam.position.set(0, .25, cz); cam.lookAt(0, -.05, 0);
  return { s, cam, w, anim, gm };
}

/* a bin for one kit: contents settle in, three hero things take turns floating above */
const SLOTS = [[-.86, .42], [.02, .46], [.86, .4], [-.84, -.42], [.04, -.4], [.86, -.44], [-.4, .02], [.45, 0]];
function makeBin(kitName) {
  const kit = KITS[kitName] || KITS.mixed, G = new THREE.Group(), Wd = 3, Dp = 2.2, H = .95, t = .11;
  const o = new THREE.Shape(); o.moveTo(-Wd / 2, -Dp / 2); o.lineTo(Wd / 2, -Dp / 2); o.lineTo(Wd / 2, Dp / 2); o.lineTo(-Wd / 2, Dp / 2);
  const p = new THREE.Path(); p.moveTo(-Wd / 2 + t, -Dp / 2 + t); p.lineTo(-Wd / 2 + t, Dp / 2 - t); p.lineTo(Wd / 2 - t, Dp / 2 - t); p.lineTo(Wd / 2 - t, -Dp / 2 + t); o.holes.push(p);
  const wall = new THREE.Mesh(new THREE.ExtrudeGeometry(o, { depth: H, bevelEnabled: true, bevelThickness: .03, bevelSize: .03, bevelSegments: 3 }), M.ink); wall.rotation.x = -Math.PI / 2; G.add(wall);
  G.add(new THREE.Mesh(new RoundedBoxGeometry(Wd, .12, Dp, 3, .05), M.ink));
  const items = []; let sd = kitName.length * 7919 + 13; const rnd = (a, b) => { sd = sd * 16807 % 2147483647; return a + (sd / 2147483647) * (b - a); };
  kit.fill.slice(0, SLOTS.length).forEach((k, i) => {
    const inner = MK[k](); inner.rotation.y = rnd(-.9, .9); const w = fit(inner, (BIG[k] || .7) * (i >= 6 ? .8 : 1));
    const b = new THREE.Box3().setFromObject(w); const [x, z] = SLOTS[i];
    w.position.set(x + rnd(-.08, .08), .07 - b.min.y + (i >= 4 ? .02 : 0), z + rnd(-.06, .06)); G.add(w); items.push(w);
  });
  items.forEach((it, i) => it.userData = { y: it.position.y, p: i * .7 });
  const fl = kit.fly.map(k => { const w = fit(MK[k](), 1.2); w.position.set(0, 1.4, .1); w.visible = false; G.add(w); return w; });
  return scene(G, (s, tt) => {
    s.w.rotation.y = -.55 + Math.sin(tt * W) * .28;
    items.forEach(it => it.position.y = it.userData.y + Math.max(0, Math.sin(tt * W * 2 + it.userData.p)) * .045);
    const cyc = 4, k = Math.floor(tt / cyc) % fl.length, ph = (tt % cyc) / cyc, e = Math.min(1, ph / .14, (1 - ph) / .14), ease = e * e * (3 - 2 * e);
    fl.forEach((f, i) => { f.visible = i === k; });
    const f = fl[k]; f.scale.setScalar(Math.max(.001, ease)); f.position.y = 1.4 + Math.sin(tt * W) * .1 + (1 - ease) * -.35; f.rotation.set(-.35 + Math.sin(tt * W) * .15, tt * .9, .2);
  }, { tilt: .62, y: -1.3, cz: 8.9 });
}

/* the other objects, accents from the scheme */
const K = {};
{ const G = new THREE.Group(); G.add(rbox(2.4, 1.5, 1, .32, M.ink)); const lens = cyl(.64, .55, M.chrome, 64); lens.rotation.x = Math.PI / 2; lens.position.z = .68; G.add(lens);
  const rg = new THREE.Mesh(new THREE.TorusGeometry(.5, .06, 20, 64), M.ink); rg.position.z = .97; G.add(rg); const gl = new THREE.Mesh(new THREE.CircleGeometry(.47, 64), M.dark); gl.position.z = .965; G.add(gl);
  const hl = new THREE.Mesh(new THREE.CircleGeometry(.12, 32), new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: .55 })); hl.position.set(-.17, .18, .97); G.add(hl);
  const bt = cyl(.18, .16, M.warm); bt.position.set(.78, .82, 0); G.add(bt); const f = rbox(.5, .22, .06, .03, M.acc); f.position.set(-.72, .47, .51); G.add(f);
  K.camera = () => scene(G, (o, t) => { o.w.rotation.y = -.45 + Math.sin(t * W) * .35; o.w.rotation.x = .12 + Math.sin(t * W) * .06; bt.position.y = .82 - Math.max(0, Math.sin(t * W * 2)) * .04; }, { y: -1.15 }); }
{ const G = new THREE.Group(), sl = []; for (let i = 0; i < 3; i++) { const m = rbox(2.2, 1.5, .09, .04, M.porc); G.add(m); sl.push(m); }
  const grid = new THREE.Group(); const hb = mesh(new THREE.BoxGeometry(2, .28, .02), M.acc, 0, .5, 0); grid.add(hb);
  [.12, -.18, -.48].forEach(y => grid.add(mesh(new THREE.BoxGeometry(2, .025, .02), M.ink, 0, y, 0))); [-.35, .35].forEach(x => grid.add(mesh(new THREE.BoxGeometry(.025, 1.05, .02), M.ink, x, -.15, 0)));
  grid.position.z = .055; sl[2].add(grid);
  K.sheets = () => scene(G, (o, t) => { const sp = .16 + Math.sin(t * W) * .07; sl.forEach((m, i) => { m.position.set((i - 1) * sp * .6, (i - 1) * sp * .4, (i - 1) * sp * 1.6); m.rotation.z = (i - 1) * sp * .35; }); o.w.rotation.y = .5 + Math.sin(t * W) * .25; }, { tilt: -.45, y: -1.2 }); }
{ const G = new THREE.Group(); G.add(rbox(2.5, 1.55, .62, .52, M.porc)); const tail = new THREE.Mesh(new THREE.ConeGeometry(.32, .6, 32), M.porc); tail.position.set(-.85, -.82, 0); tail.rotation.z = -2.6; G.add(tail);
  const dots = [-.52, 0, .52].map((x, i) => { const d = mesh(new THREE.SphereGeometry(.17, 32, 24), i === 1 ? M.acc : M.ink, x, 0, .34); G.add(d); return d; });
  K.bubble = () => scene(G, (o, t) => { dots.forEach((d, i) => d.position.y = Math.max(0, Math.sin(t * W * 4 - i * .8)) * .16); o.w.rotation.y = -.35 + Math.sin(t * W) * .3; o.w.rotation.z = Math.sin(t * W) * .05; }, { y: -1.2 }); }
{ const G = new THREE.Group(), T = [], sz = 1, gap = .16;
  [[-1, 1], [1, 1], [-1, -1], [1, -1]].forEach(([x, y], i) => { const m = rbox(sz, sz, .42, .2, i === 0 ? M.warm : i === 3 ? M.acc : M.ink); m.position.set(x * (sz + gap) / 2, y * (sz + gap) / 2, 0); m.userData = { x: m.position.x, y: m.position.y, i }; G.add(m); T.push(m); });
  const order = [0, 1, 3, 2];
  K.avatar = () => scene(G, (o, t) => { o.w.rotation.x = -.42 + Math.sin(t * W) * .08; o.w.rotation.y = .38 + Math.sin(t * W) * .2; o.w.rotation.z = .1;
    T.forEach(m => { const k = order.indexOf(m.userData.i), ph = ((t - k * .45) % 3 + 3) % 3, lift = ph < 1 ? Math.sin(ph * Math.PI) : 0; m.position.z = lift * .42; m.position.x = m.userData.x * (1 + lift * .1); m.position.y = m.userData.y * (1 + lift * .1); m.rotation.z = lift * .18; }); }, { y: -1.35, cz: 7.4 }); }

const cache = {};
const get = (kind, kit) => { const key = kind === 'bin' ? 'bin:' + kit : kind; return cache[key] || (cache[key] = kind === 'bin' ? makeBin(kit) : K[kind]()); };
const KINDS = ['bin', 'camera', 'sheets', 'bubble', 'avatar'];
const app = document.querySelector('.app');

function paint(now) {
  requestAnimationFrame(paint);
  const t = RM ? 1.6 : now / 1000, dark = app.classList.contains('D'), vw = innerWidth, vh = innerHeight;
  for (const el of app.querySelectorAll('.o3')) {
    if (!el.offsetParent) continue;
    const r = el.getBoundingClientRect(); if (r.width < 4 || r.height < 4 || r.bottom < 0 || r.top > vh || r.right < 0 || r.left > vw) continue;
    const kind = KINDS.find(k => el.classList.contains(k)); if (!kind) continue;
    const kit = kind === 'bin' ? (el.dataset.kit || (window.binKit ? window.binKit() : 'mixed')) : '';
    const dpr = Math.min(2, devicePixelRatio || 1), w = Math.min(N, Math.round(r.width * dpr)), h = Math.min(N, Math.round(r.height * dpr));
    let c = el.firstElementChild; if (!c || c.tagName !== 'CANVAS') { c = document.createElement('canvas'); c.className = 'o3c'; el.prepend(c); el.classList.add('live'); }
    if (c.width !== w || c.height !== h) { c.width = w; c.height = h; }
    if (RM && c.dataset.k === kind + kit + dark + window.__scheme) continue; c.dataset.k = kind + kit + dark + window.__scheme;
    const k = get(kind, kit); k.gm.opacity = dark ? .95 : .55; k.cam.aspect = w / h; k.cam.updateProjectionMatrix(); k.anim(k, t);
    R.setViewport(0, 0, w, h); R.setScissor(0, 0, w, h); R.clear(); R.render(k.s, k.cam);
    const cx = c.getContext('2d'); cx.clearRect(0, 0, w, h); cx.drawImage(R.domElement, 0, N - h, w, h, 0, 0, w, h);
  }
}
const xc = document.createElement('canvas');
window.O3 = { setScheme: k => { window.__scheme = k; setScheme(k); }, kits: Object.keys(KITS),
  /* export one frame as a transparent PNG (used to make the app's animated loops) */
  frame: (kind, kit, dark, t, size = 384) => { const k = get(kind, kit); k.gm.opacity = dark ? .95 : .55; k.cam.aspect = 1; k.cam.updateProjectionMatrix(); k.anim(k, t);
    R.setViewport(0, 0, size, size); R.setScissor(0, 0, size, size); R.clear(); R.render(k.s, k.cam); xc.width = xc.height = size; const cx = xc.getContext('2d'); cx.clearRect(0, 0, size, size); cx.drawImage(R.domElement, 0, N - size, size, size, 0, 0, size, size); return xc.toDataURL('image/png'); } };
setScheme(window.__scheme || 'indigo');
requestAnimationFrame(paint);
}
