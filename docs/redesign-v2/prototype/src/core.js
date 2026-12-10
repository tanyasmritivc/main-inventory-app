// ===================== core: icons, router, sheets, native UI =====================
const P = {
back:'M15 5l-7 7 7 7',chev:'M9 5l7 7-7 7',down:'M6 9l6 6 6-6',up:'M6 15l6-6 6 6',plus:'M12 5v14M5 12h14',minus:'M5 12h14',x:'M6 6l12 12M18 6L6 18',check:'M5 12.5l4.5 4.5L19 7',
bell:'M6 16v-5a6 6 0 0112 0v5l1.5 2h-15zM10 20.5a2 2 0 004 0',more:'M5.5 12h.01M12 12h.01M18.5 12h.01',search:'M11 4a7 7 0 100 14 7 7 0 000-14zM20 20l-4-4',
chat:'M4 6.5A3.5 3.5 0 017.5 3h9A3.5 3.5 0 0120 6.5v7a3.5 3.5 0 01-3.5 3.5H11l-4.5 4v-4A3.5 3.5 0 014 13.5z',grid:'M4 4h7v7H4zM13 4h7v7h-7zM4 13h7v7H4zM13 13h7v7h-7z',
camera:'M4 8h3l2-3h6l2 3h3v11H4zM12 16.5a3.5 3.5 0 100-7 3.5 3.5 0 000 7z',photo:'M4 5h16v14H4zM4 16l5-5 4 4 3-3 4 4M15.5 9h.01',doc:'M7 3h7l5 5v13H7zM14 3v5h5',sheet:'M4 5h16v14H4zM4 10h16M4 15h16M10 5v14',
mic:'M12 3a3 3 0 013 3v6a3 3 0 01-6 0V6a3 3 0 013-3zM5 11a7 7 0 0014 0M12 18v3',send:'M12 19V5M5.5 11.5L12 5l6.5 6.5',wave:'M4 10v4M8 7v10M12 4v16M16 8v8M20 11v2',
gear:'M12 15a3 3 0 100-6 3 3 0 000 6zM19.4 15a1.65 1.65 0 00.33 1.82l.06.06a2 2 0 11-2.83 2.83l-.06-.06a1.65 1.65 0 00-1.82-.33 1.65 1.65 0 00-1 1.51V21a2 2 0 11-4 0v-.09a1.65 1.65 0 00-1-1.51 1.65 1.65 0 00-1.82.33l-.06.06a2 2 0 11-2.83-2.83l.06-.06A1.65 1.65 0 004.6 15a1.65 1.65 0 00-1.51-1H3a2 2 0 110-4h.09A1.65 1.65 0 004.6 9a1.65 1.65 0 00-.33-1.82l-.06-.06a2 2 0 112.83-2.83l.06.06A1.65 1.65 0 009 4.6a1.65 1.65 0 001-1.51V3a2 2 0 114 0v.09a1.65 1.65 0 001 1.51 1.65 1.65 0 001.82-.33l.06-.06a2 2 0 112.83 2.83l-.06.06A1.65 1.65 0 0019.4 9a1.65 1.65 0 001.51 1H21a2 2 0 110 4h-.09a1.65 1.65 0 00-1.51 1z',
share:'M12 15V3M8 7l4-4 4 4M5 11v9h14v-9',print:'M7 9V3h10v6M7 17H5a2 2 0 01-2-2v-4a2 2 0 012-2h14a2 2 0 012 2v4a2 2 0 01-2 2h-2M7 14h10v7H7z',tag:'M3 12V4h8l9 9-8 8zM7.5 7.5h.01',
cart:'M3 4h2l2.5 11h11L21 8H7M9 20h.01M18 20h.01',box:'M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4M12 11v10',out:'M14 4h6v6M20 4l-9 9M18 14v6H4V6h6',in:'M10 20H4v-6M4 20l9-9M6 10V4h14v14h-6',
person:'M12 12a4 4 0 100-8 4 4 0 000 8zM4 21a8 8 0 0116 0',people:'M9 11a4 4 0 100-8 4 4 0 000 8zM2 21a7 7 0 0114 0M16 3.5a4 4 0 010 7.5M22 21a7 7 0 00-5-6.7',
qr:'M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h2v2h-2zM18 18h2v2h-2zM14 18v2M18 14h2',barcode:'M4 6v12M7 6v12M10 6v12M14 6v12M16 6v12M20 6v12',flash:'M13 3L5 14h6l-1 7 8-11h-6z',
spark:'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8zM19 15l.8 2.2L22 18l-2.2.8L19 21l-.8-2.2L16 18l2.2-.8z',trash:'M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v6M14 11v6',
pencil:'M4 20h4L19 9l-4-4L4 16zM13.5 6.5l4 4',copy:'M8 8h11v12H8zM5 16V4h11',refresh:'M20 11a8 8 0 10-2.3 5.7M20 4v7h-7',
tup:'M7 10v10H4V10zM7 10l4-7a2 2 0 013 2v4h5a2 2 0 012 2.3l-1.4 7A2 2 0 0117.6 20H7',tdn:'M17 14V4h3v10zM17 14l-4 7a2 2 0 01-3-2v-4H5a2 2 0 01-2-2.3l1.4-7A2 2 0 016.4 4H17',
stop:'M7 7h10v10H7z',link:'M10 14a4 4 0 005.7 0l3-3a4 4 0 00-5.7-5.7l-1 1M14 10a4 4 0 00-5.7 0l-3 3a4 4 0 005.7 5.7l1-1',filter:'M4 6h16M7 12h10M10 18h4',
globe:'M12 21a9 9 0 100-18 9 9 0 000 18zM3 12h18M12 3a14 14 0 010 18M12 3a14 14 0 000 18',lock:'M6 11h12v10H6zM8 11V7a4 4 0 018 0v4',eye:'M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12zM12 15a3 3 0 100-6 3 3 0 000 6z',
folder:'M3 6h6l2 2h10v11H3z',clock:'M12 21a9 9 0 100-18 9 9 0 000 18zM12 7v5l3 2',pin:'M12 21s7-6.5 7-12a7 7 0 00-14 0c0 5.5 7 12 7 12zM12 11a2 2 0 100-4 2 2 0 000 4z',
mail:'M3 6h18v12H3zM3 7l9 6 9-6',key:'M15 7a4 4 0 11-3.5 6L5 19.5V22H2v-3l6.5-6.5A4 4 0 0115 7z',plug:'M9 2v6M15 2v6M6 8h12v4a6 6 0 01-12 0zM12 18v4',
list:'M9 6h11M9 12h11M9 18h11M4 6h.01M4 12h.01M4 18h.01',note:'M5 4h14v16H5zM9 9h6M9 13h6M9 17h3',warn:'M12 4l9 16H3zM12 10v4M12 17h.01',
cube:'M12 3l8 4.5v9L12 21l-8-4.5v-9zM12 12l8-4.5M12 12v9M12 12L4 7.5',hist:'M3 12a9 9 0 103-6.7L3 8M3 3v5h5M12 7v5l3 2',compose:'M11 4H5v15h15v-6M18 3l3 3-9 9H9v-3z',
sun:'M12 17a5 5 0 100-10 5 5 0 000 10zM12 1v2M12 21v2M4.2 4.2l1.4 1.4M18.4 18.4l1.4 1.4M1 12h2M21 12h2M4.2 19.8l1.4-1.4M18.4 5.6l1.4-1.4',textsz:'M4 7V5h10v2M9 5v14M14 12v-1h7v1M17.5 11v8',
flag:'M5 21V4h11l-2 4 2 4H5',cal:'M4 6h16v15H4zM4 10h16M8 3v4M16 3v4',dollar:'M12 3v18M17 7a4 3 0 00-5-2 3.5 3 0 000 6 3.5 3 0 010 6 4 3 0 01-5-2',
undo:'M9 14L4 9l5-5M4 9h10a6 6 0 010 12h-3',redo:'M15 14l5-5-5-5M20 9H10a6 6 0 000 12h3',bold:'M7 4h6a4 4 0 010 8H7zM7 12h7a4 4 0 010 8H7z',rotate:'M4 12a8 8 0 0114-5.3L20 9M20 4v5h-5',
type:'M5 6V4h14v2M12 4v16M9 20h6',line:'M4 12h16',square:'M5 5h14v14H5z',logout:'M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10',
align:'M12 3v18M6 8h12M8 16h8',unlock:'M6 11h12v10H6zM8 11V7a4 4 0 017.5-2',play:'M7 4l13 8-13 8z',inbox:'M3 13l3-8h12l3 8v6H3zM3 13h5l1 3h6l1-3h5',
heart:'M12 20s-8-5-8-11a4.5 4.5 0 018-2.8A4.5 4.5 0 0120 9c0 6-8 11-8 11z',sort:'M7 4v16M3 16l4 4 4-4M17 20V4M13 8l4-4 4 4',
apple:'M15.5 12.6c0-2.3 1.9-3 1.9-3-1-1.5-2.6-1.7-3.2-1.7-1.3-.1-2.6.8-3.2.8-.7 0-1.7-.8-2.8-.8C6.6 7.9 5 9.2 5 12c0 3.5 2.5 7.4 4.1 7.4.8 0 1.3-.6 2.5-.6s1.6.6 2.6.6c1.5 0 2.7-3 3-4-1.5-.6-1.7-1.9-1.7-2.8zM13.7 5.9c.6-.8 1-1.8.9-2.9-.9.1-2 .7-2.6 1.4-.6.6-1.1 1.7-.9 2.7 1 .1 2-.5 2.6-1.2z'};
const ic = (n, c = '') => `<svg class="i ${c}" viewBox="0 0 24 24"${n === 'more' ? ' style="stroke-width:3.2"' : ''}${n === 'apple' ? ' style="fill:currentColor;stroke:none"' : ''}><path d="${P[n] || P.box}"/></svg>`;
const MARK = 'M12 24A12 12 0 0 1 24 12L40.5 12A5 5 0 0 1 45.5 17L45.5 38.5A4.5 4.5 0 0 0 50 43A4.5 4.5 0 0 0 54.5 38.5L54.5 17A5 5 0 0 1 59.5 12L76 12A12 12 0 0 1 88 24L88 40.5A5 5 0 0 1 83 45.5L61.5 45.5A4.5 4.5 0 0 0 57 50A4.5 4.5 0 0 0 61.5 54.5L83 54.5A5 5 0 0 1 88 59.5L88 76A12 12 0 0 1 76 88L59.5 88A5 5 0 0 1 54.5 83L54.5 61.5A4.5 4.5 0 0 0 50 57A4.5 4.5 0 0 0 45.5 61.5L45.5 83A5 5 0 0 1 40.5 88L24 88A12 12 0 0 1 12 76L12 59.5A5 5 0 0 1 17 54.5L38.5 54.5A4.5 4.5 0 0 0 43 50A4.5 4.5 0 0 0 38.5 45.5L17 45.5A5 5 0 0 1 12 40.5Z';
const mark = (c = 'mark') => `<svg class="${c}" viewBox="0 0 100 100"><path fill="currentColor" d="${MARK}"/></svg>`;
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
// action attribute: every tappable element routes through A[name](param, el)
const on = (a, p) => `data-a="${a}"${p !== undefined ? ` data-p="${esc(typeof p === 'string' ? p : JSON.stringify(p))}"` : ''}`;
const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
const wait = ms => new Promise(r => setTimeout(r, ms));
const A = {}, S = {}, SH = {};
let APP, ROOT;

