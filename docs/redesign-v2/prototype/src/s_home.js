// ===================== 03 home, scope, add stuff · 21 notifications =====================
const unread = () => D.notifs.filter(n => n.unread).length;
const homeTop = () => `<div class="wm big">${mark()}<span>FindEZ</span></div><div class="sp"></div>
  <button class="fb" ${on('push', { s: 'notifs' })} aria-label="Notifications">${ic('bell')}${unread() ? `<span class="badge">${unread()}</span>` : ''}</button>
  <button class="orgav" ${on('orgSheet')} aria-label="Organization: ${esc(org().name)}"><span class="av" style="background:${org().color}">${org().ini}</span></button>`;
S.home = () => { const o = org(), its = orgItems(), sps = spacesOf(), low = its.filter(isLow), done = Object.values(D.setup).filter(Boolean).length, empty = !its.length;
  const out = D.items.filter(i => i.out && sps.some(s => s.id === i.loc)).length;
  const sug = [['camera', 'Snap a shelf', 'snap', D.setup.first], ['sheets', 'Import a sheet', 'importSheet', false], ['bubble', 'Tell FindEZ what you have', 'tellFindez', D.setup.ask]].filter(s => !s[3]).slice(0, 2);
  const chats = D.chats[o.id].list, unreadChat = !empty && low.length;
  return { tabs: true, top: homeTop(), title: '', html: `
  ${D.loadErr ? `<div class="card pad" style="text-align:center;margin-bottom:14px"><b>Couldn’t load ${esc(o.name)}</b><p class="muted" style="font-size:14px;margin:4px 0 10px">Check your connection and try again.</p><button class="btn k sm" ${on('homeRetry')}>Retry</button></div>` : ''}
  ${D.banner ? `<button class="hbanner anim" ${on('push', { s: 'whatsnew' })}><span class="tx"><b>New: Talk to your inventory</b><small>Tell FindEZ what changed.</small></span><span class="x" ${on('dismissBanner')} aria-label="Dismiss">${ic('x', 's')}</span></button>` : ''}
  <div class="tiles ${empty ? 'one' : ''}">
    <button class="tile tap" ${on('push', empty ? { s: 'chat', welcome: true } : { s: 'overview' })}>
      <b>${empty ? 'Let’s fill your inventory' : `${fmt(its.length)} items in ${pl(sps.length, 'space')}`}</b>
      <small>${empty ? `Setup ${done} of 3` : esc(o.name)}</small>
      <div class="o3 bin"></div></button>
    ${empty ? '' : `<button class="tile tap need" ${on('push', { s: 'overview' })}>
      <b>Needs you</b>
      <div class="nl"><span><i class="amb">${low.length}</i> running low</span><span><i>${out}</i> checked out</span><span><i>${D.plan.length}</i> to restock</span></div></button>`}
  </div>
  ${sug.length ? `<div class="hsec">Suggested</div>
  <div class="lgrp">${sug.map(([o3, t, a]) => `<button class="lrow" ${on(a)}><div class="o3 ${o3}"></div><span class="tx"><b>${t}</b><small>Suggested by FindEZ</small></span><span class="tm">${done ? '' : 'New'}</span></button>`).join('')}</div>` : ''}
  <div class="clist">
    <button class="crow" ${on('push', { s: 'chat', welcome: empty })}><div class="o3 avatar"></div><span class="tx"><b>FindEZ</b><small>${empty ? 'Hey Tanya, let’s add your first things.' : esc(chats[0]?.last || 'Ask me anything about your inventory.')}</small></span><span class="tm">${chats[0]?.when || 'Now'}${unreadChat || empty ? '<i class="ud"></i>' : ''}</span></button>
    ${chats.slice(1, 3).map(c => `<button class="crow" ${on('openChat', c.id)}><span class="ci">${ic('chat')}</span><span class="tx"><b>${esc(c.title)}</b><small>${esc(c.last)}</small></span><span class="tm">${c.when}</span></button>`).join('')}
  </div>
  <div class="hlinks">${empty ? '' : `<button ${on('push', { s: 'myinv' })}>My inventory</button><i></i>`}<button ${on('push', { s: 'history' })}>Chat history</button></div>`,
  mount: el => pullRefresh(el) }; };
