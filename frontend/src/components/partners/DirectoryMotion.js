'use client';
import {useEffect} from 'react';
import {canvasFrames, clamp, highlightRows, reduced, reveal, visible} from './motion';

const root = () => document.getElementById('partners-directory');
const $ = id => root().querySelector('#' + id);

export function DirectoryReveals() {
  useEffect(() => {
    $('hero').classList.add('on');
    root().querySelectorAll('.way').forEach((card, index) => {
      card.style.transitionDelay = index * .1 + 's';
    });
    return reveal(root(), '.rv', .15);
  }, []);
  return null;
}

export function Filters() {
  useEffect(() => {
    const group = $('filters'), pill = $('pill'), empty = $('empty');
    const cards = [...root().querySelectorAll('article[data-t]')];
    const buttons = [...group.querySelectorAll('button')];
    const events = new AbortController();
    let timer, frame, active = buttons[0];
    function movePill() {
      pill.style.left = active.offsetLeft + 'px';
      pill.style.width = active.offsetWidth + 'px';
    }
    function apply(filter) {
      let count = 0;
      for (const card of cards) {
        const show = filter === 'all' || card.dataset.t === filter;
        card.classList.toggle('hide', !show);
        if (show) { count++; card.classList.add('on'); }
      }
      empty.classList.toggle('show', count === 0);
    }
    function select(button, animate) {
      clearTimeout(timer);
      cancelAnimationFrame(frame);
      active = button;
      for (const item of buttons) {
        item.classList.toggle('on', item === button);
        item.setAttribute('aria-selected', String(item === button));
      }
      movePill();
      if (!animate || reduced()) {
        apply(button.dataset.f);
        cards.forEach(card => card.classList.remove('fade'));
        return;
      }
      cards.forEach(card => card.classList.add('fade'));
      timer = setTimeout(() => {
        apply(button.dataset.f);
        frame = requestAnimationFrame(() => {
          frame = requestAnimationFrame(() => cards.forEach(card => card.classList.remove('fade')));
        });
      }, 260);
    }
    buttons.forEach(button => button.addEventListener('click', () => select(button, true), {signal: events.signal}));
    root().querySelectorAll('#wall a').forEach(link => link.addEventListener('click', () => {
      const card = cards.find(card => '#' + card.id === link.hash);
      if (card && (card.classList.contains('hide') || card.classList.contains('fade'))) select(buttons[0], false);
    }, {signal: events.signal}));
    buttons.forEach(button => button.setAttribute('aria-selected', String(button === active)));
    const size = new ResizeObserver(movePill);
    buttons.forEach(button => size.observe(button));
    movePill();
    return () => { size.disconnect(); events.abort(); clearTimeout(timer); cancelAnimationFrame(frame); };
  }, []);
  return null;
}

export function DirectoryInventory() {
  useEffect(() => highlightRows($('mlist'), '.mr'), []);
  return null;
}

export function TileMotion() {
  useEffect(() => {
    if (reduced()) return;
    const wall = $('wall'), tiles = [...wall.querySelectorAll('.wt')];
    tiles.forEach((tile, i) => tile.style.transitionDelay = '0s, 0s, '+(.3 + i * .08)+'s, '+(.3 + i * .08)+'s');
    if (!matchMedia('(pointer: fine)').matches) return;
    const events = new AbortController(), options = {signal: events.signal};
    wall.addEventListener('pointermove', event => tiles.forEach(tile => {
      const box = tile.getBoundingClientRect();
      const dx = event.clientX - box.left - box.width / 2;
      const dy = event.clientY - box.top - box.height / 2;
      const strength = Math.max(0, 1 - Math.hypot(dx, dy) / 260);
      tile.style.setProperty('--mx', dx * .14 * strength + 'px');
      tile.style.setProperty('--my', dy * .14 * strength + 'px');
    }), options);
    wall.addEventListener('pointerleave', () => tiles.forEach(tile => {
      tile.style.removeProperty('--mx'); tile.style.removeProperty('--my');
    }), options);
    root().querySelectorAll('.st').forEach(card => card.addEventListener('pointermove', event => {
      const box = card.getBoundingClientRect();
      card.style.setProperty('--sx', event.clientX - box.left + 'px');
      card.style.setProperty('--sy', event.clientY - box.top + 'px');
    }, options));
    return () => events.abort();
  }, []);
  return null;
}

export function StoryChat() {
  useEffect(() => {
    const chat = $('stream');
    const parts = [...chat.querySelectorAll('.mu, .dots3, .ma, .ins div')];
    if (reduced()) {
      parts.forEach(part => part.classList.add('in'));
      parts[1].classList.add('gone');
      return;
    }
    let timers = [];
    const pause = () => { timers.forEach(clearTimeout); timers = []; };
    const stop = visible(chat, shown => {
      pause();
      if (!shown) return;
      parts.forEach(part => part.classList.remove('in', 'gone'));
      [200,700,1700,2200,2620,3040].forEach((ms, i) => timers.push(setTimeout(() => {
        if (i === 2) parts[1].classList.add('gone');
        parts[i].classList.add('in');
      }, ms)));
    }, .5);
    return () => { stop(); pause(); };
  }, []);
  return null;
}

