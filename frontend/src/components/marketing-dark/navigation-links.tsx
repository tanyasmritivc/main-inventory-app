'use client';

import Link from 'next/link';
import { useEffect, useId, useRef, useState, type ReactNode } from 'react';
import { ChevronDown } from 'lucide-react';

type GroupName = 'Solutions' | 'Resources';
type GroupProps = {
  name: GroupName;
  open: boolean;
  mobile: boolean;
  onOpen: () => void;
  onClose: () => void;
  children: ReactNode;
};

function LinkGroup({name,open,mobile,onOpen,onClose,children}:GroupProps) {
  const root=useRef<HTMLDivElement>(null);
  const trigger=useRef<HTMLButtonElement>(null);
  const panelId=useId();
  const hoverOpened=useRef(false);
  const split=name==='Solutions' && !mobile;

  useEffect(()=>{
    if(!open)return;
    const dismiss=(event:Event)=>{
      if(!root.current?.contains(event.target as Node))onClose();
    };
    document.addEventListener('pointerdown',dismiss);
    document.addEventListener('focusin',dismiss);
    return ()=>{
      document.removeEventListener('pointerdown',dismiss);
      document.removeEventListener('focusin',dismiss);
    };
  },[open,onClose]);

  return <div ref={root} className="x-nav-group"
    onPointerEnter={event=>{
      if(!mobile && event.pointerType==='mouse' && !open){hoverOpened.current=true;onOpen()}
    }}
    onPointerLeave={event=>{
      if(!mobile && event.pointerType==='mouse' && hoverOpened.current && !root.current?.matches(':has(:focus-visible)')){
        hoverOpened.current=false;onClose();
      }
    }}
    onKeyDown={event=>{
      if(open && event.key==='Escape'){
        event.preventDefault();event.stopPropagation();onClose();trigger.current?.focus();
      }
    }}>
    {split && <Link href="/solutions" className="x-group-label">Solutions</Link>}
    <button ref={trigger} type="button" className="x-ddb" aria-expanded={open} aria-controls={panelId}
      aria-label={split?'Solutions menu':undefined}
      onClick={()=>{
        if(open && !hoverOpened.current)onClose();else onOpen();
        hoverOpened.current=false;
      }}>
      {!split && name}<ChevronDown size={12} aria-hidden="true"/>
    </button>
    <div id={panelId} hidden={!open} className="x-group-panel">
      <div className="x-group-links" onClick={event=>{if((event.target as Element).closest('a'))onClose()}}>
        {children}
      </div>
    </div>
  </div>;
}

function MenuLink({href,label,description,current=false,newTab=false}:{
  href:string;label:string;description:string;current?:boolean;newTab?:boolean;
}){
  const descriptionId=useId();
  return <Link href={href} aria-label={label} aria-describedby={descriptionId} aria-current={current?'page':undefined}
    target={newTab?'_blank':undefined} rel={newTab?'noopener noreferrer':undefined}>
    <span>{label}</span><small id={descriptionId}>{description}</small>
  </Link>;
}

export function NavigationLinks({cadHref,currentPage,mobile=false}:{cadHref:string;currentPage?:string;mobile?:boolean}){
  const [group,setGroup]=useState<GroupName|null>(null);
  const foundersHint=useId();
  useEffect(()=>{
    const breakpoint=matchMedia('(min-width:981px)');
    const close=()=>setGroup(null);
    breakpoint.addEventListener('change',close);
    return ()=>breakpoint.removeEventListener('change',close);
  },[]);
  function groupProps(name:GroupName):Omit<GroupProps,'children'>{
    return {name,mobile,open:group===name,onOpen:()=>setGroup(name),
      onClose:()=>setGroup(active=>active===name?null:active)};
  }
  return <>
    <LinkGroup {...groupProps('Solutions')}>
      <MenuLink href="/solutions" label="All Solutions" description="See how teams track stock, tools, and parts." current={currentPage==='solutions'}/>
      <MenuLink href={cadHref} label="CAD Intelligence" description="Check a Fusion design against the parts you have."/>
    </LinkGroup>
    <div className="x-founders-link">
      <Link href="/founders" aria-describedby={foundersHint}>Founders Access</Link>
      <small id={foundersHint}>Explore early access to FindEZ.</small>
    </div>
    <LinkGroup {...groupProps('Resources')}>
      <MenuLink href="/docs/api" label="Developers" description="Connect your tools with the FindEZ API."/>
      <MenuLink href="/partners" label="Partners" description="Meet the teams building with FindEZ." current={currentPage==='partners'}/>
      <MenuLink href="https://discord.gg/sKRrWA5wbf" label="Discord" description="Join the FindEZ community chat." newTab={!mobile}/>
      <MenuLink href="https://www.instagram.com/findezai/" label="Instagram" description="Follow FindEZ updates on Instagram." newTab={!mobile}/>
    </LinkGroup>
  </>;
}
