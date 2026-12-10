// ===================== sample data (marked as sample in the panel) =====================
const D = {
  user: { name: 'Tanya', email: 'tanya@example.com', color: '#3F7D4F', role: 'Lead', team: 'Superpowered Jalapenos', contact: '' },
  org: 'sj', signedIn: false, setup: { first: false, ask: false, alert: false },
  orgs: [
    { id: 'sj', name: 'Superpowered Jalapenos', ini: 'S', color: '#3F7D4F', role: 'Admin', kind: 'Organization' },
    { id: 'me', name: 'Personal', ini: 'T', color: '#4257C9', role: 'Owner', kind: 'Personal' },
    { id: 'ws', name: 'My workshop', ini: 'M', color: '#9A5B10', role: 'Owner', kind: 'Organization', fresh: true }],
  spaces: [
    { id: 'fdb', org: 'sj', name: 'Fastener DB', ph: ['p1', 'p2', 'p4', 'p5'] },
    { id: 'pit', org: 'sj', name: 'Pit cart', ph: ['p3', 'p4', 'p1', 'p2'] },
    { id: 'ele', org: 'sj', name: 'Electronics shelf', ph: ['p5', 'p2', 'p1', 'p3'] },
    { id: 'lab', org: 'sj', name: 'Lab cage', ph: ['p4'], viewOnly: true, shared: true },
    { id: 'dsk', org: 'me', name: 'Desk drawer', ph: ['p2', 'p1'] }],
  items: [], notifs: [], chats: {}, orders: [], plan: [], loans: [], kits: [], docs: [], templates: [], people: [], invites: [],
  settings: { theme: 'light', text: 1, confirm: true, perso: true, len: 'Short', format: 'Bullets', phone: true, inapp: true, invAlerts: true, daily: true, disc: true, weekly: true, photoRem: true, quick: true, lock: false, paused: false, qs: '9:00 PM', qe: '8:00 AM', tz: 'Pacific Time', notifPerm: 'undetermined' },
  aliases: [{ k: 'the cage', v: 'Lab cage' }, { k: 'cart', v: 'Pit cart' }],
  prefs: ['Answer with bin locations first', 'Use metric sizes'],
  draft: null, extract: null
};
(function seed() {
  let n = 0; const add = (o) => D.items.push(Object.assign({ id: 'i' + (++n), qty: 0, unit: 'pcs', cat: 'Fasteners', low: 0, added: 'Oct 20, 2026', photos: [], docs: [], notes: '', tags: [] }, o));
  const fam = (g, sizes, base) => sizes.forEach(([sz, q, low, ph]) => add(Object.assign({ name: `${g}, ${sz}`, group: g, size: sz, qty: q, low, photo: ph }, base)));
  fam('5mm timing belt', [['120 teeth', 1, 2], ['140 teeth', 3, 2], ['160 teeth', 2, 3], ['43 teeth', 16, 4]], { loc: 'fdb', cat: 'Motion', photo: 'p5', imp: { file: 'Fastener and Mechanical Parts Database.xlsx', sheet: 'Belts', f: { 'Tooth Count': '120.0', 'Pitch': '5mm', 'Vendor SKU': 'GT2-5-120' } } });
  fam('GT2 timing pulley', [['20 teeth', 30, 10], ['36 teeth', 8, 10]], { loc: 'fdb', cat: 'Motion', photo: 'p4' });
  fam('M3 socket head screw', [['8 mm', 12, 20], ['12 mm', 140, 20], ['16 mm', 40, 20]], { loc: 'fdb', cat: 'Fasteners', photo: 'p1', pn: 'ISO 4762' });
  add({ name: 'M4 nylock nut', qty: 170, low: 40, loc: 'fdb', photo: 'p2', pn: 'DIN 985', brand: 'Bossard' });
  add({ name: 'M5 washer', size: 'Flat, stainless', qty: 1200, low: 100, loc: 'fdb', photo: 'p2', pn: 'DIN 125', price: '$0.03', reorder: '500 at 100' });
  add({ name: '608 ball bearing', qty: 24, low: 10, loc: 'fdb', cat: 'Motion', pn: '608-2RS', brand: 'SKF', barcode: '7316573521212', verified: { maker: 'SKF', spec: '8 × 22 × 7 mm, 2RS seals, 3.45 kN dynamic', fits: '8 mm shafts, 22 mm bores' } });
  add({ name: 'Traction wheel, 96 mm', qty: 4, low: 4, loc: 'pit', cat: 'Motion', photo: 'p3', out: { who: 'Sam', qty: 2, due: 'Dec 12' } });
  add({ name: 'Spur gear, 60T', qty: 3, low: 2, loc: 'pit', cat: 'Motion', photo: 'p4' });
  add({ name: 'Socket wrench set, 3/8 in', qty: 1, loc: 'pit', cat: 'Tools', out: { who: 'Priya', qty: 1, due: 'Dec 10' } });
  add({ name: 'Zip ties, 8 in', qty: 100, low: 30, loc: 'pit', cat: 'Supplies' });
  add({ name: 'Servo, 25 kg', qty: 6, low: 4, loc: 'ele', cat: 'Electronics', price: '$18.90', expiry: '', reorder: '4 at 4' });
  add({ name: 'Brushless motor controller', qty: 2, low: 2, loc: 'ele', cat: 'Electronics', docs: [{ n: 'Controller manual.pdf' }] });
  add({ name: '12 V battery', qty: 5, low: 3, loc: 'ele', cat: 'Electronics', expiry: 'Mar 2028' });
  add({ name: 'Unknown black bracket', qty: 0, loc: 'ele', cat: 'Uncategorized', review: true, photo: 'p4', conf: 0.42 });
  add({ name: 'Possible spring pack', qty: 0, loc: 'fdb', cat: 'Uncategorized', review: true, photo: 'p5', conf: 0.51 });
  add({ name: 'Oscilloscope', qty: 1, loc: 'lab', cat: 'Tools' }); add({ name: 'Soldering station', qty: 2, loc: 'lab', cat: 'Tools' });
  add({ name: 'USB-C cables', qty: 7, low: 3, loc: 'dsk', cat: 'Electronics' }); add({ name: 'Sticky notes', qty: 4, low: 2, loc: 'dsk', cat: 'Supplies' });
  D.notifs = [
    { id: 'n1', t: '3 things are getting low in Fastener DB', s: 'M3 screws 8 mm, 5mm belt 120 teeth, 160 teeth', when: '9:02 AM', unread: true, go: { a: 'push', p: { s: 'needs', sp: 'fdb', tab: 'low' } } },
    { id: 'n2', t: 'Priya’s socket wrench set is due back today', s: 'Checked out from Pit cart', when: '8:15 AM', unread: true, go: { a: 'push', p: { s: 'tracker' } } },
    { id: 'n3', t: 'Sam invited you to Lab cage', s: 'View only · shared Space', when: 'Yesterday', unread: false, go: { a: 'sheet', p: { s: 'invitePreview' } } },
    { id: 'n4', t: '2 photo captures need review', s: 'Electronics shelf', when: 'Mon', unread: false, go: { a: 'push', p: { s: 'needs', sp: 'ele', tab: 'review' } } }];
  D.orders = [
    { id: 'o1', sp: 'fdb', no: 'PO-1123', sup: 'McMaster-Carr', sku: '91290A113', part: 'M3 × 8 socket head screw', ord: 200, rec: 100, st: 'Partially received' },
    { id: 'o2', sp: 'fdb', no: 'PO-1123', sup: 'McMaster-Carr', sku: '94205A250', part: 'M4 nylock nut', ord: 100, rec: 100, st: 'Received' },
    { id: 'o3', sp: 'pit', no: 'AM-5530', sup: 'AndyMark', sku: 'am-4247', part: 'Traction wheel, 96 mm', ord: 4, rec: 0, st: 'Ordered' }];
  D.plan = [{ id: 'r1', item: 'i1', q: 4, st: 'buy' }, { id: 'r2', item: 'i8', q: 50, st: 'order' }];
  D.kits = [{ id: 'k1', name: 'Drivetrain v4', sp: 'fdb', lines: [{ n: 'M3 socket head screw, 12 mm', req: 48, have: 140 }, { n: '608 ball bearing', req: 8, have: 24 }, { n: 'GT2 timing pulley, 36 teeth', req: 12, have: 8 }, { n: '5mm timing belt, 120 teeth', req: 4, have: 1 }], res: false }];
  D.docs = [{ id: 'd1', kind: 'pdf', n: 'Controller manual.pdf', link: 'Brushless motor controller', when: 'Nov 30' }, { id: 'd2', kind: 'note', n: 'Bin layout for Pit cart', body: 'Top row: wheels and hubs. Middle: zip ties, spare gears. Bottom: tools.', when: 'Dec 2' }, { id: 'd3', kind: 'img', n: 'Shelf photo, Dec 1.jpg', when: 'Dec 1' }, { id: 'd4', kind: 'pdf', n: 'McMaster invoice 1123.pdf', link: 'M3 socket head screw, 8 mm', when: 'Nov 18' }];
  D.templates = [{ id: 't1', name: 'Bin label 2 × 1 in', w: 2, h: 1, els: [{ k: 'qr', x: 6, y: 10, w: 70, h: 70 }, { k: 'name', x: 86, y: 14, b: true }, { k: 'pn', x: 86, y: 40 }, { k: 'space', x: 86, y: 62 }] }, { id: 't2', name: 'Small item 1 × 0.5 in', w: 1, h: .5, els: [{ k: 'qr', x: 4, y: 4, w: 40, h: 40 }, { k: 'name', x: 50, y: 14, b: true }] }];
  D.people = [{ n: 'Tanya', r: 'Owner', e: 'tanya@example.com', c: '#3F7D4F' }, { n: 'Sam Patel', r: 'Admin', e: 'sam@example.com', c: '#9A5B10' }, { n: 'Priya Rao', r: 'Member', e: 'priya@example.com', c: '#4257C9' }, { n: 'Leo Chen', r: 'Member', e: 'leo@example.com', c: '#7A4BB5' }];
  D.invites = [{ e: 'maria@example.com', r: 'Member', when: '2 days ago' }];
  D.chats = { sj: { list: [{ id: 'c1', title: 'FindEZ', last: 'Morning! 3 things are getting low in Fastener DB.', when: '9:02 AM', msgs: null }, { id: 'c2', title: 'Pit cart restock', last: 'Added zip ties to the restock plan.', when: 'Mon', msgs: [{ r: 'u', t: 'What do we need for the pit cart?' }, { r: 'b', t: 'Zip ties are at 100 (fine). The traction wheels are at 4, right at your alert. Want me to add 4 to the restock plan?' }, { r: 'u', t: 'Yes' }, { r: 'b', t: 'Added zip ties to the restock plan.' }] }, { id: 'c3', title: 'Where are the bearings', last: 'Fastener DB, bin B3. You have 24.', when: 'Nov 28', msgs: [{ r: 'u', t: 'Where are the 608 bearings?' }, { r: 'b', t: 'Fastener DB, bin B3. You have 24.' }] }] }, me: { list: [] }, ws: { list: [] } };
})();
const org = () => D.orgs.find(o => o.id === D.org);
const spacesOf = (o = D.org) => D.spaces.filter(s => s.org === o);
const sp = id => D.spaces.find(s => s.id === id);
const it = id => D.items.find(i => i.id === id);
const itemsIn = s => D.items.filter(i => i.loc === s && !i.review);
const reviewIn = s => D.items.filter(i => i.loc === s && i.review);
const isLow = i => i.low && i.qty <= i.low;
const orgItems = () => D.items.filter(i => spacesOf().some(s => s.id === i.loc) && !i.review);
const units = arr => arr.reduce((a, i) => a + i.qty, 0);
const photo = k => k ? `background-image:url(a/${k}.jpg)` : '';
function groups(list) { const out = [], seen = {}; list.forEach(i => { if (i.group) { if (!seen[i.group]) { seen[i.group] = { g: i.group, items: [] }; out.push(seen[i.group]); } seen[i.group].items.push(i); } else out.push({ one: i }); }); return out; }
function findItems(q) { q = q.toLowerCase().replace(/[?.!]/g, ''); const words = q.split(/\s+/).filter(w => w.length > 1 && !['the', 'are', 'where', 'is', 'we', 'got', 'a', 'of', 'to', 'in', 'my', 'do', 'have', 'how', 'many', 'used', 'add', 'move', 'remove', 'delete', 'some', 'new', 'more', 'our', 'it', 'us', 'there', 'what', 'any', 'today', 'build', 'on'].includes(w) && !/^\d+$/.test(w));
  const sc = i => words.reduce((a, w) => a + ((i.name + ' ' + (i.pn || '') + ' ' + i.cat).toLowerCase().includes(w.replace(/s$/, '')) ? 1 : 0), 0);
  const r = orgItems().map(i => [sc(i), i]).filter(x => x[0] > 0).sort((a, b) => b[0] - a[0]); if (!r.length) return []; const best = r[0][0]; return r.filter(x => x[0] === best).map(x => x[1]); }