function pullRefresh(el) { const sc = $('.sc', el); let y0 = null; sc.addEventListener('pointerdown', e => { if (sc.scrollTop <= 0) y0 = e.clientY; }); sc.addEventListener('pointerup', e => { if (y0 !== null && e.clientY - y0 > 70) { toast('Refreshed'); rerender(); } y0 = null; }); sc.addEventListener('wheel', e => { if (sc.scrollTop <= 0 && e.deltaY < -60 && !sc._r) { sc._r = 1; toast('Refreshed'); setTimeout(() => sc._r = 0, 1500); } }, { passive: true }); }
A.homeRetry = () => { D.loadErr = false; rerender(); toast('Loaded'); };
A.dismissBanner = (p, el, ev) => { D.banner = false; rerender(); };
A.snap = () => push('camera', {}, 'up');
A.importSheet = () => filePicker(f => push('importSave', { f }));
A.tellFindez = () => push('chat', { prefill: 'We got 200 M3 screws' });
A.openChat = id => push('chat', { id });
A.orgSheet = () => sheet('orgs', {}, { h: 560, card: true });
SH.orgs = () => ({ title: 'Organizations', html: `<div class="grp">${D.orgs.map(o => `<button class="row" ${on('switchOrg', o.id)}><span class="av" style="background:${o.color}">${o.ini}</span><span class="tx"><b>${esc(o.name)}</b><small>${o.kind} · ${o.role}</small></span>${o.id === D.org ? `<span class="blue">${ic('check', 's')}</span>` : ''}</button>`).join('')}</div>
  <div class="grp" style="margin-top:12px"><button class="row" ${on('newOrg')}><span class="ri">${ic('plus', 's')}</span><span class="tx"><b>New organization</b></span></button><button class="row" ${on('spush', { s: 'reviewInvite' })}><span class="ri">${ic('mail', 's')}</span><span class="tx"><b>Review invitation</b><small>Paste a link or code</small></span>${ic('chev', 's')}</button></div>
  <div class="grp" style="margin-top:12px"><button class="row" ${on('openSettings')}><span class="av" style="background:${D.user.color}">T</span><span class="tx"><b>${esc(D.user.name)}</b><small>Profile and settings</small></span>${ic('chev', 's')}</button></div>` });
A.switchOrg = id => { D.org = id; closeSheet(); clearStack('spaces'); const t = NAV.st.ask; while (t.length > 1) t.pop().el.remove(); NAV.key = 'ask'; rerender(t[0]); t[0].el.classList.remove('hid', 'l'); chrome(); toast('Switched to ' + org().name); };
A.newOrg = () => alert('New organization', 'Name it after your team, shop or company.', [{ t: 'Cancel' }, { t: 'Create', s: 'bold', fn: v => { if (!v) return; const id = uid(); D.orgs.push({ id, name: v, ini: v[0].toUpperCase(), color: '#7A4BB5', role: 'Owner', kind: 'Organization' }); D.chats[id] = { list: [] }; A.switchOrg(id); } }], { input: '', ph: 'Organization name' });
A.addStuff = () => sheet('addStuff', {}, { h: 430, card: true });
SH.addStuff = () => ({ title: 'Add stuff', html: `<div class="grp">
  <button class="sg" ${on('addPick', 'snap')}><div class="o3 camera"></div><span class="tx"><b>Snap a shelf</b><span>Auto extract finds and counts items</span></span>${ic('chev', 's')}</button>
  <button class="sg" ${on('addPick', 'tell')}><div class="o3 bubble"></div><span class="tx"><b>Just tell FindEZ</b><span>“Add 20 zip ties to Pit cart”</span></span>${ic('chev', 's')}</button>
  <button class="sg" ${on('addPick', 'import')}><div class="o3 sheets"></div><span class="tx"><b>Import a sheet</b><span>.xlsx, CSV or JSON up to 10 MB</span></span>${ic('chev', 's')}</button></div>` });
A.addPick = k => { closeSheet(); setTimeout(() => k === 'snap' ? A.snap() : k === 'tell' ? push('chat', { focus: true, prefill: 'Add 20 zip ties to Pit cart' }) : A.importSheet(), 250); };

