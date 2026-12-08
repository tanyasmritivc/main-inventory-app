"use client";

import { useLayoutEffect } from "react";
import { ScrollMotion } from "@/components/marketing-dark/home-motion";

const clamp = (v:number) => Math.max(0, Math.min(1, v));
const mix = (a:number, b:number, t:number) => a + (b-a)*t;
function smooth(a:number,b:number,v:number) {
  const t=clamp((v-a)/(b-a));
  return t*t*(3-2*t);
}
const ease = (t:number) => t < .5 ? 4*t*t*t : 1-Math.pow(-2*t+2,3)/2;
const DW=1120, DH=700, PW=300, PH=620, overlayX=DW-220, overlayY=90;

function geometry(width:number,height:number,textHeight:number) {
  const mobile=width<=820, padding=Math.max(width*.04,16);
  const pairWidth=overlayX+PW, pairHeight=Math.max(DH,overlayY+PH);
  const available=width-2*padding;
  const initialScale=Math.min(1.02,available/pairWidth);
  const centerScale=Math.min(available/pairWidth,(height-110)/pairHeight);
  const start={s:initialScale,x:(width-pairWidth*initialScale)/2,y:textHeight+24};
  const center={s:centerScale,x:(width-pairWidth*centerScale)/2,y:76+(height-76-pairHeight*centerScale)/2};
  const gap=Math.max(48,width*.04);
  const ds=mobile?(width-32)/DW:Math.min((available-gap)/(DW+PW),(height-226)/DH);
  const ps=mobile?Math.max(.1,Math.min(.62,(height-84-DH*ds-150)/PH)):ds;
  const dx=mobile?16:(width-(DW+PW)*ds-gap)/2;
  const dy=mobile?84:84+(height-194-DH*ds)/2;
  const px=mobile?(width-PW*ps)/2:dx+DW*ds+gap;
  const py=mobile?dy+DH*ds+20:dy+(DH-PH)*ds/2;
  return {width,height,mobile,start,center,ds,ps,dx,dy,px,py,pairHeight};
}

export function LandingMotion() {
  useLayoutEffect(() => {
    const node=(id:string)=>document.getElementById(id)!;
    const stage=node("stg"), hero=node("pin"), text=node("htx"), desk=node("deskW"), phone=node("phW");
    const deskCaption=node("capD"), phoneCaption=node("capP"), figure=node("fig");
    const proof=node("proof"),rail=node("prail"),panel=node("fa");
    const nav=node("x-nav");
    const motion=matchMedia("(prefers-reduced-motion: reduce)");
    let g=geometry(stage.clientWidth,stage.clientHeight,text.offsetHeight);
    let frame=0, closed=false;
    function measure() {
      g=geometry(stage.clientWidth,stage.clientHeight,text.offsetHeight);
      deskCaption.style.cssText=`left:${g.dx}px;top:${g.dy+DH*g.ds+18}px;width:${Math.min(360,DW*g.ds*.5)}px`;
      phoneCaption.style.cssText=`left:${g.mobile?16:g.px}px;top:${g.py+PH*g.ps+(g.mobile?10:18)}px;width:${g.mobile?g.width-32:Math.max(240,PW*g.ps+40)}px`;
      figure.style.left=g.center.x+"px";
      figure.style.top=Math.min(g.height-28,g.center.y+g.pairHeight*g.center.s+10)+"px";
      draw();
    }
    function draw() {
      frame=0;
      nav.classList.toggle("sc",window.scrollY>10);
      const reduced=motion.matches;
      const progress=(section:HTMLElement) => {
        const rect=section.getBoundingClientRect();
        const p=clamp(-rect.top/Math.max(1,rect.height-g.height));
        return reduced ? Number(p>.5) : p;
      };
      const p=progress(hero), a=ease(smooth(0,.3,p)), b=ease(smooth(.42,.78,p));
      const s=mix(g.start.s,g.center.s,a), x=mix(g.start.x,g.center.x,a), y=mix(g.start.y,g.center.y,a);
      const place=(el:HTMLElement,x:number,y:number,s:number) => {
        el.style.transform=`translate(${x.toFixed(1)}px,${y.toFixed(1)}px) scale(${s.toFixed(4)})`;
      };
      place(desk,mix(x,g.dx,b),mix(y,g.dy,b),mix(s,g.ds,b));
      place(phone,mix(x+overlayX*s,g.px,b),mix(y+overlayY*s,g.py,b),mix(s,g.ps,b));
      const lift=smooth(0,.22,p), captions=smooth(.7,.88,p);
      text.style.opacity=String(1-lift);
      text.style.transform=`translateY(${-80*lift}px)`;
      text.style.filter=reduced || !lift ? "none" : `blur(${6*lift}px)`;
      text.inert=lift>=.99;
      deskCaption.style.opacity=String(g.mobile?0:captions);
      phoneCaption.style.opacity=String(captions);
      deskCaption.style.transform=phoneCaption.style.transform=`translateY(${14*(1-captions)}px)`;
      figure.style.opacity=String(smooth(.22,.32,p)*(1-smooth(.42,.5,p)));
      rail.style.transform=`translateX(${-Math.max(0,rail.scrollWidth-proof.clientWidth)*ease(progress(proof))}px)`;
      const reveal=clamp((g.height-panel.parentElement!.getBoundingClientRect().top)/(g.height*.7));
      panel.style.transform=`scale(${reduced?1:.9+.1*ease(reveal)})`;
      stage.dataset.sized="";
    }
    function schedule() { if(!frame && !closed) frame=requestAnimationFrame(draw); }
    function click(e:MouseEvent) {
      const link=e.target instanceof Element?e.target.closest("a"):null;
      if(!link)return;
      let cta=link.dataset.cta;
      if(link.closest("#x-nav")) {
        if(link.pathname==="/desktop")cta="nav_download";
        if(link.pathname==="/book-demo")cta="nav_demo";
      }
      if(cta) navigator.sendBeacon?.("/api/events",JSON.stringify({name:"hero_cta_click",props:{cta,scene:"Robotics"}}));
    }
    const observer=new ResizeObserver(measure);
    [stage,text,rail].forEach(el=>observer.observe(el));
    window.addEventListener("scroll",schedule,{passive:true});
    motion.addEventListener("change",schedule);
    document.addEventListener("click",click,true);
    measure();
    return () => {
      closed=true; observer.disconnect(); cancelAnimationFrame(frame);
      window.removeEventListener("scroll",schedule);motion.removeEventListener("change",schedule);
      document.removeEventListener("click",click,true);
    };
  },[]);
  return <ScrollMotion/>;
}