// ---------- router: one stack per tab, plus a flow stack for launch/onboarding ----------
const NAV = { key: 'flow', st: { flow: [], ask: [], spaces: [] } };
const top_ = () => { const s = NAV.st[NAV.key]; return s[s.length - 1]; };
function build(name, p) {
  const d = S[name](p || {});
  const el = document.createElement('div'); el.className = 'scr ' + (d.cls || ''); el.dataset.s = name;
  el.innerHTML = `<div class="eb t"></div><div class="ctitle">${d.title || ''}</div><div class="top">${d.top ?? defTop(d)}</div><div class="sc ${d.flush ? 'flush' : ''}">${d.html}</div><div class="eb b"></div>${d.bottom || ''}`;
  const sc = $('.sc', el); sc.addEventListener('scroll', () => edges(el, sc), { passive: true });
  return { name, p: p || {}, el, d };
}
function defTop(d) { return `${d.noBack ? '' : `<button class="fb" ${on('pop')} aria-label="Back">${ic('back')}</button>`}<div class="sp"></div>${d.right || ''}`; }
function edges(el, sc) { const t = sc.scrollTop; el.classList.toggle('st', t > 4); el.classList.toggle('st2', t > 64); el.classList.toggle('sb', sc.scrollHeight - t - sc.clientHeight > 4); }
function mountEnt(e) { ROOT.appendChild(e.el); e.d.mount && e.d.mount(e.el, e.p); requestAnimationFrame(() => edges(e.el, $('.sc', e.el))); }
function chrome() { const t = top_(); $('.tabs', APP).classList.toggle('off', !(t && t.d.tabs)); $$('.tabs .tb', APP).forEach(b => b.classList.toggle('on', b.dataset.p === NAV.key)); $$('.scr', ROOT).forEach(s => s.classList.toggle('cur', t && s === t.el)); syncIndex(); }
function push(name, p, anim = 'r') {
  const prev = top_(); const e = build(name, p); e.anim = anim; e.el.classList.add(anim); mountEnt(e); NAV.st[NAV.key].push(e);
  e.el.offsetWidth; e.el.classList.remove(anim); if (prev) { if (anim === 'r') prev.el.classList.add('l'); setTimeout(() => { if (top_() !== prev) prev.el.classList.add('hid'); }, 480); }
  chrome(); return e;
}
function pop(n = 1) {
  const s = NAV.st[NAV.key]; if (s.length < 2) return;
  for (let k = 0; k < n && s.length > 1; k++) { const e = s.pop(); e.el.classList.add(e.anim || 'r'); setTimeout(() => e.el.remove(), 470); }
  const t = top_(); t.el.classList.remove('hid'); t.el.offsetWidth; t.el.classList.remove('l'); rerender(t); chrome();
}
function rerender(e = top_()) { if (!e) return; const sc = $('.sc', e.el), y = sc.scrollTop; const d = S[e.name](e.p); e.d = d; sc.innerHTML = d.html; $('.top', e.el).innerHTML = d.top ?? defTop(d); $('.ctitle', e.el).innerHTML = d.title || ''; const cin = $('#cin', e.el), val = cin ? cin.value : null, foc = cin && document.activeElement === cin; const eb = $('.eb.b', e.el); while (eb.nextSibling) eb.nextSibling.remove(); if (d.bottom) eb.insertAdjacentHTML('afterend', d.bottom); const nc = $('#cin', e.el); if (nc && val !== null) { nc.value = val; if (foc) nc.focus(); } d.mount && d.mount(e.el, e.p, true); sc.scrollTop = d.cls === 'chat' ? sc.scrollHeight : y; edges(e.el, sc); }
function clearStack(k) { NAV.st[k].forEach(e => e.el.remove()); NAV.st[k] = []; }
function tab(k) {
  if (NAV.key === k) { if (NAV.st[k].length > 1) pop(NAV.st[k].length - 1); else { const sc = $('.sc', top_().el); sc.scrollTo({ top: 0, behavior: 'smooth' }); } return; }
  const old = top_(); NAV.key = k; if (!NAV.st[k].length) { const e = build(k === 'ask' ? 'home' : 'spaces'); mountEnt(e); NAV.st[k].push(e); }
  const t = top_(); t.el.classList.remove('hid', 'l'); t.el.classList.add('f'); t.el.offsetWidth; t.el.classList.remove('f'); rerender(t);
  if (old) { old.el.classList.add('f'); setTimeout(() => { old.el.classList.add('hid'); old.el.classList.remove('f'); }, 300); }
  chrome();
}
function enterApp(chatFirst) { clearStack('flow'); clearStack('ask'); clearStack('spaces'); NAV.key = 'ask'; const e = build('home'); e.el.classList.add('f'); mountEnt(e); NAV.st.ask.push(e); e.el.offsetWidth; e.el.classList.remove('f'); chrome(); if (chatFirst) setTimeout(() => push('chat', { welcome: true }), 350); }
function goFlow(name, p) { clearStack('ask'); clearStack('spaces'); clearStack('flow'); NAV.key = 'flow'; const e = build(name, p); mountEnt(e); NAV.st.flow.push(e); chrome(); }
A.pop = () => pop(); A.push = p => push(p.s, p); A.tab = k => tab(k); A.up = p => push(p.s, p, 'up');

