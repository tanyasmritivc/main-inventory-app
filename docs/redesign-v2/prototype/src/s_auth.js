// ===================== 01 launch, sign-in, recovery · 02 onboarding =====================
S.splash = () => ({ noBack: true, top: '', html: `<div class="splash"><div class="gl"></div><div class="mk">${mark()}<span>FindEZ</span></div></div>`,
  mount: () => setTimeout(() => { if (top_() && top_().name === 'splash') { const st = NAV.st.flow; st[0].el.remove(); st.length = 0; const e = build('welcome'); e.el.classList.add('f'); mountEnt(e); st.push(e); e.el.offsetWidth; e.el.classList.remove('f'); chrome(); } }, 1900) });
S.welcome = () => ({ noBack: true, top: '', html: `
  <div style="height:588px;display:flex;flex-direction:column;align-items:center;text-align:center;padding-top:20px">
    <div class="o3 avatar anim" style="width:190px;height:190px"></div>
    <h1 class="lt anim" style="font-size:38px;margin-top:10px">Talk to your<br>inventory<span class="dot">.</span></h1>
    <p class="muted anim" style="margin:10px 18px 0;font-size:16px">Scan a shelf or add items, then ask what you have, where it is, and what’s running low.</p>
    <div style="margin-top:auto;width:100%;display:grid;gap:10px">
      <button class="btn k w" ${on('push', { s: 'ob', q: 0 })}>Get started</button>
      <button class="btn w" style="background:none" ${on('push', { s: 'signin' })}>Already have an account? <b>&nbsp;Sign in</b></button>
    </div></div>` });
const authBtns = next => `<div style="display:grid;gap:10px">
  <button class="btn k w nv" ${on('provider', { p: 'Apple', next })}>${ic('apple')} Continue with Apple</button>
  <button class="btn w nv" style="background:var(--card);box-shadow:inset 0 0 0 1px var(--ln)" ${on('provider', { p: 'Google', next })}><b style="font-weight:800;color:#4285F4">G</b> Continue with Google</button>
  <button class="btn w" style="background:var(--card);box-shadow:inset 0 0 0 1px var(--ln)" ${on('push', { s: next === 'signup' ? 'signup' : 'emailin' })}>${ic('mail', 's')} Continue with email</button></div>`;
S.signin = () => ({ title: 'Sign in', html: `<h1 class="lt">Welcome back<span class="dot">.</span></h1><p class="lsub">Sign in to pick up where you left off.</p>${authBtns('signin')}
  <p class="muted" style="text-align:center;margin-top:18px;font-size:13.5px">New to FindEZ? <button class="blue" style="font-weight:600" ${on('push', { s: 'ob', q: 0 })}>Get started</button></p>` });
A.provider = async p => { sheet('providerSheet', p, { h: 'medium', native: true }); };
SH.providerSheet = p => ({ title: '', html: `<div style="text-align:center;padding-top:10px">${p.p === 'Apple' ? ic('apple', 'l') : '<b style="font-size:30px;color:#4285F4">G</b>'}<h2 style="margin-top:10px">${p.p === 'Apple' ? 'Use Apple ID with FindEZ' : 'Choose an account'}</h2>
  <p class="s">${p.p === 'Apple' ? 'Create an account using your Apple ID. You can hide your email.' : 'to continue to FindEZ'}</p>
  <div class="grp" style="text-align:left;margin:10px 0 16px"><button class="row" ${on('authOk', p)}><span class="av" style="background:${D.user.color}">T</span><span class="tx"><b>Tanya</b><small>${p.p === 'Apple' ? 'Hide my email' : 'tanya@example.com'}</small></span>${ic('chev', 's')}</button></div>
  <button class="btn k w" ${on('authOk', p)}>Continue</button><button class="btn w" style="background:none;margin-top:6px" ${on('authCancel')}>Cancel</button></div>` });
