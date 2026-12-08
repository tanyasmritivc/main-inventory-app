import { audiences } from './solution-audiences';

// Server-rendered copy and sample questions from the supplied Solutions prototype.
export function SolutionsHero(){return (<section className={"s-hero"}><div className={"x-in"}>
<h1 className={"s-h1"}>{"Know what you have. Find it when you need it."}<span >{"Find stock, supplies and equipment across every place your team keeps them."}</span></h1>
<div className={"x-ctas"}><a className={"x-p lg brand-edge"} href={"/signup"}>{"Get Free Founders Access"}</a><a className={"x-p d lg"} href={"#sm"}>{"See how it works"}</a></div>
<div className={"s-ins"} id={"s-ins"}>
<div className={"s-tabs"} role={"tablist"} aria-label="Inventory examples">{audiences.map((a,i)=><button key={a.href} className={i===0?"s-tab on":"s-tab"} role="tab" aria-selected={i===0}>{a.name}</button>)}</div>
<div className={"s-body"}>
<div className={"s-chat"}><div className={"s-k"}>{"ASK"}</div><div className={"s-q"} id={"s-q"}>{audiences[0].q}</div>
<div className={"s-k"} style={{"marginTop": "26px"}}>{"RESOLVED PATH"}</div>
<div className={"s-path"}><div className={"s-pn"}><span className={"mono"}>{"SPACE"}</span><span id={"p0"}>{audiences[0].names[0]}</span></div><div className={"s-pn"}><span className={"mono"}>{"STORAGE"}</span><span id={"p1"}>{audiences[0].names[1]}</span></div><div className={"s-pn"}><span className={"mono"}>{"BIN"}</span><span id={"p2"}>{audiences[0].names[2]}</span></div><div className={"s-pn"}><span className={"mono"}>{"ITEM"}</span><span id={"p3"}>{audiences[0].names[3]}</span></div></div>
<div className={"s-a"} id={"s-a"}></div></div>
<div className={"s-gw"}><canvas id={"s-graph"} aria-hidden={"true"}></canvas></div>
</div>
<div className={"s-foot"}><span id={"s-stat"}>{"inventory map"}</span><span className={"s-fr"}><span >{"Sample data"}</span><a className={"s-more"} id={"s-more"} href={audiences[0].href}>{audiences[0].name}<svg width={"12"} height={"12"} viewBox={"0 0 24 24"} fill={"none"} stroke={"currentColor"} strokeWidth={"2.2"} strokeLinecap={"round"} strokeLinejoin={"round"}><path d={"M5 12h14M13 6l6 6-6 6"}></path></svg></a></span></div>
</div>
</div></section>);}
export function AudienceCards(){return <section className="x-sec"><div className="x-in">
  <h2 className="x-h2">Find your workflow.</h2>
  <div className="s-audience-grid">{audiences.map(a=><article className="s-audience-card" key={a.href}>
    <div className="who">{a.name}</div>
    <h3>{a.headline}</h3><p>{a.description}</p>
    <a className="go" href={a.href}>Explore {a.name.toLowerCase()}<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M5 12h14M13 6l6 6-6 6"/></svg></a>
  </article>)}</div>
  <nav className="s-niche" aria-label="More solutions"><a href="/solutions/makerspaces">Makerspaces →</a><a href="/solutions/engineering-labs">Engineering labs →</a></nav>
</div></section>;}
export function InventoryMorph(){return (<section className={"sm"} id={"sm"}><div className={"sm-st"}><canvas id={"smc"} aria-hidden={"true"}></canvas>
<div className={"sm-cp"}><h2 className={"x-h2"}>{"One inventory."}<span >{"Scroll to see it come together."}</span></h2>
<div className={"sm-ph"}><div className={"sm-r on"}><div className={"t"}>{"Bring what you already have"}</div><div className={"d"}>{"Import a supported spreadsheet. Column names stay as they are."}</div></div>
<div className={"sm-r"}><div className={"t"}>{"See it as places"}</div><div className={"d"}>{"Every row lands in the bin or Space where it’s kept."}</div></div>
<div className={"sm-r"}><div className={"t"}>{"Ask FindEZ"}</div><div className={"d"}>{"Answers come from what’s recorded, down to the bin."}</div></div></div></div>
</div></section>);}
export function SolutionsEnd(){return (<div className={"s-end"}></div>);}
