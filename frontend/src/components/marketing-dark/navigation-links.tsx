'use client';

import Link from 'next/link';
import { useEffect, useRef, type ReactNode } from 'react';
import { ChevronDown } from 'lucide-react';

function LinkGroup({label,children}:{label:string;children:ReactNode}) {
  const group=useRef<HTMLDetailsElement>(null);
  useEffect(()=>{
    const node=group.current;
    if(!node)return;
    const closeOutside=(event:PointerEvent)=>{
      if(node.open && !node.contains(event.target as Node))node.open=false;
    };
    const breakpoint=matchMedia('(min-width:981px)');
    const close=()=>{node.open=false};
    document.addEventListener('pointerdown',closeOutside);
    breakpoint.addEventListener('change',close);
    return ()=>{
      document.removeEventListener('pointerdown',closeOutside);
      breakpoint.removeEventListener('change',close);
    };
  },[]);
  return <details ref={group} className="x-nav-group" onBlur={event=>{
    if(!event.currentTarget.contains(event.relatedTarget))event.currentTarget.open=false;
  }} onKeyDown={event=>{
    if(event.key==='Escape' && event.currentTarget.open){
      event.stopPropagation();
      event.currentTarget.open=false;
      event.currentTarget.querySelector('summary')?.focus();
    }
  }}>
    <summary className="x-ddb">{label}<ChevronDown size={12} aria-hidden="true"/></summary>
    <div className="x-group-links" onClick={event=>{
      if((event.target as Element).closest('a') && group.current)group.current.open=false;
    }}>{children}</div>
  </details>;
}

export function NavigationLinks({cadHref,currentPage,mobile=false}:{cadHref:string;currentPage?:string;mobile?:boolean}){
  const external=mobile?undefined:'_blank';
  return <>
    <LinkGroup label="Solutions">
      <Link href="/solutions" aria-current={currentPage==='solutions'?'page':undefined}>All Solutions</Link>
      <Link href={cadHref}>CAD Intelligence</Link>
    </LinkGroup>
    <Link href="/founders">Founders Access</Link>
    <LinkGroup label="Resources">
      <Link href="/docs/api">Developers</Link>
      <Link href="/partners" aria-current={currentPage==='partners'?'page':undefined}>Partners</Link>
      <Link href="https://discord.gg/sKRrWA5wbf" target={external} rel="noopener">Discord</Link>
      <Link href="https://www.instagram.com/findezai/" target={external} rel="noopener">Instagram</Link>
    </LinkGroup>
  </>;
}
