// Shared with the offline Flutter editor in mobile/assets/labels/label-design.js.
// Layout coordinates are fractions of the canvas. Font and QR sizes use a 400-unit width.
const names = {qr:"QR code", name:"Name", part:"Part number", space:"Space", quantity:"Quantity", category:"Category", barcode:"Barcode", text:"Custom text"};
const clamp = (v,min,max) => Math.max(min,Math.min(max,v));
const escape = value => String(value ?? "").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const startLayout = () => ({height:200,fields:[
  {kind:"qr",x:.03,y:.18,size:126,text:""},
  {kind:"name",x:.39,y:.06,size:23,text:""},
  {kind:"space",x:.39,y:.84,size:16,text:""}
]});
function validLayout(layout) {
  return layout && [200,400,600].includes(layout.height) && Array.isArray(layout.fields) && layout.fields.length>0 && layout.fields.length<=32 &&
    layout.fields.every(f=>f && Object.hasOwn(names,f.kind) && [f.x,f.y].every(n=>Number.isFinite(n)&&n>=0&&n<=1) &&
      Number.isFinite(f.size)&&f.size>=8&&f.size<=180 && typeof f.text==="string"&&f.text.length<=200);
}
const graphemes = typeof Intl.Segmenter === "function" ? new Intl.Segmenter(undefined,{granularity:"grapheme"}) : null;
function wrapLines(value, width, measure) {
  const lines=[];
  for(const paragraph of value.split(/\r\n?|\n/)){
    let line="";
    for(const word of paragraph.match(/\S+/gu)??[]){
      const next=line ? line+" "+word : word;
      if(measure(next)<=width){line=next;continue;}
      if(line)lines.push(line);
      line=word;
      if(measure(word)<=width)continue;
      line="";
      const parts=graphemes ? Array.from(graphemes.segment(word),p=>p.segment) : Array.from(word);
      for(const part of parts){
        if(line && measure(line+part)>width){lines.push(line);line="";}
        line+=part;
      }
    }
    lines.push(line);
  }
  return lines;
}
function fieldBox(field, height, values, ctx) {
  const qr=field.kind==="qr";
  const size=Math.min(field.size,qr?height:height/1.25);
  const fixedWidth=Number.isFinite(field.width) ? clamp(field.width,20,400) : null;
  const x=clamp(field.x*400,0,400-(qr?size:fixedWidth??20));
  const lineHeight=size*1.25;
  const y=clamp(field.y*height,0,height-(qr?size:lineHeight));
  if(qr)return {x,y,width:size,height:size};
  if(ctx)ctx.font=(field.bold?"bold ":"")+size+"px Arial";
  const measure=text=>ctx?ctx.measureText(text).width:Array.from(text).length*size*.6;
  const available=fixedWidth??(400-x);
  const value=String(field.kind==="text"?field.text:values[field.kind]??"");
  const lines=wrapLines(value,available,measure);
  const widest=lines.reduce((max,line)=>Math.max(max,measure(line)),0);
  const width=fixedWidth??Math.min(available,Math.max(20,widest));
  const naturalHeight=lines.length*lineHeight;
  return {x,y,width,height:Math.min(height-y,naturalHeight),font:size,lineHeight,lines,
    overflow:y+(lines.length-1)*lineHeight+size>height+.01||widest>available+.01};
}
function measureContext() {
  return typeof CanvasRenderingContext2D === "undefined" ? null : document.createElement("canvas").getContext("2d");
}
function renderDesign(layout,values,qr,selected=-1,canvasHeight=layout.height) {
  const editing=Array.isArray(selected) || selected>=0;
  if (!(editing && layout.fields.length===0) && !validLayout(layout)) throw new Error("Invalid label layout");
  const selection=new Set(Array.isArray(selected)?selected:[selected]);
  const ctx=measureContext();
  const fields=layout.fields.map((f,index)=>{
    const b=fieldBox(f,canvasHeight,values,ctx);
    const art=f.kind==="qr"?'<svg width="'+b.width+'" height="'+b.width+'" viewBox="'+qr.viewBox+'">'+qr.body+'</svg>':
      '<text x="0" y="'+b.font+'" font-family="Arial, sans-serif" font-size="'+b.font+'" font-weight="'+(f.bold?'bold':'normal')+'" fill="#111">'+b.lines.map((line,i)=>'<tspan x="0" y="'+(b.font+i*b.lineHeight)+'">'+escape(line)+'</tspan>').join("")+'</text>';
    const selectedField=editing && selection.has(index);
    const outline=editing?'<rect width="'+b.width+'" height="'+b.height+'" fill="transparent" stroke="'+(selectedField?'#2876cc':'none')+'" vector-effect="non-scaling-stroke"/>':'';
    const handles=selectedField && selection.size===1 && !f.locked ? ["nw","ne","sw","se"].map(corner=>{
      const cx=corner.endsWith("e")?b.width:0, cy=corner.startsWith("s")?b.height:0;
      return '<g data-corner="'+corner+'" style="cursor:'+corner+'-resize"><circle cx="'+cx+'" cy="'+cy+'" r="9" fill="transparent"/><circle cx="'+cx+'" cy="'+cy+'" r="3.5" fill="white" stroke="#2876cc"/></g>';
    }).join(""):"";
    const widthHandle=selectedField && selection.size===1 && !f.locked && f.kind!=="qr"
      ? '<g data-corner="width" style="cursor:ew-resize"><circle cx="'+b.width+'" cy="'+b.height/2+'" r="10" fill="transparent"/><rect x="'+(b.width-2.5)+'" y="'+(b.height/2-5)+'" width="5" height="10" rx="2" fill="white" stroke="#2876cc"/></g>' : "";
    return '<g '+(editing&&b.overflow?'data-overflow="true" ':'')+'transform="translate('+b.x+' '+b.y+')" data-field="'+index+'">'+art+outline+handles+widthHandle+'</g>';
  });
  return '<svg xmlns="http://www.w3.org/2000/svg" width="400" height="'+canvasHeight+'" viewBox="0 0 400 '+canvasHeight+'" role="img" aria-label="Label preview"><rect width="100%" height="100%" fill="white"/><svg width="400" height="'+canvasHeight+'" overflow="hidden">'+fields.join("")+'</svg></svg>';
}
function createDesigner(host, initial, perform) {
  const root=host.attachShadow({mode:"open"});
  root.innerHTML=`<style>
  :host{display:block;container-type:inline-size;color:inherit;font:14px/1.45 system-ui,sans-serif;color-scheme:inherit;--line:color-mix(in srgb,currentColor 17%,transparent);--soft:color-mix(in srgb,CanvasText 5%,Canvas)}
  *,*:before,*:after{box-sizing:border-box}label{display:grid;min-width:0;gap:4px;font-size:12px}
  textarea,input,select,button{font:inherit;font-size:14px;min-width:0;min-height:36px;border:1px solid var(--line);border-radius:7px;background:Canvas;color:CanvasText;padding:6px 9px}
  textarea,select,input{width:100%}textarea{resize:vertical}button{cursor:pointer;white-space:normal}button:disabled{opacity:.45;cursor:default}
  :focus-visible{outline:2px solid Highlight;outline-offset:2px}
  .row,.library,.footer{display:flex;align-items:end;gap:8px;flex-wrap:wrap}.grow{flex:1 1 120px}
  .library{margin-bottom:14px}.workspace{display:grid;grid-template-columns:minmax(0,1.15fr) minmax(0,1fr);gap:16px;align-items:start}
  .board{background:var(--soft);border:1px solid var(--line);border-radius:10px;padding:12px;min-width:0}
  .board-head{display:flex;align-items:center;justify-content:space-between;gap:8px}.board-head label{display:flex;align-items:center;gap:6px}
  .stage{width:min(100%,440px,calc(40vh * var(--label-ratio)));margin:16px auto 4px;background:white;outline:1px solid #aaa;border-radius:2px;line-height:0;touch-action:none}
  .stage #drawing>svg{display:block;width:100%;height:auto}[data-field]{cursor:move}
  [hidden]{display:none!important}.view{overflow:auto;max-height:52vh;padding:6px}.stage{position:relative;touch-action:none;margin:6px auto;width:min(calc(100% * var(--zoom)),calc(440px * var(--zoom)),calc(40vh * var(--label-ratio) * var(--zoom)))}
  #inline{position:absolute;z-index:1;min-height:30px;padding:2px 4px;color:#111;background:#fff;border:2px solid #2876cc}
  .toolbar{display:flex;gap:5px;align-items:center;flex-wrap:wrap;margin:6px 0}.toolbar button{padding:4px 8px;font-size:12px}.toolbar button[aria-pressed=true]{background:CanvasText;color:Canvas}
  .samples{display:flex;align-items:center;gap:5px;font-size:12px}.samples span{overflow-wrap:anywhere}.numbers{margin-top:6px}
  .stage.fitted #drawing{aspect-ratio:var(--label-ratio)}.stage.fitted #drawing>svg{height:100%;width:100%}
  .inspector{display:grid;gap:10px}.numbers{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}
  .footer{border-top:1px solid var(--line);padding-top:12px;margin-top:16px}.primary{background:CanvasText;color:Canvas;font-weight:600}
  .links{display:flex;gap:12px;flex-wrap:wrap;margin-top:5px}.links button{padding:2px 0;min-height:30px;border:0;background:transparent;text-decoration:underline;text-underline-offset:3px;font-size:12px}
  p{margin:5px 0 0;font-size:12px}p:empty{display:none}#status button{margin-left:6px}
  @container(max-width:570px){.workspace{grid-template-columns:minmax(0,1fr);gap:12px}.stage{width:min(calc(100% * var(--zoom)),calc(27vh * var(--label-ratio) * var(--zoom)))}}
  </style>
  <div class="library"><label class="grow">Template library<select id="library"></select></label><button id="new">New</button><button id="copy">Duplicate</button></div>
  <div class="workspace">
    <section class="board" aria-label="Label preview"><div class="board-head"><strong>Preview</strong><label>Shape<select id="shape"><option value="200">Landscape</option><option value="400">Square</option><option value="600">Portrait</option></select></label></div>
      <div class="toolbar"><button id="undo" aria-label="Undo">Undo</button><button id="redo" aria-label="Redo">Redo</button>
        <button id="out" aria-label="Zoom out">−</button><button id="zoom" title="Reset zoom">100%</button><button id="in" aria-label="Zoom in">+</button></div>
      <div class="view" id="view"><div class="stage" id="stage" tabindex="0" aria-label="Label canvas, use arrow keys to move selected fields"><div id="drawing"></div><textarea id="inline" rows="2" maxlength="200" aria-label="Edit text on label" title="Shift+Enter for a new line" hidden></textarea></div></div>
      <p id="overflow" hidden>Text extends past the label. Widen the text box, move it, or reduce the font size.</p>
      <div class="samples" id="samples" hidden><button id="prev" aria-label="Previous item">‹</button><span id="sample"></span><button id="next" aria-label="Next item">›</button></div></section>
    <div class="inspector">
      <label>Template name<input id="name" maxlength="80"></label>
      <div class="row"><label class="grow">Selected field<select id="field"></select></label><button id="multi" aria-pressed="false">Select multiple</button></div>
      <div class="toolbar"><button id="edit">Edit text</button><button id="bold" aria-pressed="false">Bold</button><button id="duplicate">Duplicate field</button><button id="lock">Lock</button><button id="remove">Delete</button></div>
      <label id="binding">Field content<select id="source"></select></label>
      <label id="custom">Text<textarea id="value" rows="2" maxlength="200"></textarea></label>
      <div class="toolbar"><button id="centerX">Center horizontally</button><button id="centerY">Center vertically</button></div>
      <details><summary>Precise position and size</summary>
      <div class="numbers"><label>Size<input id="size" type="number"></label><label>X (%)<input id="x" type="number" min="0" max="100"></label><label>Y (%)<input id="y" type="number" min="0" max="100"></label><label id="widthControl">Text width (%)<input id="width" type="number" min="5" max="100" step="0.25"></label></div></details>
      <div class="row"><label class="grow">Add field<select id="kind"></select></label><button id="add">Add field</button></div>
    </div>
  </div>
  <div class="footer"><label id="destination" class="grow">Use for<select id="target"></select></label><button id="apply" class="primary"></button></div>
  <p id="assignment"></p><div class="links"><button id="save">Save to library only</button><button id="clear">Clear assignment</button></div>
  <p aria-live="polite" role="status" id="status"></p>`;
  const el=id=>root.getElementById(id);
  const option=(value,label)=>new Option(label,value);
  let library=initial.library, id="", revision=0, layout=startLayout(), index=0, dirty=false, busy=false, drag;
  for(const [key,name] of Object.entries(names)) el("kind").add(option(key,name));
  for(const target of initial.targets) el("target").add(option(target.key,target.label));
  const currentTargets=()=>initial.targets.find(t=>t.key===el("target").value)?.ids??[];
  const canvasHeight=()=>initial.stock ? 400*initial.stock.height/initial.stock.width : layout.height;
  if(initial.stock){
    el("shape").parentElement.hidden=true;
    el("shape").parentElement.style.display="none";
    const caption=document.createElement("small");
    caption.textContent=initial.stock.width.toFixed(1)+" × "+initial.stock.height.toFixed(1)+" mm design area";
    el("shape").parentElement.after(caption);
  }
  const stage=el("stage"), view=el("view"), drawing=el("drawing"), inline=el("inline");
  const measure=measureContext();
  let selected=new Set([0]), multi=false, zoom=1, guides=[], sampleIndex=0;
  let preview={values:initial.values,qr:initial.qr}, sampleRequest=0, disposed=false;
  let baseline="", typing="", inlineIndex=null, pinch=null, lastTap=null;
  const undoStack=[], redoStack=[], pointers=new Map();
  const boxes=()=>layout.fields.map(f=>fieldBox(f,canvasHeight(),preview.values,measure));
  const contents=()=>JSON.stringify([layout,el("name").value]);
  const snapshot=()=>({content:contents(),selection:[...selected],index});
  function restore(s){
    [layout,el("name").value]=JSON.parse(s.content);
    selected=new Set(s.selection);index=s.index;inlineIndex=null;inline.hidden=true;
    changed();
  }
  function remember(s){
    undoStack.push(s);if(undoStack.length>100)undoStack.shift();
    redoStack.length=0;
  }
  function edit(fn,group=""){
    if(busy)return;
    const before=snapshot();
    fn();
    if(before.content!==contents()){
      if(!group || group!==typing)remember(before);
      typing=group;
    }
    changed();
  }
  function history(from,to){
    if(busy || !from.length)return;
    typing="";to.push(snapshot());restore(from.pop());stage.focus({preventScroll:true});
  }
  function setSelection(ids,active=ids[ids.length-1]){
    selected=new Set(ids);index=selected.has(active)?active:(ids[ids.length-1]??-1);
    typing="";controls();
  }
  function paint(){
    stage.classList.toggle("fitted",!!initial.previewArea);
    stage.style.setProperty("--label-ratio",String(initial.previewArea?initial.previewArea.width/initial.previewArea.height:400/canvasHeight()));
    stage.style.setProperty("--zoom",String(zoom));
    const svg=renderDesign(layout,preview.values,preview.qr,[...selected],canvasHeight());
    const lines=guides.map(({axis,value})=>axis==="x"
      ? '<line x1="'+value+'" x2="'+value+'" y1="0" y2="100%"/>'
      : '<line x1="0" x2="400" y1="'+value+'" y2="'+value+'"/>').join("");
    drawing.innerHTML=lines?svg.slice(0,-6)+'<g pointer-events="none" stroke="#b53998" stroke-width="1">'+lines+'</g></svg>':svg;
    el("overflow").hidden=!drawing.querySelector("[data-overflow]");
    el("zoom").textContent=Math.round(zoom*100)+"%";
  }
  function controls(){
    const f=layout.fields[index], single=selected.size===1;
    const movable=selected.size>0 && [...selected].every(i=>!layout.fields[i].locked);
    el("field").replaceChildren(...layout.fields.map((v,i)=>option(i,(i+1)+". "+names[v.kind]+(v.locked?" · locked":"")+(v.kind==="text"&&v.text?" · "+v.text:""))));
    el("field").selectedIndex=index;
    el("shape").value=layout.height;
    el("widthControl").hidden=!single||f?.kind==="qr";
    el("width").disabled=busy||!single||!movable;
    if(single && f.kind!=="qr"){
      const right=400-fieldBox(f,canvasHeight(),preview.values,measure).x;
      el("width").max=String(right/4);
      el("width").value=f.width==null?"":String(f.width/4);
      el("width").placeholder="Auto";
    }
    el("size").min=f?.kind==="qr"?24:8; el("size").max=f?.kind==="qr"?180:72;
    el("size").value=f?.size??""; el("x").value=f?Math.round(f.x*100):""; el("y").value=f?Math.round(f.y*100):"";
    for(const id of ["x","y","size","value","source","bold","edit"])el(id).disabled=busy||!single||!movable;
    el("custom").hidden=!single||f?.kind!=="text";el("value").value=f?.text??"";
    el("binding").hidden=!single||f?.kind==="qr";el("source").value=f?.kind??"";
    el("bold").hidden=!single||f?.kind==="qr";el("bold").setAttribute("aria-pressed",String(!!f?.bold));
    el("edit").hidden=el("custom").hidden;
    el("remove").disabled=el("centerX").disabled=el("centerY").disabled=busy||!movable;
    el("lock").disabled=busy||!selected.size;el("lock").textContent=selected.size&&!movable?"Unlock":"Lock";
    el("duplicate").disabled=busy||!selected.size||layout.fields.length+selected.size>32;
    el("add").disabled=busy||layout.fields.length===32;
    el("multi").setAttribute("aria-pressed",String(multi));
    el("undo").disabled=busy||!undoStack.length;el("redo").disabled=busy||!redoStack.length;
    const ids=currentTargets(),hasTarget=ids.length>0;
    el("destination").style.display=hasTarget?"grid":"none";el("save").hidden=!hasTarget;
    el("apply").textContent=hasTarget?(dirty||!id?"Save and use for printing":"Use for printing"):"Save to library";
    const invalid=!layout.fields.length||!el("name").value.trim();
    el("save").disabled=busy||invalid||(!dirty&&!!id);
    el("apply").disabled=busy||invalid||(!hasTarget&&!dirty&&!!id);
    el("clear").hidden=!ids.some(k=>library.assignments[k]);el("clear").disabled=busy;
    const used=new Set(ids.map(k=>library.assignments[k]??""));
    const current=library.templates.find(t=>used.has(t.id));
    el("assignment").textContent=!layout.fields.length?"Add a field to save this template.":!ids.length?"Select items or a Space to apply a saved template.":
      used.size>1?"Selection uses multiple assignments.":current?"Assigned template · "+current.name:
      ids[0].startsWith("item:")?"Selected items inherit their Space layout.":"This Space uses the standard layout.";
    paint();
  }
  function load(record){
    id=record?.id??"";revision=record?.revision??0;layout=record?JSON.parse(JSON.stringify(record.layout)):startLayout();
    index=0;selected=new Set([0]);dirty=false;typing="";undoStack.length=redoStack.length=0;
    inline.hidden=true;inlineIndex=null;el("name").value=record?.name??"My label";baseline=contents();
    el("library").replaceChildren(option("","New template"),...library.templates.map(t=>option(t.id,t.name)));
    el("library").value=id;el("status").textContent="";controls();
  }
  function changed(){dirty=baseline!==contents();el("status").textContent="";controls();}
  function discard(next){
    if(!dirty){next();return;}
    const notice=el("status");notice.replaceChildren("Discard unsaved changes? ");
    for(const label of ["Keep editing","Discard"]){
      const button=document.createElement("button");button.textContent=label;button.onclick=()=>{notice.replaceChildren();if(label==="Discard")next();};notice.append(button);
    }
  }
  el("library").onchange=()=>{const next=el("library").value;el("library").value=id;discard(()=>load(library.templates.find(t=>t.id===next)));};
  el("new").onclick=()=>discard(()=>load());
  el("copy").onclick=()=>{id="";revision=0;el("library").value="";el("name").value=el("name").value.slice(0,74)+" copy";undoStack.length=redoStack.length=0;baseline="";changed();};
  let nameBefore=null;
  el("name").onfocus=()=>{nameBefore=snapshot();};
  el("name").oninput=()=>{if(nameBefore){remember(nameBefore);nameBefore=null;}changed();};
  el("target").onchange=controls;
  el("field").onchange=()=>setSelection([Number(el("field").value)]);
  function constrain(f){const b=fieldBox(f,canvasHeight(),preview.values,measure);f.x=b.x/400;f.y=b.y/canvasHeight();}
  el("shape").onchange=()=>edit(()=>{layout.height=Number(el("shape").value);layout.fields.forEach(constrain);});
  el("add").onclick=()=>edit(()=>{const kind=el("kind").value;layout.fields.push({kind,x:.08,y:.08,size:kind==="qr"?100:20,text:kind==="text"?"Your text":""});index=layout.fields.length-1;selected=new Set([index]);});
  function remove(){
    if(el("remove").disabled)return;
    edit(()=>{layout.fields=layout.fields.filter((_,i)=>!selected.has(i));index=-1;selected.clear();});
  }
  el("remove").onclick=remove;
  el("value").oninput=()=>edit(()=>{layout.fields[index].text=el("value").value;},"value");
  el("value").onblur=()=>{typing="";};
  for(const kind of Object.keys(names).filter(k=>k!=="qr"))el("source").add(option(kind,names[kind]));
  el("source").onchange=()=>edit(()=>{const f=layout.fields[index];f.kind=el("source").value;if(f.kind==="text"&&!f.text)f.text="Your text";});
  el("bold").onclick=()=>edit(()=>{const f=layout.fields[index];f.bold=!f.bold;});
  function beginText(){
    if(el("edit").disabled||el("edit").hidden)return;
    const b=boxes()[index];
    inlineIndex=index;inline.value=layout.fields[index].text;inline.hidden=false;
    const svg=drawing.firstElementChild,matrix=svg.getScreenCTM(), rect=stage.getBoundingClientRect();
    const left=clamp(matrix.a*b.x+matrix.e-rect.left,0,Math.max(0,rect.width-90));
    inline.style.left=left+"px";inline.style.top=clamp(matrix.d*b.y+matrix.f-rect.top,0,Math.max(0,rect.height-32))+"px";
    inline.style.height=Math.min(rect.height,Math.max(44,b.height*matrix.d))+"px";
    inline.style.width=Math.min(rect.width-left,Math.max(90,b.width*matrix.a))+"px";
    inline.focus();inline.select();
  }
  function finishText(commit){
    if(inlineIndex===null)return;
    const i=inlineIndex;inlineIndex=null;inline.hidden=true;
    if(commit)edit(()=>{layout.fields[i].text=inline.value;});
  }
  inline.onblur=()=>finishText(true);
  inline.onkeydown=e=>{
    if(!e.isComposing && ((e.key==="Enter"&&!e.shiftKey)||e.key==="Escape")){e.preventDefault();e.stopPropagation();finishText(e.key==="Enter");stage.focus();}
  };
  el("edit").onclick=beginText;
  el("multi").onclick=()=>{multi=!multi;controls();};
  el("lock").onclick=()=>edit(()=>{const lock=[...selected].every(i=>!layout.fields[i].locked);for(const i of selected)layout.fields[i].locked=lock;});
  function duplicate(){
    if(el("duplicate").disabled)return;
    edit(()=>{
      const copies=[...selected].sort((a,b)=>a-b).map(i=>({...layout.fields[i],locked:false}));
      const first=layout.fields.length;
      for(const f of copies){f.x+=.025;f.y+=10/canvasHeight();constrain(f);layout.fields.push(f);}
      selected=new Set(copies.map((_,i)=>first+i));index=first;
    });
  }
  el("duplicate").onclick=duplicate;
  el("undo").onclick=()=>history(undoStack,redoStack);el("redo").onclick=()=>history(redoStack,undoStack);
  for(const key of ["size","x","y"])el(key).onchange=()=>{
    const input=el(key);if(!input.value||!Number.isFinite(input.valueAsNumber)){controls();return;}
    edit(()=>{const f=layout.fields[index];f[key]=clamp(input.valueAsNumber,Number(input.min),Number(input.max))/(key==="size"?1:100);constrain(f);});
  };
  el("width").onchange=()=>edit(()=>{
    const input=el("width"),f=layout.fields[index];
    if(!input.value)delete f.width;
    else f.width=clamp(input.valueAsNumber*4,20,Number(input.max)*4);
  });
  function selectionBounds(all){
    const parts=[...selected].map(i=>all[i]);
    return {left:Math.min(...parts.map(b=>b.x)),right:Math.max(...parts.map(b=>b.x+b.width)),
      top:Math.min(...parts.map(b=>b.y)),bottom:Math.max(...parts.map(b=>b.y+b.height))};
  }
  function snapAxis(start,end,delta,targets,tolerance,axis){
    let best=tolerance,correction=0,guide;
    for(const anchor of [start,(start+end)/2,end])for(const target of targets){
      const d=target-anchor-delta;
      if(Math.abs(d)<best){best=Math.abs(d);correction=d;guide=target;}
    }
    if(guide!==undefined)guides.push({axis,value:guide});
    return delta+correction;
  }
  function move(all,dx,dy,snap=false){
    const h=canvasHeight(), b=selectionBounds(all);
    guides=[];
    if(snap){
      const xs=[0,200,400], ys=[0,h/2,h];
      all.forEach((f,i)=>{if(!selected.has(i)){xs.push(f.x,f.x+f.width/2,f.x+f.width);ys.push(f.y,f.y+f.height/2,f.y+f.height);}});
      const tolerance=4/(drawing.firstElementChild.getScreenCTM()?.a||1);
      dx=snapAxis(b.left,b.right,dx,xs,tolerance,"x");dy=snapAxis(b.top,b.bottom,dy,ys,tolerance,"y");
    }
    dx=clamp(dx,-b.left,400-b.right);dy=clamp(dy,-b.top,h-b.bottom);
    for(const i of selected){layout.fields[i].x=(all[i].x+dx)/400;layout.fields[i].y=(all[i].y+dy)/h;}
  }
  for(const axis of ["X","Y"])el("center"+axis).onclick=()=>edit(()=>{
    const all=boxes(), b=selectionBounds(all);
    move(all,axis==="X"?(400-b.right-b.left)/2:0,axis==="Y"?(canvasHeight()-b.top-b.bottom)/2:0);
  });
  function setZoom(value){zoom=clamp(value,.5,4);paint();}
  el("out").onclick=()=>setZoom(zoom/1.25);el("in").onclick=()=>setZoom(zoom*1.25);el("zoom").onclick=()=>setZoom(1);
  root.addEventListener("keydown",e=>{
    if(e.defaultPrevented||busy||drag||e.target.closest("input,textarea,select,[contenteditable=true]"))return;
    const key=e.key.toLowerCase(),mod=e.metaKey||e.ctrlKey;
    if(mod && key==="z")history(e.shiftKey?redoStack:undoStack,e.shiftKey?undoStack:redoStack);
    else if(mod && key==="y")history(redoStack,undoStack);
    else if(mod && key==="d")duplicate();
    else if(key==="delete"||key==="backspace")remove();
    else if(key==="escape" && selected.size)setSelection([]);
    else if(key.startsWith("arrow") && !el("centerX").disabled){
      const step=e.shiftKey?10:1;
      edit(()=>move(boxes(),key==="arrowleft"?-step:key==="arrowright"?step:0,key==="arrowup"?-step:key==="arrowdown"?step:0));
    }else return;
    e.preventDefault();e.stopPropagation();
  });
  function point(e){
    const svg=drawing.firstElementChild,p=svg.createSVGPoint();p.x=e.clientX;p.y=e.clientY;
    return p.matrixTransform(svg.getScreenCTM().inverse());
  }
  const distance=()=>{const [a,b]=pointers.values();return Math.hypot(a.x-b.x,a.y-b.y);};
  stage.onpointerdown=e=>{
    if(busy||e.target===inline||e.button!==0)return;
    e.preventDefault();finishText(true);stage.focus({preventScroll:true});
    stage.setPointerCapture?.(e.pointerId);
    pointers.set(e.pointerId,{x:e.clientX,y:e.clientY});
    if(pointers.size>=2){
      if(drag?.before)restore(drag.before);
      drag=null;guides=[];pinch={distance:Math.max(1,distance()),zoom};lastTap=null;return;
    }
    const group=e.target.closest("[data-field]");
    if(!group){
      setSelection([]);drag={id:e.pointerId,pan:true,x:e.clientX,y:e.clientY,left:view.scrollLeft,top:view.scrollTop};lastTap=null;return;
    }
    const i=Number(group.dataset.field),corner=e.target.closest("[data-corner]")?.dataset.corner;
    const pendingToggle=(multi||e.shiftKey)&&!corner&&selected.has(i);
    if((multi||e.shiftKey)&&!corner&&!pendingToggle){
      const ids=new Set(selected);if(ids.has(i))ids.delete(i);else ids.add(i);setSelection([...ids],i);
      if(!ids.has(i))return;
    }else if(!selected.has(i))setSelection([i]);
    const p=point(e);
    drag={id:e.pointerId,i,corner,p,pendingToggle,before:snapshot(),all:boxes(),size:layout.fields[i].size,moved:false,mobile:e.pointerType==="touch"};
  };
  stage.onpointermove=e=>{
    if(!pointers.has(e.pointerId))return;
    pointers.set(e.pointerId,{x:e.clientX,y:e.clientY});
    if(pinch){if(pointers.size>=2)setZoom(pinch.zoom*distance()/pinch.distance);return;}
    if(!drag||drag.id!==e.pointerId)return;
    if(drag.pan){view.scrollLeft=drag.left+drag.x-e.clientX;view.scrollTop=drag.top+drag.y-e.clientY;return;}
    if(el("centerX").disabled)return;
    const p=point(e),dx=p.x-drag.p.x,dy=p.y-drag.p.y;
    if(!drag.moved && Math.hypot(dx,dy)<2)return;
    drag.moved=true;
    if(drag.corner==="width"){
      const b=drag.all[drag.i];
      layout.fields[drag.i].width=clamp(b.width+dx,20,400-b.x);
    }else if(drag.corner){
      const b=drag.all[drag.i],f=layout.fields[drag.i],west=drag.corner.endsWith("w"),north=drag.corner.startsWith("n");
      const ratio=1+((west?-dx:dx)*b.width+(north?-dy:dy)*b.height)/(b.width*b.width+b.height*b.height);
      f.size=clamp(drag.size*ratio,Number(el("size").min),Number(el("size").max));
      const scale=f.size/drag.size;
      f.x=(west?b.x+b.width*(1-scale):b.x)/400;f.y=(north?b.y+b.height*(1-scale):b.y)/canvasHeight();constrain(f);
    }else move(drag.all,dx,dy,!e.altKey);
    dirty=baseline!==contents();paint();
  };
  function end(e,cancel=false){
    pointers.delete(e.pointerId);
    if(pinch){if(!pointers.size)pinch=null;return;}
    if(!drag||drag.id!==e.pointerId)return;
    const d=drag;drag=null;guides=[];
    if(d.pan)return;
    if(cancel){restore(d.before);return;}
    if(d.pendingToggle&&!d.moved){setSelection([...selected].filter(i=>i!==d.i));return;}
    if(d.before.content!==contents())remember(d.before);
    changed();
    if(!d.moved&&!d.corner&&!multi&&!e.shiftKey){
      if(lastTap?.i===d.i && Date.now()-lastTap.time<400){lastTap=null;beginText();}
      else lastTap={i:d.i,time:Date.now()};
    }else lastTap=null;
  }
  stage.onpointerup=e=>end(e);stage.onpointercancel=e=>end(e,true);
  stage.onlostpointercapture=e=>{if(pointers.has(e.pointerId))end(e,true);};
  const sampleCount=initial.sampleCount??1;
  function sampleControls(){
    el("samples").hidden=sampleCount<2;
    el("prev").disabled=sampleIndex===0||busy;el("next").disabled=sampleIndex>=sampleCount-1||busy;
    el("sample").textContent=(sampleIndex+1)+" / "+sampleCount+" · "+(preview.values.name||"Item");
  }
  async function changeSample(step){
    const n=clamp(sampleIndex+step,0,sampleCount-1), request=++sampleRequest;
    finishText(true);
    try{
      const result=await initial.sampleAt(n);
      if(disposed||request!==sampleRequest)return;
      preview=result;sampleIndex=n;guides=[];sampleControls();paint();
    }catch{if(!disposed&&request===sampleRequest)el("status").textContent="Could not preview this item. Try again.";}
  }
  el("prev").onclick=()=>changeSample(-1);el("next").onclick=()=>changeSample(1);
  sampleControls();
  async function action(type){
    if(busy)return;busy=true;root.querySelectorAll("input,textarea,select,button").forEach(v=>v.disabled=true);el("stage").inert=true;
    const targets=currentTargets();
    let saved=false;
    try{
      if(type!=="clear" && (dirty||!id)){
        const recordId=id||crypto.randomUUID?.()||"10000000-1000-4000-8000-100000000000".replace(/[018]/g,c=>(Number(c)^crypto.getRandomValues(new Uint8Array(1))[0]&15>>Number(c)/4).toString(16));
        library=await perform({action:"save",id:recordId,name:el("name").value.trim(),layout,revision});
        load(library.templates.find(t=>t.id===recordId));
        saved=true;
      }
      if(type!=="save" && targets.length){
        library=await perform({action:"apply",id:type==="clear"?null:id,targets});
        const scope=el("target").selectedOptions[0].textContent;
        el("status").textContent=type==="clear"?"Assignment cleared.":"Ready to print · "+el("name").value+" · "+scope;
      }else el("status").textContent="Saved to your template library.";
    }catch(e){el("status").textContent=saved?"Template saved. Applying it failed. Select Use for printing to retry.":e.message||"Could not sync changes. Try again.";}
    finally{busy=false;root.querySelectorAll("input,textarea,select,button").forEach(v=>v.disabled=false);el("stage").inert=false;sampleControls();controls();}
  }
  for(const type of ["save","apply","clear"])el(type).onclick=()=>action(type);
  load(library.templates.find(t=>t.id===(initial.active??library.assignments[currentTargets()[0]])));
  return {dirty:()=>dirty,busy:()=>busy,dispose:()=>{disposed=true;sampleRequest++;stage.onpointermove=null;inline.onblur=null;}};
}
export {createDesigner, renderDesign, validLayout};