// ---------- sheets (page sheets with their own navigation stack) ----------
const SHS = { pages: [], opts: {} };
function sheet(name, p, opts = {}) {
  if (SHS.open) closeSheet(true);
  const sh = $('.sheet', APP); sh.className = 'sheet' + (opts.card ? ' card-sh' : '') + (opts.native ? ' nv' : '');
  sh.style.height = opts.h === 'medium' ? '56%' : opts.h === 'small' ? '40%' : typeof opts.h === 'number' ? opts.h + 'px' : 'calc(100% - 62px)';
  sh.innerHTML = '<div class="grab"></div>'; SHS.pages = []; SHS.opts = opts; SHS.open = true;
  spush(name, p, true); $('.dim', APP).classList.add('on'); APP.classList.toggle('shon', !opts.card && opts.h !== 'medium' && opts.h !== 'small');
  requestAnimationFrame(() => sh.classList.add('on'));
}
function spBuild(name, p) { const d = SH[name](p || {}); const el = document.createElement('div'); el.className = 'spg';
  el.innerHTML = `<div class="stop">${d.left ?? (SHS.pages.length ? `<button class="x" ${on('spop')} aria-label="Back">${ic('back', 's')}</button>` : '')}<div class="t">${d.title || ''}</div>${d.right ?? `<button class="x" ${on('closeSheet')} aria-label="Close">${ic('x', 's')}</button>`}</div>${d.html}`; return { name, p: p || {}, el, d }; }
