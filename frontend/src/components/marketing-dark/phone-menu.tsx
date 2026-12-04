'use client';

import Link from 'next/link';
import { useEffect, useRef } from 'react';
import { audiences } from './solution-audiences';

export function PhoneMenu({ cadHref }: { cadHref: string }) {
  const menu = useRef<HTMLDetailsElement>(null);
  const trigger = useRef<HTMLElement>(null);

  useEffect(() => {
    const desktop = window.matchMedia('(min-width: 981px)');
    const close = () => menu.current?.removeAttribute('open');
    const onPointer = (event: PointerEvent) => {
      if (!menu.current?.contains(event.target as Node)) close();
    };
    document.addEventListener('pointerdown', onPointer);
    desktop.addEventListener('change', close);
    return () => {
      document.removeEventListener('pointerdown', onPointer);
      desktop.removeEventListener('change', close);
    };
  }, []);

  return <details ref={menu} className="x-phone-menu"
    onBlur={event => {
      if (event.relatedTarget && !event.currentTarget.contains(event.relatedTarget)) event.currentTarget.open = false;
    }}
    onKeyDown={event => {
      if (event.key === 'Escape' && event.currentTarget.open) {
        event.preventDefault();
        event.currentTarget.open = false;
        trigger.current?.focus();
      }
    }}>
    <summary ref={trigger} aria-label="Navigation menu"><span aria-hidden="true" /></summary>
    <nav aria-label="Mobile navigation" onClick={event => {
      if ((event.target as Element).closest('a') && menu.current) menu.current.open = false;
    }}>
      <Link href="/solutions">Solutions</Link>
      <div className="x-phone-audiences">
        {audiences.map(({ href, name }) => <Link key={href} href={href}>{name}</Link>)}
      </div>
      <Link href={cadHref}>CAD Intelligence</Link>
      <Link href="/founders">Founders Access</Link>
      <Link href="/docs/api">Developers</Link>
      <Link href="/partners">Partners</Link>
      <Link href="/desktop">Download</Link>
      <Link href="/book-demo">Get a Demo</Link>
      <Link href="https://discord.gg/sKRrWA5wbf">Discord</Link>
      <Link href="https://www.instagram.com/findezai/">Instagram</Link>
    </nav>
  </details>;
}
