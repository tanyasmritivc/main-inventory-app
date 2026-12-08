'use client';

import { NavigationLinks } from './navigation-links';
import Link from 'next/link';
import { useEffect, useRef } from 'react';

export function PhoneMenu({ cadHref, currentPage }: { cadHref: string; currentPage?:string }) {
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
      <NavigationLinks cadHref={cadHref} currentPage={currentPage} mobile/>
      <Link href="/desktop">Download</Link>
      <Link href="/book-demo">Get a Demo</Link>
    </nav>
  </details>;
}
