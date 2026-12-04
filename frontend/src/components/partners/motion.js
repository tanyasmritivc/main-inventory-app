export const reduced = () => window.matchMedia('(prefers-reduced-motion: reduce)').matches;
export const clamp = (value, min = 0, max = 1) => Math.min(max, Math.max(min, value));

export function visible(element, update, threshold = 0) {
  const observer = new IntersectionObserver(([entry]) => {
    update(entry.isIntersecting && entry.intersectionRatio >= threshold);
  }, { threshold });
  observer.observe(element);
  return () => observer.disconnect();
}

export function reveal(root, selector, threshold) {
  const elements = root.querySelectorAll(selector);
  if (reduced()) {
    elements.forEach(el => el.classList.add('on'));
    return;
  }
  const observer = new IntersectionObserver(entries => {
    for (const entry of entries) {
      if (!entry.isIntersecting) continue;
      entry.target.classList.add('on');
      observer.unobserve(entry.target);
    }
  }, {threshold});
  elements.forEach(el => observer.observe(el));
  return () => observer.disconnect();
}

export function highlightRows(list, selector) {
  const rows = [...list.querySelectorAll(selector)];
  let index = 0, timer;
  rows[index].classList.add('hl');
  if (reduced()) return;
  const stop = visible(list, shown => {
    clearInterval(timer);
    if (shown) timer = setInterval(() => {
      rows[index].classList.remove('hl');
      index = (index + 1) % rows.length;
      rows[index].classList.add('hl');
    }, 2200);
  });
  return () => { stop(); clearInterval(timer); };
}

// Resize and paint immediately on entry. Keep a single frame pending and
// suspend the loop while the surface is outside the viewport.
export function canvasFrames(element, resize, paint) {
  let frame = 0, shown = false;
  const still = reduced();
  function draw(time) {
    frame = 0;
    if (!shown) return;
    paint(time);
    if (!still) frame = requestAnimationFrame(draw);
  }
  function invalidate() {
    if (shown && !frame) frame = requestAnimationFrame(draw);
  }
  const observer = new ResizeObserver(() => { resize(); invalidate(); });
  observer.observe(element);
  const stop = visible(element, value => {
    shown = value;
    if (shown) { resize(); invalidate(); }
    else { cancelAnimationFrame(frame); frame = 0; }
  });
  return () => { stop(); observer.disconnect(); cancelAnimationFrame(frame); };
}