function spush(name, p, first) { const sh = $('.sheet', APP); const prev = SHS.pages[SHS.pages.length - 1]; const e = spBuild(name, p); if (!first) e.el.classList.add('r'); sh.appendChild(e.el); SHS.pages.push(e); e.d.mount && e.d.mount(e.el, e.p); e.el.offsetWidth; e.el.classList.remove('r'); if (prev) prev.el.classList.add('l'); }
function spop() { const e = SHS.pages.pop(); if (!e) return; if (!SHS.pages.length) return closeSheet(); e.el.classList.add('r'); setTimeout(() => e.el.remove(), 450); const t = SHS.pages[SHS.pages.length - 1]; srender(t); t.el.classList.remove('l'); }
function srender(t = SHS.pages[SHS.pages.length - 1]) { if (!t) return; const y = t.el.scrollTop; const n = spBuild(t.name, t.p); t.el.innerHTML = n.el.innerHTML; t.d = n.d; t.d.mount && t.d.mount(t.el, t.p, true); t.el.scrollTop = y; }
function closeSheet(instant) { const sh = $('.sheet', APP); sh.classList.remove('on'); $('.dim', APP).classList.remove('on'); APP.classList.remove('shon'); SHS.open = false; const cb = SHS.opts.onClose; SHS.opts = {}; if (instant) sh.innerHTML = ''; else setTimeout(() => { if (!SHS.open) sh.innerHTML = ''; }, 460); cb && cb(); rerender(); }
A.spop = () => spop(); A.closeSheet = () => { const t = SHS.pages[SHS.pages.length - 1]; if (t && t.d.dirty && t.d.dirty()) return alert('Discard changes?', 'Your edits will be lost.', [{ t: 'Keep editing', s: 'bold' }, { t: 'Discard', s: 'dz', fn: () => closeSheet() }]); closeSheet(); };
A.sheet = p => sheet(p.s, p, p.o || {}); A.spush = p => spush(p.s, p);

