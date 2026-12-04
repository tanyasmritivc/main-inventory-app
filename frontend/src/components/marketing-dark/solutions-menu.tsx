'use client';

import Link from 'next/link';
import { useEffect, useId, useRef, useState } from 'react';
import { audiences } from './solution-audiences';

export function SolutionsMenu({ current }: { current: boolean }) {
  const [open, setOpen] = useState(false);
  const root = useRef<HTMLDivElement>(null);
  const toggle = useRef<HTMLButtonElement>(null);
  const panelId = useId();

  useEffect(() => {
    if (!open) return;
    function dismiss(event: PointerEvent) {
      if (!root.current?.contains(event.target as Node)) setOpen(false);
    }
    document.addEventListener('pointerdown', dismiss);
    return () => document.removeEventListener('pointerdown', dismiss);
  }, [open]);

  return <div ref={root} className="x-solutions"
    onPointerEnter={event => { if (event.pointerType === 'mouse') setOpen(true); }}
    onPointerLeave={event => {
      if (event.pointerType === 'mouse' && !root.current?.contains(document.activeElement)) setOpen(false);
    }}
    onBlur={event => { if (!event.currentTarget.contains(event.relatedTarget)) setOpen(false); }}
    onKeyDown={event => {
      if (open && event.key === 'Escape') {
        event.preventDefault();
        toggle.current?.focus();
        setOpen(false);
      }
    }}>
    <Link href="/solutions" className={current ? 'here' : undefined}
      aria-current={current ? 'page' : undefined}>Solutions</Link>
    <button ref={toggle} className="x-ddb" type="button" aria-expanded={open}
      aria-controls={panelId} aria-label="Solutions submenu" onClick={() => setOpen(value => !value)}>
      <span>Solutions</span>
      <svg aria-hidden="true" width="10" height="10" viewBox="0 0 24 24" fill="none"
        stroke="currentColor" strokeWidth="2.4" strokeLinecap="round"><path d="m6 9 6 6 6-6"/></svg>
    </button>
    <div className="x-ddm" id={panelId} hidden={!open}>
      {audiences.map(({ name, href }) =>
        <Link key={href} href={href} onClick={() => setOpen(false)}>{name}</Link>)}
    </div>
  </div>;
}
