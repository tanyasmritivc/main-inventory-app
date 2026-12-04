'use client';
import { useEffect } from 'react';
import { canvasFrames, clamp, highlightRows, reduced, reveal, visible } from './motion';
const $ = id => document.querySelector('#partners #' + id);
export function HomeReveals() {
    useEffect(() => reveal(document.getElementById('partners'), '.ph-rv', .3), []);
    useEffect(() => {
        const heading = $('pt-h');
        const words = [...heading.querySelectorAll('.ph-wd')];
        const preference = matchMedia('(prefers-reduced-motion: reduce)');
        let frame = 0;
        function paint() {
            frame = 0;
            const top = heading.getBoundingClientRect().top;
            // Stagger the words across the scroll distance while overlapping their fades.
            const progress = clamp((innerHeight * .94 - top) / (innerHeight * .38));
            words.forEach((word, i) => {
                const start = .55 * i / (words.length - 1);
                const t = clamp((progress - start) / .45);
                const eased = t * t * (3 - 2 * t);
                word.style.setProperty('--word-reveal', eased.toFixed(4));
            });
        }
        function schedule() {
            if (!frame && !preference.matches) frame = requestAnimationFrame(paint);
        }
        const observer = new IntersectionObserver(([entry]) => {
            window.removeEventListener('scroll', schedule);
            if (entry.isIntersecting) window.addEventListener('scroll', schedule, {passive: true});
            schedule();
        }, {rootMargin: '100px 0px'});
        observer.observe(heading);
        window.addEventListener('resize', schedule);
        preference.addEventListener('change', schedule);
        if (!preference.matches) paint();
        return () => {
            observer.disconnect();
            window.removeEventListener('scroll', schedule);
            window.removeEventListener('resize', schedule);
            preference.removeEventListener('change', schedule);
            cancelAnimationFrame(frame);
            words.forEach(word => word.style.removeProperty('--word-reveal'));
        };
    }, []);
    return null;
}
export function HomeInventory() {
    useEffect(() => highlightRows($('mlist'), '.ph-mr'), []);
    return null;
}
export function Constellation() {
    useEffect(() => {
        const RM = reduced();
        const sky = $('sky'), cv = $('lines'), g = cv.getContext('2d'), core = $('core');
        const fls = ['fS', 'fC', 'fA', 'fO1', 'fO2'].map(id => $(id));
        const petals = ['p1', 'p2', 'p3', 'p4'].map(id => $(id)), dirs = [[-1, -1], [1, -1], [-1, 1], [1, 1]];
        let W = 0, H = 0, Ps = 0;
        function place() {
            const d = Math.min(2, devicePixelRatio || 1);
            W = sky.clientWidth;
            H = sky.clientHeight;
            cv.width = W * d;
            cv.height = H * d;
            g.setTransform(d, 0, 0, d, 0, 0);
            const m = W < 700;
            fls.forEach(f => { const v = f.dataset[m ? 'm' : 'p']; f.hidden = v === 'hide'; if (f.hidden)
                return; const [x, y] = v.split(',').map(Number); f.style.left = x + '%'; f.style.top = y + '%'; });
            const R = Math.min(W, H);
            $('r1').style.width = $('r1').style.height = R * .52 + 'px';
            $('r2').style.width = $('r2').style.height = R * .86 + 'px';
        }
        function prog() { const r = sky.getBoundingClientRect(), vh = innerHeight; return clamp((vh - r.top) / (vh * .55 + r.height * .3)); }
        function frame(now) {
            const t = now / 1000;
            Ps = RM ? 1 : Ps + (prog() - Ps) * .08;
            const s = sky.getBoundingClientRect(), cx = W / 2, cy = H / 2;
            core.classList.toggle('on', Ps > .05);
            g.clearRect(0, 0, W, H);
            let all = true;
            fls.forEach((f, i) => {
                if (f.hidden)
                    return;
                const p = clamp((Ps - .12 - i * .1) / .3);
                f.classList.toggle('on', p > .05);
                if (p < .98)
                    all = false;
                if (p < .01)
                    return;
                const b = f.querySelector('.ph-tile').getBoundingClientRect(), fx = b.left - s.left + b.width / 2, fy = b.top - s.top + b.height / 2;
                const dx = cx - fx, dy = cy - fy, L = Math.hypot(dx, dy), ux = dx / L, uy = dy / L;
                const a = { x: fx + ux * (b.width / 2 + 8), y: fy + uy * (b.width / 2 + 8) }, e = { x: cx - ux * 74, y: cy - uy * 74 };
                const ex = a.x + (e.x - a.x) * p, ey = a.y + (e.y - a.y) * p, open = f.classList.contains('open');
                g.beginPath();
                g.moveTo(a.x, a.y);
                g.lineTo(ex, ey);
                g.setLineDash(open ? [3, 5] : []);
                g.strokeStyle = open ? 'rgba(161,161,166,.22)' : 'rgba(245,245,246,.22)';
                g.lineWidth = 1.1;
                g.stroke();
                g.setLineDash([]);
                if (p > .98 && !open && !RM)
                    for (let j = 0; j < 4; j++) {
                        const u = ((t * (.18 + i * .03)) + j / 4) % 1, q = { x: a.x + (e.x - a.x) * u, y: a.y + (e.y - a.y) * u }, al = Math.sin(u * Math.PI);
                        g.beginPath();
                        g.arc(q.x, q.y, 2, 0, 7);
                        g.fillStyle = `rgba(245,245,246,${.85 * al})`;
                        g.fill();
                        g.beginPath();
                        g.arc(q.x, q.y, 6.5, 0, 7);
                        g.fillStyle = `rgba(245,245,246,${.07 * al})`;
                        g.fill();
                    }
            });
            const br = RM ? 0 : (all ? (Math.sin(t * 1.4) * .5 + .5) * 3.2 : (1 - clamp(Ps / .2)) * 10);
            petals.forEach((p, i) => p.setAttribute('transform', `translate(${dirs[i][0] * br} ${dirs[i][1] * br})`));
        }
        return canvasFrames(sky, place, frame);
    }, []);
    return null;
}
export function SpreadsheetDemo() {
    useEffect(() => {
        const RM = reduced();
        let frame = 0;
        function pause() {
            clearTimeout(timer);
            timers.forEach(clearTimeout);
            timers = [];
            cancelAnimationFrame(frame);
        }
        const scenes = [$('s0'), $('s1'), $('s2')], stBtns = [...document.querySelectorAll('#partners .ph-st')], titles = ['fasteners.xlsx', 'Importing', 'Ask FindEZ'];
        const Q = 'Where are my M4 screws?';
        let step = 0, timer = null, running = false, timers = [];
        const later = (fn, ms) => timers.push(setTimeout(fn, ms));
        function show(i) {
            pause();
            step = i;
            scenes.forEach((s, j) => s.classList.toggle('on', j === i));
            stBtns.forEach((b, j) => { b.classList.toggle('on', j === i); b.setAttribute('aria-selected', j === i); });
            $('dttl').textContent = titles[i];
            if (i === 1) {
                const c = $('cnt');
                const t0 = performance.now();
                const tk = n => { const p = RM ? 1 : clamp((n - t0) / 1600); c.textContent = Math.round(300 * (1 - Math.pow(1 - p, 3))) + ' items'; if (p < 1 && step === 1)
                    frame = requestAnimationFrame(tk); };
                frame = requestAnimationFrame(tk);
            }
            if (i === 2) {
                const q = $('q'), ans = $('ans'), ins = [...ans.querySelectorAll('.ph-ins div')];
                ans.hidden = true;
                ins.forEach(d => d.classList.remove('on'));
                q.textContent = '';
                q.classList.add('typed');
                if (RM) {
                    q.textContent = Q;
                    q.classList.remove('typed');
                    ans.hidden = false;
                    ins.forEach(d => d.classList.add('on'));
                    return;
                }
                [...Q].forEach((ch, n) => later(() => { q.textContent += ch; }, 300 + n * 45));
                const tq = 300 + Q.length * 45 + 400;
                later(() => { q.classList.remove('typed'); ans.hidden = false; }, tq);
                ins.forEach((d, n) => later(() => d.classList.add('on'), tq + 600 + n * 450));
            }
        }
        const dur = [3400, 2600, 7200];
        function loop() { clearTimeout(timer); if (!running || RM)
            return; timer = setTimeout(() => { show((step + 1) % 3); loop(); }, dur[step]); }
        const events = new AbortController();
        stBtns.forEach((button, i) => button.addEventListener('click', () => {
            show(i);
            loop();
        }, { signal: events.signal }));
        const stop = visible($('demo'), shown => {
            running = shown;
            if (shown) {
                show(RM ? 2 : step);
                loop();
            }
            else
                pause();
        }, .4);
        if (RM)
            show(2);
        return () => { events.abort(); stop(); pause(); };
    }, []);
    return null;
}