export function FormRipples() {
  useEffect(() => {
    const canvas = $('jdots'), g = canvas.getContext('2d');
    const start = performance.now(), still = reduced();
    let width, height;
    function resize() {
      width = canvas.clientWidth; height = canvas.clientHeight;
      const d = Math.min(1.5, devicePixelRatio || 1);
      canvas.width = width * d; canvas.height = height * d;
      g.setTransform(d, 0, 0, d, 0, 0);
    }
    function draw(now) {
      g.clearRect(0, 0, width, height);
      const t = still ? 0 : (now - start) / 1000;
      for (let y = 11; y < height; y += 22) for (let x = 11; x < width; x += 22) {
        const dist = Math.hypot(x - width * (width < 700 ? .5 : .78), (y - height * .45) * 1.2);
        const wave = Math.sin(dist * .035 - t * 1.6) * .5 + .5;
        const alpha = Math.max(0, 1 - dist / (width * .55)) * (.06 + .12 * wave);
        if (alpha < .01) continue;
        g.fillStyle = 'rgba(255,255,255,' + alpha + ')';
        const size = 1 + .6 * wave;
        g.fillRect(x - size / 2, y - size / 2, size, size);
      }
    }
    return canvasFrames($('join-card'), resize, draw);
  }, []);
  return null;
}

export function ScrollScenes() {
  useEffect(() => {
    const progress = $('prog'), mark = $('bgm'), still = reduced(), events = new AbortController();
    const windows = [...root().querySelectorAll('.st .mini')];
    const petals = [...mark.querySelectorAll('g[id^="bp"]')];
    let frame = 0;
    function paint() {
      frame = 0;
      progress.style.transform = 'scaleX(' + clamp(scrollY / Math.max(1, document.documentElement.scrollHeight - innerHeight)) + ')';
      if (still) return;
      const p = clamp(scrollY / (innerHeight * .9));
      if (mark.getBoundingClientRect().bottom > 0) {
        petals.forEach((petal,i) => petal.setAttribute('transform', 'translate(' + (i % 2 ? 1 : -1) * p * 14 + ' ' + (i < 2 ? -1 : 1) * p * 14 + ')'));
        mark.style.opacity = String(.07 * (1 - p * .6));
      }
      windows.forEach(mini => {
        const rect = mini.parentElement.getBoundingClientRect();
        if (rect.bottom > 0 && rect.top < innerHeight) mini.style.transform = 'translateY(' + ((rect.top + rect.height / 2 - innerHeight / 2) / innerHeight * -28) + 'px)';
      });
    }
    const queue = () => { if (!frame) frame = requestAnimationFrame(paint); };
    const options = {passive:true, signal:events.signal};
    window.addEventListener('scroll',queue,options);
    window.addEventListener('resize',queue,options);
    const size = new ResizeObserver(queue); size.observe(root());
    paint();
    return () => { events.abort(); size.disconnect(); cancelAnimationFrame(frame); };
  }, []);
  return null;
}

export function Momentum() {
  useEffect(() => {
    const events = new AbortController();
    const desktop = matchMedia('(pointer: fine)');
    let target = scrollY, current = scrollY, frame = 0;
    const enabled = () => desktop.matches && !reduced();
    function step() {
      current += (target - current) * .075;
      if (Math.abs(target - current) < .4 || !enabled()) {
        scrollTo(0, target); frame = 0; return;
      }
      scrollTo(0, current);
      frame = requestAnimationFrame(step);
    }
    function go(y) {
      target = clamp(y, 0, Math.max(0, document.documentElement.scrollHeight - innerHeight));
      if (!frame) { current = scrollY; frame = requestAnimationFrame(step); }
    }
    window.addEventListener('wheel', event => {
      if (!enabled() || event.ctrlKey || Math.abs(event.deltaX) > Math.abs(event.deltaY) || event.target.closest?.('textarea,select')) return;
      event.preventDefault();
      go((frame ? target : scrollY) + event.deltaY * (event.deltaMode === 1 ? 40 : event.deltaMode === 2 ? innerHeight : 1));
    }, {passive:false, signal:events.signal});
    window.addEventListener('keydown', event => {
      if (!enabled() || event.defaultPrevented || event.metaKey || event.ctrlKey || event.altKey || event.target.closest?.('input,textarea,select,[contenteditable="true"]')) return;
      if (event.key === ' ' && event.target.closest?.('button,a')) return;
      const delta = {ArrowDown:80, ArrowUp:-80, PageDown:innerHeight*.9, PageUp:-innerHeight*.9, ' ':event.shiftKey?-innerHeight*.9:innerHeight*.9}[event.key];
      if (delta) { event.preventDefault(); go((frame ? target : scrollY) + delta); }
      else if (event.key === 'Home' || event.key === 'End') {
        event.preventDefault(); go(event.key === 'Home' ? 0 : document.documentElement.scrollHeight);
      }
    }, {signal:events.signal});
    root().addEventListener('click', event => {
      const link = event.target.closest('a[href^="#"]');
      if (!link || event.defaultPrevented || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
      const section = document.getElementById(link.hash.slice(1));
      if (!section) return;
      event.preventDefault();
      const y = section.getBoundingClientRect().top + scrollY - 70;
      if (enabled()) go(y);
      else window.scrollTo({top:y,behavior:reduced()?'instant':'smooth'});
    }, {signal:events.signal});
    return () => { cancelAnimationFrame(frame); events.abort(); };
  }, []);
  return null;
}