A.authCancel = () => { closeSheet(); toast('Sign-in cancelled'); };
A.authOk = p => { closeSheet(); D.signedIn = true; if (p.next === 'signin') { D.org = 'sj'; afterAuth(false); } else push('allset'); };
function afterAuth(chat) { if (D.settings.notifPerm === 'undetermined') permNotif(() => enterApp(chat)); else enterApp(chat); }
function permNotif(cb) { alert('“FindEZ” Would Like to Send You Notifications', 'Heads-ups when something runs low or is due back. You can change this in Settings.', [{ t: 'Don’t Allow', fn: () => { D.settings.notifPerm = 'denied'; cb && cb(); } }, { t: 'Allow', s: 'bold', fn: () => { D.settings.notifPerm = 'allowed'; cb && cb(); } }]); }
S.emailin = () => ({ title: 'Sign in with email', html: `<h1 class="lt">Sign in</h1><p class="lsub">Use the email and password you signed up with.</p>
  <div class="grp"><label class="fld"><span>Email</span><input id="em" type="email" value="tanya@example.com"></label><label class="fld"><span>Password</span><input id="pw" type="password" value="password1"></label></div>
  <p id="err" class="red" style="font-size:13.5px;margin:8px 6px 0"></p>
  <button class="btn k w" style="margin-top:14px" ${on('emailSignIn')}>Sign in</button>
  <button class="btn w" style="background:none;margin-top:4px" ${on('push', { s: 'forgot' })}>Forgot password?</button>` });
A.emailSignIn = async () => { const e = $('#em').value, p = $('#pw').value; if (!/.+@.+\..+/.test(e)) return $('#err').textContent = 'Enter a valid email address.'; if (p.length < 6) return $('#err').textContent = 'Password must be at least 6 characters.';
  $('#err').innerHTML = '<span class="spin" style="display:inline-block;vertical-align:middle"></span>'; await wait(900); D.signedIn = true; D.org = 'sj'; afterAuth(false); };
S.forgot = () => ({ title: 'Reset password', html: `<h1 class="lt">Reset your password</h1><p class="lsub">We’ll email you a link to set a new one.</p><div class="grp"><label class="fld"><span>Email</span><input id="fe" value="tanya@example.com"></label></div>
  <button class="btn k w" style="margin-top:14px" ${on('sendReset')}>Send reset link</button>` });
A.sendReset = () => { toast('Reset link sent'); push('newpw'); };
S.newpw = () => ({ title: 'New password', html: `<h1 class="lt">Choose a new password</h1><p class="lsub">Opened from the email link.</p><div class="grp"><label class="fld"><span>New password</span><input id="n1" type="password"></label><label class="fld"><span>Confirm password</span><input id="n2" type="password"></label></div>
  <p id="err" class="red" style="font-size:13.5px;margin:8px 6px 0"></p><button class="btn k w" style="margin-top:14px" ${on('savePw')}>Save password</button>` });
A.savePw = () => { const a = $('#n1').value, b = $('#n2').value; if (a.length < 8) return $('#err').textContent = 'Use at least 8 characters.'; if (a !== b) return $('#err').textContent = 'Passwords don’t match.'; toast('Password updated. Sign in again.'); pop(3); };
S.signup = () => ({ title: 'Create account', html: `<h1 class="lt">Create your account</h1><p class="lsub">Your answers stay with this account.</p>
  <div class="grp"><label class="fld"><span>Name</span><input id="sn" value="Tanya"></label><label class="fld"><span>Email</span><input id="se" value="tanya@example.com"></label><label class="fld"><span>Password</span><input id="sp" type="password" placeholder="At least 8 characters"></label></div>
  <div class="sect">Work details (optional)</div><div class="grp"><label class="fld"><span>Organization or team</span><input value="Superpowered Jalapenos"></label><label class="fld"><span>Role</span><input placeholder="e.g. Build lead"></label></div>
  <button class="row" style="margin-top:12px;padding-left:4px" ${on('toggleTerms')}><span id="tck" class="ck">${''}</span><span class="tx" style="font-size:14px">I agree to the <span class="blue">Terms of Service</span> and <span class="blue">Privacy Policy</span></span></button>
  <p id="err" class="red" style="font-size:13.5px;margin:4px 6px 0"></p><button class="btn k w" style="margin-top:10px" ${on('doSignup')}>Create account</button>` });
let terms = false; A.toggleTerms = () => { terms = !terms; const c = $('#tck'); c.classList.toggle('on', terms); c.innerHTML = terms ? ic('check', 'xs') : ''; };
A.doSignup = () => { if (($('#sp').value || '').length < 8) return $('#err').textContent = 'Password needs at least 8 characters.'; if (!terms) return $('#err').textContent = 'Please accept the terms to continue.'; push('verify', { e: $('#se').value }); };
S.verify = p => ({ title: 'Check your email', html: `<div style="text-align:center;padding-top:30px"><div class="o3 bubble" style="width:150px;height:150px;margin:0 auto"></div><h1 class="lt">Check your email<span class="dot">.</span></h1><p class="lsub">We sent a link to <b>${esc(p.e || D.user.email)}</b>. Tap it to verify, then come back.</p></div>
  <div style="display:grid;gap:8px;margin-top:10px"><button class="btn k w" ${on('verified')}>I’ve verified, continue</button><button class="btn w" ${on('toast', 'Verification email sent again')}>Resend email</button><button class="btn w" style="background:none" ${on('changeEmail')}>Change email address</button><button class="btn w" style="background:none" ${on('push', { s: 'emailin' })}>Continue to sign in</button></div>` });