S.notifs = () => ({ title: 'Notifications', right: `<button class="fb" ${on('notifMenu')} aria-label="More">${ic('more')}</button>`, html: `<h1 class="lt">Notifications</h1><p class="lsub">${unread()} unread</p>
  ${D.notifs.length ? `<div class="grp">${D.notifs.map(n => `<div class="row" style="padding-right:6px"><button class="tx" style="display:flex;gap:12px;align-items:center" ${on('openNotif', n.id)}><span class="ri ${n.unread ? 'b' : ''}">${ic(n.t.includes('low') ? 'warn' : n.t.includes('due') ? 'clock' : n.t.includes('invited') ? 'mail' : 'photo', 's')}</span><span class="tx"><b style="${n.unread ? '' : 'font-weight:500'}">${esc(n.t)}</b><small>${esc(n.s)} · ${n.when}</small></span></button><button class="dots" ${on('dismissNotif', n.id)} aria-label="Dismiss">${ic('x', 's')}</button></div>`).join('')}</div>`
  : `<div class="card empty"><div class="o3 bubble" style="width:110px;height:110px;margin:0 auto"></div><b>You’re all caught up</b><p>Heads-ups about low stock, due dates and invitations land here.</p></div>`}
  <div class="grp" style="margin-top:14px"><button class="row" ${on('openSettings', 'notifPrefs')}><span class="ri">${ic('gear', 's')}</span><span class="tx"><b>Notification preferences</b></span>${ic('chev', 's')}</button></div>` });
A.notifMenu = (p, el) => menu(el, [{ t: 'Mark all as read', i: 'check', fn: () => { D.notifs.forEach(n => n.unread = false); rerender(); } }, { t: 'Refresh', i: 'refresh', fn: () => toast('Up to date') }, { t: 'Clear all', i: 'trash', dz: 1, fn: () => alert('Clear all notifications?', '', [{ t: 'Cancel' }, { t: 'Clear', s: 'dz', fn: () => { D.notifs = []; rerender(); } }]) }]);
A.openNotif = id => { const n = D.notifs.find(x => x.id === id); n.unread = false; A[n.go.a](n.go.p); };
A.dismissNotif = id => { const n = D.notifs.find(x => x.id === id); D.notifs = D.notifs.filter(x => x !== n); rerender(); toast('Dismissed', () => { D.notifs.unshift(n); rerender(); }); };
S.whatsnew = () => ({ title: 'What’s new', html: `<div style="text-align:center"><div class="o3 avatar" style="width:150px;height:150px;margin:0 auto"></div><h1 class="lt">Talk to your inventory<span class="dot">.</span></h1><p class="lsub">Tell FindEZ what you added, used or moved and it updates your spaces. Ask what’s low and it answers from your own items.</p></div>
  <div class="grp"><div class="row"><span class="ri b">${ic('chat', 's')}</span><span class="tx"><b>Just say it</b><small>“Used 8 traction wheels today”</small></span></div><div class="row"><span class="ri b">${ic('camera', 's')}</span><span class="tx"><b>Snap a shelf</b><small>Auto extract counts what’s in the photo</small></span></div><div class="row"><span class="ri b">${ic('warn', 's')}</span><span class="tx"><b>Heads-ups</b><small>One morning note when things run low</small></span></div></div>
  <button class="btn k w" style="margin-top:14px" ${on('snap')}>Try snapping a shelf</button><button class="btn w" style="background:none" ${on('push', { s: 'plan' })}>Your plan</button>` });
S.plan = () => ({ title: 'Your plan', html: `<h1 class="lt">Founders Access</h1><p class="lsub">Everything is free while FindEZ gets ready for launch.</p>
  <div class="grp">${['Unlimited spaces and items', 'Auto extract from photos', 'Chat with your inventory', 'Labels and QR codes', 'Sharing and organizations'].map(x => `<div class="row"><span class="ri g" style="background:var(--grnbg);color:var(--grn)">${ic('check', 's')}</span><span class="tx"><b>${x}</b></span><span class="chip">Free plan: ${x.includes('Unlimited') ? '2 spaces' : x.includes('Auto') ? '20 / month' : 'Included'}</span></div>`).join('')}</div>
  <p class="muted" style="font-size:13px;margin:10px 6px">If paid plans arrive later, you’ll hear it from us first.</p>` });
