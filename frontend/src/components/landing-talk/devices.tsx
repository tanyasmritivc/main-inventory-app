"use client";

import { Fragment, useEffect, useState } from "react";
import Image from "next/image";

const messages = [
  ["Add 200 M3 nuts to Parts.", "Added 200 M3 nuts to Parts."],
  ["We used 8 traction wheels on today's build.", "Done. Traction wheels are down to 16."],
  ["Move the GT2 pulleys to Assembly.", "Moved 38 GT2 timing pulleys to Assembly."],
  ["Can we build 10 more Courier units this week?", "Not yet. You're short on 2 parts."],
];
const pauses = [2600, 2840, 2700, 6120];
const typingDelay = 34;
let duration = 900;
const beats = messages.map(([question], i) => {
  const start = duration;
  const typing = start + (i >= 2 ? 380 : 0);
  const send = typing + question.length * typingDelay + 300;
  const reply = send + 750;
  duration = reply + pauses[i];
  return {start, typing, send, reply, end: duration};
});

// One clock drives both devices. Park its elapsed time when the stage leaves view.
function useDemoTime() {
  const [time, setTime] = useState(0);
  useEffect(() => {
    const stage = document.getElementById("pin")!;
    const motion = matchMedia("(prefers-reduced-motion: reduce)");
    let visible = false, elapsed = 0, since = 0, timer = 0;
    function tick() {
      const t = (elapsed + performance.now() - since) % duration;
      setTime(t);
      const beat = beats.find(b => t < b.end)!;
      const milestones = [beat.start, beat.typing, beat.send, beat.reply, beat.end];
      const next = milestones.find(n => n > t) ?? duration;
      const animating = (t >= beat.typing && t < beat.send) || (t >= beat.reply && t < beat.reply + 500);
      timer = window.setTimeout(tick, Math.max(1, Math.min(next - t, animating ? typingDelay : 1000)));
    }
    function sync() {
      if (since) elapsed += performance.now() - since;
      since = 0;
      clearTimeout(timer);
      if (motion.matches) { setTime(beats[0].reply); return; }
      if (visible && !document.hidden) { since = performance.now(); tick(); }
    }
    const observer = new IntersectionObserver(([entry]) => { visible = entry.isIntersecting; sync(); });
    observer.observe(stage);
    document.addEventListener("visibilitychange", sync);
    motion.addEventListener("change", sync);
    return () => {
      observer.disconnect(); clearTimeout(timer);
      document.removeEventListener("visibilitychange", sync);
      motion.removeEventListener("change", sync);
    };
  }, []);
  return time;
}

const rows = [
  ["tw","Traction wheels","traction-wheels","Parts","24"],
  ["gt2","GT2 timing pulleys","gt2-pulleys","Parts","38"],
  ["gb","Gearbox plates","gearbox-plates","Parts","12"],
  ["m4","M4 socket head screws","m4-screws","Parts","640"],
  ["m5","M5 washers","m5-washers","Parts","1,200"],
  ["g60","60T gear","60t-gear","Parts","18"],
  ["cu","Courier unit v2","","Finished units","6"],
  ["cnc","CNC mill 2","","Machines","1"],
];
type Inventory = {stage:number; added:boolean; edited:boolean; moved:boolean; reorder:boolean; highlight:boolean; wheels:number};
function InventoryRows({stage, added, edited, moved, reorder, highlight, wheels}:Inventory) {
  const list = added ? [["m3","M3 nuts","","Parts","200"], ...rows] : rows;
  return <div id="rows">{list.map(([id, name, photo, space, quantity]) => {
    const active = highlight && [["m3"],["tw"],["gt2"],["tw","gb","m4"]][stage].includes(id);
    let status = id === "cnc" ? "Due Dec 12" : "In stock";
    if (id === "tw" && edited) status = "Running low";
    if (reorder) status = ({tw:"Short 24",gb:"Short 8",m4:"Ready"} as Record<string,string>)[id] ?? status;
    const amber = status !== "In stock" && status !== "Ready";
    return <div className={["tr", active && "hl", id==="m3" && "enter"].filter(Boolean).join(" ")} key={id} data-id={id}>
      <span className="nm">{photo ? <Image src={'/landing-talk/part-'+photo+'.jpg'} width={34} height={34} unoptimized alt="" /> : <i>◻︎</i>}
        <span>{name}{id==="m3" && <em className="tag">Added from chat</em>}</span></span>
      <span className="sp">{id==="gt2" && moved ? "Assembly" : space}</span>
      <span className="q">{id==="tw" ? wheels : quantity}</span><span className={amber ? "chip a" : "chip"}>{status}</span>
    </div>;
  })}</div>;
}