A.toast = m => toast(m);
A.changeEmail = () => alert('Change email', 'We’ll send a new verification link.', [{ t: 'Cancel' }, { t: 'Send', s: 'bold', fn: v => { toast('Sent to ' + v); top_().p.e = v; rerender(); } }], { input: D.user.email });
A.verified = () => { D.signedIn = true; push('allset'); };
S.reconnect = () => ({ noBack: true, top: '', html: `<div style="text-align:center;padding-top:90px"><div class="o3 avatar" style="width:150px;height:150px;margin:0 auto;opacity:.7"></div><h1 class="lt">Reconnect to continue</h1><p class="lsub">We couldn’t refresh your session. Your sign-in is still saved on this iPhone.</p>
  <div class="grp" style="text-align:left;margin:14px 0"><div class="row"><span class="av" style="background:${D.user.color}">T</span><span class="tx"><b>${D.user.name}</b><small>${D.user.email}</small></span></div></div>
  <button class="btn k w" ${on('retryReconnect')}>Retry</button><button class="btn w" style="background:none;margin-top:4px" ${on('signOutNow')}>Sign out</button></div>` });
A.retryReconnect = async () => { toast('Reconnecting…'); await wait(900); D.org = 'sj'; enterApp(false); };

// ---------- onboarding questionnaire ----------
const OBQ = [
  { k: 'what', h: 'What do you keep track of?', s: 'Pick the closest. You can add more later.', multi: false, c: [['Products I sell', 'Stock, packaging, supplies', 'box'], ['Warehouse or stockroom', 'Shelves, bins, pallets', 'grid'], ['Parts, tools and equipment', 'Workshop, machine shop, garage', 'gear'], ['Engineering hardware', 'R&D, prototypes, labs', 'cube'], ['Robotics team', 'Parts bins and builds', 'spark'], ['Lab or classroom', 'Shared kits and supplies', 'people'], ['Home and personal', 'Your own things', 'heart']] },
  { k: 'who', h: 'Who will use FindEZ?', s: 'This sets up sharing.', c: [['Just me', 'Private by default', 'person'], ['A few of us', '2 to 5 people', 'people'], ['A team or class', '6 or more', 'people'], ['A company or organization', 'Several locations', 'globe']] },
  { k: 'where', h: 'Where is it tracked today?', s: 'We’ll start you from there.', c: [['A spreadsheet', 'Excel, CSV or Sheets', 'sheet'], ['Shopify', 'Bring your products in', 'cart'], ['Another app', 'Export a file from it', 'doc'], ['Nowhere yet', 'Snap a shelf to start', 'camera']] },
  { k: 'help', h: 'What should FindEZ help with most?', s: 'Pick any.', multi: true, c: [['Finding things fast', '', 'search'], ['Knowing what’s running low', '', 'warn'], ['Shared or borrowed items', '', 'out'], ['Avoiding duplicate buys', '', 'cart'], ['Just getting started', '', 'spark']] },
  { k: 'heard', h: 'How did you hear about FindEZ?', s: 'Thanks, this helps us.', pills: true, c: [['Instagram'], ['TikTok'], ['App Store'], ['Friend or teammate'], ['FIRST or robotics community'], ['Search'], ['Other']] }];