// ---------- native iOS pieces ----------
function alert(title, msg, btns = [{ t: 'OK', s: 'bold' }], opt = {}) {
  const a = $('.alert', APP); const v = btns.length > 2;
  a.innerHTML = `<div class="box nv"><div class="bd"><h5>${title}</h5>${msg ? `<p>${msg}</p>` : ''}${opt.input !== undefined ? `<input id="alIn" value="${esc(opt.input)}" placeholder="${esc(opt.ph || '')}">` : ''}</div><div class="acts ${v ? 'v' : ''}">${btns.map((b, i) => `<button class="${b.s || ''}" data-i="${i}">${b.t}</button>`).join('')}</div></div>`;
  a.classList.add('on'); const inp = $('#alIn', a); if (inp) setTimeout(() => inp.focus(), 50);
  $$('.acts button', a).forEach(b => b.onclick = () => { const x = btns[+b.dataset.i]; const val = inp ? inp.value : undefined; a.classList.remove('on'); x.fn && x.fn(val); });
}
function asheet(msg, btns) {
  const a = $('.asheet', APP); $('.dim', APP).classList.add('on');
  a.innerHTML = `<div class="g nv">${msg ? `<p>${msg}</p>` : ''}${btns.map((b, i) => `<button class="${b.s || ''}" data-i="${i}">${b.t}</button>`).join('')}</div><button class="cancel" data-i="-1">Cancel</button>`;
  a.classList.add('on'); const close = () => { a.classList.remove('on'); if (!SHS.open) $('.dim', APP).classList.remove('on'); };
  $$('button', a).forEach(b => b.onclick = () => { close(); const i = +b.dataset.i; if (i >= 0) btns[i].fn && btns[i].fn(); });
}
function menu(el, items) {
  const m = $('.menu', APP), v = $('.menuveil', APP), r = el.getBoundingClientRect(), ar = APP.getBoundingClientRect(), sc = ar.width / 390;
  m.innerHTML = items.map((x, i) => `<button class="${x.dz ? 'dz' : ''} ${x.sep ? 'sep' : ''}" data-i="${i}"><span>${x.t}</span>${x.i ? ic(x.i, 's') : ''}</button>`).join('');
  let left = (r.right - ar.left) / sc - 250, topY = (r.bottom - ar.top) / sc + 8; if (left < 10) left = 10; const h = items.length * 47; if (topY + h > 800) topY = (r.top - ar.top) / sc - h - 8;
  m.style.left = left + 'px'; m.style.top = topY + 'px'; m.style.transformOrigin = `${(r.left - ar.left) / sc - left + 20}px ${topY < (r.top - ar.top) / sc ? '100%' : '0'}`;
  m.classList.add('on', 'nv'); v.classList.add('on');
  const close = () => { m.classList.remove('on'); v.classList.remove('on'); }; v.onclick = close;
  $$('button', m).forEach(b => b.onclick = () => { close(); const x = items[+b.dataset.i]; x.fn && x.fn(); });
}
let toastT; function toast(msg, undo) { const t = $('.toast', APP); t.innerHTML = `<span>${msg}</span>${undo ? '<button>Undo</button>' : ''}`; t.classList.add('on'); if (undo) $('button', t).onclick = () => { t.classList.remove('on'); undo(); };
  clearTimeout(toastT); toastT = setTimeout(() => t.classList.remove('on'), undo ? 4200 : 2400); }
const fmt = n => Number(n).toLocaleString('en-US');
const today = () => { const d = new Date(); return d.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' }); };
const nowT = () => new Date().toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' });
const uid = () => Math.random().toString(36).slice(2, 9);

const pl = (n, w) => `${fmt(n)} ${w}${n === 1 ? '' : 's'}`;