const check = [
  ["Traction wheels","16 of 40","Short 24"],
  ["Gearbox plates","12 of 20","Short 8"],
  ["M4 socket head screws","640 of 320","Ready"],
];
function Reply({index}:{index:number}) {
  const details = index === 3 ? check : index === 1 ? [["Traction wheels","24 to 16","Running low"]] : [];
  return <div className="ac"><p>{messages[index][1]}</p>{details.map(([label, count, status],i) =>
    <div className="r in" key={label} style={{animationDelay:i*.12+"s"}}><span>{label}<small>{count}</small></span><span className={status==="Ready" ? "chip" : "chip a"}>{status}</span></div>
  )}{index === 3 && <div className="go in">Add 2 to reorder list</div>}</div>;
}
function Chat({beat,sent,answered,trimming}:{beat:number;sent:boolean;answered:boolean;trimming:boolean}) {
  const first = Math.max(0,beat - (trimming ? 2 : 1));
  return <div id="chat" className={"chat"+(trimming ? " trimming" : "")}>{messages.map(([question], i) =>
    i >= first && (i < beat || (i===beat && sent)) && <Fragment key={question}>
      <div className="ub">{question}</div>{i < beat || answered ? <Reply index={i}/> : <div className="think"/>}
    </Fragment>
  )}</div>;
}

export function Devices() {
  const time = useDemoTime();
  const beat = beats.findIndex(b=>time < b.end);
  const {start,typing,send,reply} = beats[beat];
  const sent = time >= send, answered = time >= reply;
  const stage = answered ? beat : beat-1;
  const typed = time >= typing && !sent ? messages[beat][0].slice(0,1+Math.floor((time-typing)/typingDelay)) : "";
  const added = stage>=0, edited = stage>=1, moved = stage>=2, reorder = stage>=3;
  const highlight = answered;
  const wheels = edited ? 24-Math.round(8*Math.min(1,(time-beats[1].reply)/400)) : 24;
  const trimming = beat>=2 && time>=start && time<typing;
  return <>
<div className="dev" aria-hidden="true" inert id="deskW"><div id="desk">
  <div className="chrome"><i></i><i></i><i></i><span className="url">app.findez.ai</span></div>
  <div className="app">
   <aside className="side"><div className="ws"><i>H</i>Halcyon Robotics</div>
    <div className="nv"><span>Ask</span></div><div className="nv on"><span>Inventory</span><em>{added ? 143 : 142}</em></div><div className="nv"><span>Reorder list</span><i className={reorder ? "bd on" : "bd"} id="bd">2</i></div><div className="nv"><span>CAD Intelligence</span></div>
    <small>Spaces</small><div className="nv"><span>Parts</span><em>96</em></div><div className="nv"><span>Assembly</span><em>5</em></div><div className="nv"><span>Finished units</span><em>6</em></div><div className="nv"><span>Tools</span><em>31</em></div><div className="nv"><span>Machines</span><em>4</em></div></aside>
   <div className="main"><div className="tb"><h4>Inventory</h4><span className="srch">Ask or tell FindEZ anything</span><span className="bt">Import</span><span className="bt k">Snap a shelf</span></div>
    <div className="stats"><div className="stat"><b id="sTot">{added ? 143 : 142}</b><span>Items</span></div><div className="stat"><b>5</b><span>Spaces</span></div><div className="stat a"><b id="sLow">{reorder ? 5 : edited ? 4 : 3}</b><span>Running low</span></div><div className="stat"><b>1</b><span>Service due</span></div></div>
    <div className="tbl"><div className="th"><span>Item</span><span>Space</span><span>On hand</span><span>Status</span></div><InventoryRows {...{stage, added, edited, moved, reorder, highlight, wheels}} /></div></div>
  </div></div></div>

 <div className="dev" aria-hidden="true" inert id="phW"><div id="ph"><div className="scr"><span className="isl"></span>
  <div className="sb"><span>9:41</span><span>100%</span></div>
  <div className="ph-h"><span className="pill"><i>H</i>Halcyon Robotics</span><b>Ask</b></div>
  <Chat {...{beat, sent, answered, trimming}} />
  <div className="cmp"><span className="cm"><svg><use href="#cam"/></svg></span><span className={typed ? "t ty" : "t"} id="ty">{typed || "Tell FindEZ anything"}{typed && <i className="cur" />}</span><span className="sd"><svg><use href="#up"/></svg></span></div>
  <div className="tabs"><span className="on">Ask</span><span>Add</span><span>Spaces</span></div>
 </div></div></div>  </>; }