const OBA = {};
S.ob = p => { const q = OBQ[p.q], sel = OBA[q.k] || []; const has = sel.length > 0;
  return { title: '', top: `<button class="fb" ${on('pop')} aria-label="Back">${ic('back')}</button><div class="sp"></div><button class="fpill" ${on('obSkip', p.q)}>Skip</button>`,
    html: `<div class="obp" style="position:fixed;top:76px"><i style="width:${(p.q + 1) / (OBQ.length + 1) * 100}%"></i></div><h1 class="lt" style="margin-top:10px">${q.h}</h1><p class="lsub">${q.s}</p>
    ${q.pills ? `<div class="pills">${q.c.map(([t]) => `<button class="${sel.includes(t) ? 'on' : ''}" ${on('obPick', { q: p.q, t })}>${t}</button>`).join('')}</div>`
    : `<div class="obq">${q.c.map(([t, s, i], n) => `<button class="obc tap ${sel.includes(t) ? 'on' : ''} ${q.c.length % 2 && n === q.c.length - 1 ? 'wide' : ''}" ${on('obPick', { q: p.q, t })}><div class="ill">${ic(i, 'l')}</div><b>${t}</b>${s ? `<small>${s}</small>` : ''}<span class="tick">${ic('check', 'xs')}</span></button>`).join('')}</div>`}`,
    bottom: `<div style="position:absolute;left:16px;right:16px;bottom:34px;z-index:45"><button class="btn k w" ${has ? '' : 'disabled'} ${on('obNext', p.q)}>Continue</button></div>` }; };
A.obPick = ({ q, t }) => { const Q = OBQ[q]; let s = OBA[Q.k] || []; if (Q.multi || Q.pills && false) s = s.includes(t) ? s.filter(x => x !== t) : [...s, t]; else s = [t]; OBA[Q.k] = s; rerender(); if (!Q.multi) setTimeout(() => A.obNext(q), 420); };
A.obNext = q => { if (top_().name !== 'ob' || top_().p.q !== q) return; if (q + 1 < OBQ.length) push('ob', { q: q + 1 }); else push('account'); };
A.obSkip = q => { if (q + 1 < OBQ.length) push('ob', { q: q + 1 }); else push('account'); };
S.account = () => ({ title: 'Create account', html: `<div class="obp" style="position:fixed;top:76px"><i style="width:${OBQ.length / (OBQ.length + 1) * 100}%"></i></div><div style="text-align:center"><div class="o3 bin" style="width:170px;height:150px;margin:0 auto"></div><h1 class="lt">Save your setup</h1><p class="lsub">Create an account so your answers and inventory stay with you.</p></div>${authBtns('signup')}
  <p class="muted" style="text-align:center;font-size:12.5px;margin-top:14px">If you’re offline, your answers wait on this iPhone and sync later.</p>` });
S.allset = () => { const w = (OBA.where || [])[0] || 'Nowhere yet'; return { noBack: true, top: '', html: `<div style="height:588px;display:flex;flex-direction:column;align-items:center;text-align:center;padding-top:40px"><div class="o3 avatar anim" style="width:180px;height:180px"></div>
  <h1 class="lt anim" style="font-size:38px">You’re all set<span class="dot">.</span></h1><p class="muted anim" style="margin:8px 20px 0">FindEZ set up <b>My workshop</b> for you${w === 'A spreadsheet' ? ' and will start with your spreadsheet' : w === 'Shopify' ? ' and will start with your Shopify products' : ''}.</p>
  <div style="margin-top:auto;width:100%"><button class="btn k w" ${on('finishOb')}>Start talking to FindEZ</button></div></div>` }; };
A.finishOb = () => { D.org = 'ws'; afterAuth(true); };
SH.resume = () => ({ title: 'Pick up where you left off', html: `<div class="o3 sheets" style="width:120px;height:120px;margin:0 auto"></div><h2 style="text-align:center">You started a setup</h2><p class="s" style="text-align:center">From the sample workbench photo: 6 items, 1 follow-up question.</p>
  <div class="grp"><div class="row"><div class="thumb" style="${photo('p1')}"></div><span class="tx"><b>M3 socket head screws</b><small>About 40</small></span></div><div class="row"><div class="thumb" style="${photo('p2')}"></div><span class="tx"><b>Washers, mixed</b><small>About 120</small></span></div></div>
  <div style="display:grid;gap:8px;margin-top:14px"><button class="btn k w" ${on('resumeAdd')}>Add it to this account</button><button class="btn w" ${on('resumeRetry')}>Retry sync</button><button class="btn w" style="background:none" ${on('closeSheet')}>Skip</button></div>` });
A.resumeAdd = () => { closeSheet(); D.items.push({ id: uid(), name: 'Washers, mixed', qty: 120, loc: spacesOf()[0]?.id || 'fdb', cat: 'Fasteners', photos: [], docs: [], tags: [] }); toast('Setup added to ' + org().name); rerender(); };
A.resumeRetry = async () => { toast('Syncing…'); await wait(800); toast('Synced'); };
