// Web label editor and print renderer. Mobile ships its own editor presentation.
// Layout coordinates are fractions of the canvas. Font and QR sizes use a 400-unit width.
const names = {qr:"QR code", name:"Name", part:"Part number", space:"Space", quantity:"Quantity", category:"Category", barcode:"Barcode", text:"Custom text"};
const shapes = {border:"Border",horizontal:"Horizontal line",vertical:"Vertical line"};
const fieldName = field => shapes[field.shape] ?? names[field.kind];
const clamp = (v,min,max) => Math.max(min,Math.min(max,v));
const escape = value => String(value ?? "").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const startLayout = () => ({height:200,fields:[
  {kind:"qr",x:.03,y:.18,size:126,text:""},
  {kind:"name",x:.39,y:.06,size:23,text:""},
  {kind:"space",x:.39,y:.84,size:16,text:""}
]});
function templateStock(layout) {
  if (layout.paper) return layout.paper;
  if (layout.height === 400) return {width:50,height:50};
  if (layout.height === 600) return {width:28.13,height:50};
  return {width:50,height:28.13};
}
function validStock(p) {
  return p && [p.width,p.height].every(n=>Number.isFinite(n) && n>=1 && n<=5000)
    && (p.margins === undefined || (Array.isArray(p.margins) && p.margins.length===4 &&
      p.margins.every(n=>Number.isFinite(n) && n>=0) && p.margins[0]+p.margins[2]<p.height && p.margins[1]+p.margins[3]<p.width));
}
function templateArea(p) {
  const inset=Math.min(1,Math.min(p.width,p.height)*.04);
  const margins=p.margins ?? [inset,inset,inset,inset];
  return {width:p.width-margins[1]-margins[3],height:p.height-margins[0]-margins[2],margins};
}
function validLayout(layout) {
  return layout && (!layout.paper || validStock(layout.paper)) && [200,400,600].includes(layout.height) && Array.isArray(layout.fields) && layout.fields.length>0 && layout.fields.length<=32 &&
    layout.fields.every(f=>f && Object.hasOwn(names,f.kind) && [f.x,f.y].every(n=>Number.isFinite(n)&&n>=0&&n<=1) &&
      Number.isFinite(f.size)&&f.size>=8&&f.size<=180 && typeof f.text==="string"&&f.text.length<=200 && validShape(f));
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
function shapeBox(field, height) {
  const stroke=Math.min(field.stroke,height);
  const width=field.shape==="vertical" ? stroke : field.width;
  const boxHeight=field.shape==="horizontal" ? stroke : field.heightFraction*height;
  return {x:clamp(field.x*400,0,400-width),y:clamp(field.y*height,0,height-boxHeight),
    width,height:boxHeight,stroke:Math.min(stroke,width/2,boxHeight/2)};
}
function shapeArt(field, box) {
  if(field.shape!=="border")return `<rect width="${box.width}" height="${box.height}" fill="#111"/>`;
  const inset=box.stroke/2;
  return `<rect x="${inset}" y="${inset}" width="${box.width-box.stroke}" height="${box.height-box.stroke}" rx="${field.radius}" fill="none" stroke="#111" stroke-width="${box.stroke}"/>`;
}
function validShape(f) {
  if(f.shape===undefined)return true;
  return f.kind==="text" && Object.hasOwn(shapes,f.shape) &&
    Number.isFinite(f.width) && f.width>=4 && f.width<=400 &&
    Number.isFinite(f.heightFraction) && f.heightFraction>0 && f.heightFraction<=1 &&
    Number.isFinite(f.stroke) && f.stroke>=0.5 && f.stroke<=8 &&
    Number.isFinite(f.radius) && f.radius>=0 && f.radius<=40;
}
function fieldBox(field, height, values, ctx) {
  if(field.shape)return shapeBox(field,height);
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
  const overlays=[];
  const fields=layout.fields.map((f,index)=>{
    const b=fieldBox(f,canvasHeight,values,ctx);
    const art=f.shape?shapeArt(f,b):f.kind==="qr"?'<svg width="'+b.width+'" height="'+b.width+'" viewBox="'+qr.viewBox+'">'+qr.body+'</svg>':
      '<text x="0" y="'+b.font+'" font-family="Arial, sans-serif" font-size="'+b.font+'" font-weight="'+(f.bold?'bold':'normal')+'" fill="#111">'+b.lines.map((line,i)=>'<tspan x="0" y="'+(b.font+i*b.lineHeight)+'">'+escape(line)+'</tspan>').join("")+'</text>';
    const selectedField=editing && selection.has(index);
    const shapeHit=editing && f.shape ? `<rect width="${b.width}" height="${b.height}" rx="${f.shape==="border"?f.radius:0}" fill="none" stroke="transparent" stroke-width="10" pointer-events="stroke"/>` : "";
    const outline=editing?'<rect width="'+b.width+'" height="'+b.height+'" fill="'+(f.shape?'none':'transparent')+'" stroke="'+(selectedField?'#E8590C':'none')+'" stroke-width="2" vector-effect="non-scaling-stroke"/>':'';
    const handles=selectedField && selection.size===1 && !f.locked ? ["nw","ne","sw","se"].map(corner=>{
      const cx=corner.endsWith("e")?b.width:0, cy=corner.startsWith("s")?b.height:0;
      return '<g data-corner="'+corner+'" style="cursor:'+corner+'-resize"><circle cx="'+cx+'" cy="'+cy+'" r="9" fill="transparent"/><rect x="'+(cx-3.8)+'" y="'+(cy-3.8)+'" width="7.6" height="7.6" rx="1.5" fill="white" stroke="#E8590C" stroke-width="2" vector-effect="non-scaling-stroke"/></g>';
    }).join(""):"";
    const widthHandle=selectedField && selection.size===1 && !f.locked && !f.shape && f.kind!=="qr"
      ? '<g data-corner="width" style="cursor:ew-resize"><circle cx="'+b.width+'" cy="'+b.height/2+'" r="10" fill="transparent"/><rect x="'+(b.width-2.5)+'" y="'+(b.height/2-5)+'" width="5" height="10" rx="2" fill="white" stroke="#E8590C" stroke-width="2" vector-effect="non-scaling-stroke"/></g>' : "";
    const caption=fieldName(f).toUpperCase()+(f.locked?" · LOCKED":f.shape?"":" · "+Math.round(f.size));
    const tagWidth=caption.length*5.2+10;
    const tag=selectedField ? '<g aria-hidden="true" pointer-events="none" transform="translate('+Math.min(0,400-b.x-tagWidth)+' '+(b.y>=21?-20:4)+')"><rect width="'+tagWidth+'" height="16" rx="4" fill="#E8590C"/><text x="5" y="11.5" fill="#111112" font-size="8.5" font-family="monospace">'+caption+'</text></g>' : "";
    const transform='transform="translate('+b.x+' '+b.y+')"';
    if(selectedField)overlays.push('<g '+transform+' data-handles-for="'+index+'">'+handles+widthHandle+tag+'</g>');
    return '<g '+(editing&&b.overflow?'data-overflow="true" ':'')+transform+' data-field="'+index+'"'+(editing&&f.locked?' data-locked="true"':'')+'>'+art+shapeHit+outline+'</g>';
  });
  return '<svg xmlns="http://www.w3.org/2000/svg" width="400" height="'+canvasHeight+'" viewBox="0 0 400 '+canvasHeight+'" role="img" aria-label="Label preview"><rect width="100%" height="100%" fill="white"/><svg width="400" height="'+canvasHeight+'" overflow="hidden">'+fields.join("")+overlays.join("")+'</svg></svg>';
}
function createDesigner(host, initial, perform) {
  const root=host.attachShadow({mode:"open"});
  root.innerHTML=`<style>
    :host{container:label-editor / inline-size;display:flex;flex:1;min-width:0;min-height:0;flex-direction:column;overflow:hidden;font:14px/1.4 var(--font-dm-sans,system-ui),sans-serif;color:var(--ld-text);--mono:var(--font-geist-mono,ui-monospace),monospace}
    *,*::before,*::after{box-sizing:border-box}[hidden]{display:none!important}
    label{display:grid;gap:7px;min-width:0}
    .caption,summary,.well-title{font:500 11px/14px var(--mono);letter-spacing:.12em;text-transform:uppercase;color:var(--ld-secondary)}
    button,input,select,textarea{min-width:0;font:inherit;color:inherit;border:1px solid var(--ld-edge);border-radius:12px}
    input,select,textarea{width:100%;height:40px;background-color:var(--ld-input);padding:0 12px}
    textarea{height:auto;padding-block:8px;resize:vertical}
    select{cursor:pointer;appearance:none;padding-right:32px;background-image:url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' viewBox='0 0 16 16'%3E%3Cpath d='m3 6 5 5 5-5' fill='none' stroke='%2394949b' stroke-width='1.5'/%3E%3C/svg%3E");background-repeat:no-repeat;background-position:right 11px center}
    button{display:inline-flex;align-items:center;justify-content:center;gap:7px;padding:0 12px;min-height:40px;background:transparent;font-weight:500;font-size:13px;cursor:pointer}
    button svg{flex:none}button:disabled{opacity:.45;cursor:default}button:enabled:hover,button[aria-pressed=true]{background:var(--ld-input);box-shadow:inset 0 0 0 1px var(--ld-edge)}
    :focus-visible{outline:2px solid currentColor;outline-offset:2px}
    .library,.footer,.row,.bar,.group,.samples,.save-actions{display:flex;align-items:center;gap:8px}.grow{flex:1;min-width:0}
    .library{align-items:end;padding:13px 24px;gap:12px;background:var(--ld-panel);border-bottom:1px solid var(--ld-line);flex:none}
    .workspace{display:grid;grid-template-columns:minmax(0,1fr) clamp(300px,32%,440px);flex:1;min-height:0;overflow:auto}
    .board{display:flex;min-width:0;min-height:330px;flex-direction:column;gap:14px;padding:20px 24px}
    .bar{flex-wrap:wrap}.group{gap:0;border:1px solid var(--ld-line);border-radius:12px}.group button{min-height:36px;border:0;border-radius:0}.group button:first-child{border-radius:11px 0 0 11px}.group button:last-child{border-radius:0 11px 11px 0}.group button+button{border-left:1px solid var(--ld-line)}
    #zoom,#sampleCount,.numbers input{font-family:var(--mono);font-variant-numeric:tabular-nums}
    #zoom{min-width:55px}.shape{margin-left:auto;display:flex;align-items:center;gap:8px;color:var(--ld-secondary);font-size:13px}.shape select{width:150px;height:36px;color:var(--ld-text)}
    .well{position:relative;flex:1;min-height:180px;border:1px solid var(--ld-line);border-radius:20px;overflow:hidden;background-color:var(--ld-well);background-image:radial-gradient(var(--ld-line) 1px,transparent 1px);background-size:16px 16px}
    .well-title{position:absolute;top:14px;left:16px;z-index:1;pointer-events:none;color:var(--ld-quiet)}
    .view{height:100%;width:100%;overflow:auto;display:flex;flex-direction:column;padding:25px 14px;container-type:size}
    .stage{display:flow-root;position:relative;flex:none;width:min(calc(100% * var(--zoom)),calc(100cqh * var(--label-ratio) * var(--zoom)));margin:auto;background:white;border-radius:8px;box-shadow:0 12px 32px #0005;line-height:0;touch-action:none}
    #drawing{overflow:hidden;border-radius:inherit}.stage #drawing>svg{display:block;width:100%;height:auto}[data-field]{cursor:move}[data-locked]{cursor:default}#drawing{user-select:none;-webkit-user-select:none}
    #inline{position:absolute;z-index:2;min-height:30px;color:#111;background:white;border:2px solid #e8590c}
    .samples{background:var(--ld-panel);padding:7px 8px;border:1px solid var(--ld-line);border-radius:14px;gap:12px}
    .samples button{flex:none;width:36px;min-height:36px;border:1px solid var(--ld-line);background:var(--ld-input);font-size:20px;border-radius:10px}
    #sampleCount{white-space:nowrap;font-size:13px}#sample{min-width:0;flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:var(--ld-secondary)}
    .inspector{background:var(--ld-panel);border-left:1px solid var(--ld-line);min-width:0;overflow:auto;padding:0 24px}
    .section{padding:18px 0;border-bottom:1px solid var(--ld-line);display:grid;gap:9px}.section:last-child{border:0}
    .row{align-items:end}.grid{display:grid;gap:8px}.actions,.numbers{grid-template-columns:repeat(3,minmax(0,1fr))}.centers{grid-template-columns:repeat(2,minmax(0,1fr))}
    .grid button{min-height:38px;background:var(--ld-input);border-color:var(--ld-line);padding:0 5px}.centers button{font-size:12px;gap:4px}#remove{color:var(--ld-delete)}
    .extras{display:flex;gap:8px}.extras:has(>button[hidden]+button[hidden]){display:none}
    summary{position:relative;list-style:none;cursor:pointer;padding-right:18px}summary::-webkit-details-marker{display:none}summary::after{content:"";position:absolute;right:5px;top:2px;width:7px;height:7px;border:solid currentColor;border-width:0 1.5px 1.5px 0;transform:rotate(45deg)}details[open] summary::after{top:5px;transform:rotate(225deg)}
    .numbers{margin-top:14px}.numbers label{font-size:12px;color:var(--ld-secondary)}.numbers input{color:var(--ld-text)}.numbers input::-webkit-inner-spin-button{opacity:1}
    .footer{flex:none;justify-content:space-between;gap:20px;padding:14px 24px;border-top:1px solid var(--ld-line)}.destination{width:min(420px,45%);min-width:0}
    .save-actions{flex-wrap:wrap;justify-content:flex-end}.save-actions button{min-height:44px;padding:0 17px;font-size:14px}
    #apply{background:var(--ld-text);color:var(--ld-surface);font-weight:600;border-color:transparent}
    #clear{min-height:26px;padding:0;text-decoration:underline;border:0}p{margin:4px 0 0;font-size:12px;color:var(--ld-quiet)}p:empty{display:none}
    #status:not(:empty){padding:4px 24px 8px}#status button{margin-left:6px}
    @container label-editor (width >= 860px){
      label{gap:4px}
      input,select{height:32px}
      button,.grid button,.group button,.samples button{min-height:32px}
      .library,.footer{padding:8px 16px}
      .board{min-height:0;gap:8px;padding:12px 14px}
      .bar button{padding-inline:8px}
      .shape select{width:124px;height:32px}
      .samples{padding:3px 5px}
      .inspector{padding:0 12px}
      .section{gap:6px;padding:9px 0}
      .numbers{margin-top:8px}
      .save-actions button{min-height:36px}
    }
    @container label-editor (width < 860px){.workspace{display:block}.inspector{border-left:0;border-top:1px solid var(--ld-line);overflow:visible}.well{flex:none;height:clamp(225px,40dvh,420px)}}
    @container label-editor (width <= 660px){.library,.footer,.board{padding:10px 12px}.inspector{padding:0 12px}.library{gap:6px}.library button{padding-inline:8px}.bar{gap:6px}.shape select{width:105px}.group button{padding-inline:8px}.footer{display:grid;gap:6px}.destination{width:100%}.save-actions{flex-wrap:nowrap}.save-actions button{flex:auto;min-height:40px;padding:3px 8px;font-size:12px}.section{padding:14px 0}.samples{gap:6px}}
  </style>
  <div class="library"><label class="grow"><span class="caption">Template library</span><select id="library"></select></label><button id="new">New</button><button id="copy">Duplicate</button></div>
  <div class="workspace">
    <section class="board" aria-label="Label preview">
      <div class="bar"><div class="group"><button id="undo">Undo</button><button id="redo">Redo</button></div>
        <div class="group"><button id="out" aria-label="Zoom out">−</button><button id="zoom" title="Reset zoom">100%</button><button id="in" aria-label="Zoom in">+</button></div>
        <button id="canvasUnlock" hidden>Unlock field</button><label class="shape">Shape<select id="shape"><option value="200">Landscape</option><option value="400">Square</option><option value="600">Portrait</option></select></label></div>
      <div class="well"><span class="well-title">Preview</span><div class="view" id="view"><div class="stage" id="stage" tabindex="0" aria-label="Label canvas, use arrow keys to move selected fields"><div id="drawing"></div><textarea id="inline" rows="2" maxlength="200" aria-label="Edit text on label" title="Shift+Enter for a new line" hidden></textarea></div></div></div>
      <p id="inlineHint" hidden>Editing this text uses the same words on every label.</p>
      <p id="overflow" hidden>Text extends past the label. Widen the text box, move it, or reduce the font size.</p>
      <nav class="samples" id="samples" aria-label="Preview item" hidden><button id="prev" aria-label="Previous item">‹</button><span id="sampleCount"></span><span id="sample"></span><button id="next" aria-label="Next item">›</button></nav>
    </section>
    <aside class="inspector" aria-label="Template settings">
      <slot name="stock"></slot><div class="section"><label><span class="caption">Template name</span><input id="name" maxlength="80"></label>
        <label><span class="caption">Use as label title</span><select id="titleSource"></select></label></div>
      <div class="section"><span class="caption">Borders and lines</span><div class="grid actions"><button data-shape="border">Border</button><button data-shape="horizontal">Horizontal line</button><button data-shape="vertical">Vertical line</button></div></div>
      <div class="section"><div class="row"><label class="grow"><span class="caption">Selected field</span><select id="field"></select></label><button id="multi" aria-pressed="false">Select multiple</button></div>
        <div class="grid actions"><button id="duplicate" aria-label="Duplicate field">Duplicate</button><button id="lock"><span id="lockLabel">Lock</span></button><button id="remove">Delete</button></div>
        <div class="grid centers"><button id="centerX">Center horizontally</button><button id="centerY">Center vertically</button></div>
        <label id="binding"><span class="caption">Field content</span><select id="source"></select></label><label id="custom"><span class="caption">Text</span><textarea id="value" rows="2" maxlength="200"></textarea></label>
        <div class="extras"><button id="edit">Edit text</button><button id="bold" aria-pressed="false">Bold</button></div>
      </div>
      <div class="section"><details open><summary>Precise position and size</summary><div class="numbers grid"><label id="sizeControl">Size<input id="size" type="number"></label><label>X (%)<input id="x" type="number" min="0" max="100"></label><label>Y (%)<input id="y" type="number" min="0" max="100"></label><label id="widthControl">Text width (%)<input id="width" type="number" min="5" max="100" step="0.25"></label>
        <label id="geometryWidth">Width (%)<input id="shapeWidth" type="number" min="1" max="100" step="0.25"></label>
        <label id="geometryHeight">Height (%)<input id="shapeHeight" type="number" min="0.1" max="100" step="0.1"></label>
        <label id="geometryStroke">Line weight<input id="stroke" type="number" min="0.5" max="8" step="0.5"></label>
        <label id="geometryRadius">Corner radius<input id="radius" type="number" min="0" max="40"></label></div></details></div>
      <div class="section"><div class="row"><label class="grow"><span class="caption">Add field</span><select id="kind"></select></label><button id="add">Add field</button></div></div>
    </aside>
  </div>
  <div class="footer"><div class="destination"><label id="destination"><span class="caption">Use for</span><select id="target"></select></label><p id="assignment"></p><button id="clear">Clear assignment</button></div><div class="save-actions"><button id="save">Save to library only</button><button id="apply"><span id="applyLabel"></span></button></div></div>
  <p aria-live="polite" role="status" id="status"></p>`;
  const el=id=>root.getElementById(id);
  const option=(value,label)=>new Option(label,value);
  let library=initial.library, id="", revision=0, layout=startLayout(), index=0, dirty=false, busy=false, drag;
  for(const [key,name] of Object.entries(names)) el("kind").add(option(key,name));
  for(const target of initial.targets) el("target").add(option(target.key,target.label));
  const currentTargets=()=>initial.targets.find(t=>t.key===el("target").value)?.ids??[];
  let stockValid=true, saved=false;
  const canvasHeight=()=>{
    if(!layout.paper)return layout.height;
    const area=templateArea(layout.paper);
    return 400*area.height/area.width;
  };
  if(initial.onLoadStock)el("shape").parentElement.style.display="none";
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
    stockValid=true;initial.onLoadStock?.(templateStock(layout));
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
    const paper=layout.paper;
    stage.style.setProperty("--label-ratio",String(paper ? paper.width/paper.height : 400/canvasHeight()));
    const margins=paper ? templateArea(paper).margins : [0,0,0,0];
    drawing.style.margin=paper ? margins.map(n=>100*n/paper.width+"%").join(" ") : "";
    stage.style.setProperty("--zoom",String(zoom));
    const svg=renderDesign(layout,preview.values,preview.qr,[...selected],canvasHeight());
    const lines=guides.map(({axis,value})=>axis==="x"
      ? '<line x1="'+value+'" x2="'+value+'" y1="0" y2="100%"/>'
      : '<line x1="0" x2="400" y1="'+value+'" y2="'+value+'"/>').join("");
    drawing.innerHTML=lines?svg.slice(0,-6)+'<g pointer-events="none" stroke="#b53998" stroke-width="1">'+lines+'</g></svg>':svg;
    el("overflow").hidden=!drawing.querySelector("[data-overflow]");
    el("zoom").textContent=Math.round(zoom*100)+"%";
  }
  const titleField=()=>layout.fields.find(f=>f.title && !f.shape) ??
    layout.fields.find(f=>f.kind==="name") ?? layout.fields.find(f=>f.kind==="part");
  const shapeButtons=root.querySelectorAll("button[data-shape]");
  function controls(){
    const f=layout.fields[index], single=selected.size===1;
    const movable=selected.size>0 && [...selected].every(i=>!layout.fields[i].locked);
    const title=titleField(), shape=f?.shape;
    el("titleSource").value=title?.kind??"";
    el("titleSource").disabled=busy||!!title?.locked||(!title && layout.fields.length>=32);
    for(const button of shapeButtons)button.disabled=busy||layout.fields.length>=32;
    el("geometryWidth").hidden=!single||!shape||shape==="vertical";
    el("geometryHeight").hidden=!single||!shape||shape==="horizontal";
    el("geometryStroke").hidden=!single||!shape;
    el("geometryRadius").hidden=!single||shape!=="border";
    el("sizeControl").hidden=!!shape;
    if(shape){
      el("shapeWidth").value=f.width/4;
      el("shapeHeight").value=Number((f.heightFraction*100).toFixed(2));
      el("stroke").value=f.stroke;
      el("radius").value=f.radius;
    }
    el("field").replaceChildren(...layout.fields.map((v,i)=>option(i,(i+1)+". "+fieldName(v)+(v.locked?" · locked":"")+(v.kind==="text"&&v.text?" · "+v.text:""))));
    el("field").selectedIndex=index;
    el("shape").value=layout.height;
    el("widthControl").hidden=!single||!!shape||f?.kind==="qr";
    el("width").disabled=busy||!single||!movable;
    if(single && f.kind!=="qr"){
      const right=400-fieldBox(f,canvasHeight(),preview.values,measure).x;
      el("width").max=String(right/4);
      el("width").value=f.width==null?"":String(f.width/4);
      el("width").placeholder="Auto";
    }
    el("size").min=f?.kind==="qr"?24:8; el("size").max=f?.kind==="qr"?180:72;
    el("size").value=f?.size??""; el("x").value=f?Math.round(f.x*100):""; el("y").value=f?Math.round(f.y*100):"";
    for(const id of ["x","y","size","value","source","bold","edit","shapeWidth","shapeHeight","stroke","radius"])el(id).disabled=busy||!single||!movable;
    el("custom").hidden=!single||!!shape||f?.kind!=="text";el("value").value=f?.text??"";
    el("binding").hidden=!single||!!shape||f?.kind==="qr";el("source").value=f?.kind??"";
    el("bold").hidden=!single||!!shape||f?.kind==="qr";el("bold").setAttribute("aria-pressed",String(!!f?.bold));
    el("edit").hidden=!single||!!shape||f?.kind==="qr";
    el("edit").textContent=f?.kind==="text"?"Edit text":"Edit as custom text";
    const unlock=el("canvasUnlock");
    unlock.hidden=!selected.size||movable;
    unlock.disabled=busy;
    unlock.textContent=single && f?.locked ? "Unlock "+fieldName(f) : "Unlock selected fields";
    el("remove").disabled=el("centerX").disabled=el("centerY").disabled=busy||!movable;
    el("lock").disabled=busy||!selected.size;el("lockLabel").textContent=selected.size&&!movable?"Unlock":"Lock";
    el("duplicate").disabled=busy||!selected.size||layout.fields.length+selected.size>32;
    el("add").disabled=busy||layout.fields.length===32;
    el("multi").setAttribute("aria-pressed",String(multi));
    el("undo").disabled=busy||!undoStack.length;el("redo").disabled=busy||!redoStack.length;
    const ids=currentTargets(),hasTarget=ids.length>0;
    el("destination").style.display=hasTarget?"grid":"none";el("save").hidden=!hasTarget&&!initial.onUseForPrinting;
    el("applyLabel").textContent=(hasTarget||initial.onUseForPrinting)?"Save for printing":"Save to library";
    el("save").textContent=saved && !dirty ? "✓ Saved" : "Save to library only";
    const invalid=!stockValid||!layout.fields.length||!el("name").value.trim();
    el("save").disabled=busy||invalid||(!dirty&&!!id);
    el("apply").disabled=busy||invalid||(!hasTarget&&!initial.onUseForPrinting&&!dirty&&!!id);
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
    stockValid=true;saved=false;
    if(initial.onLoadStock){
      layout.paper=templateStock(layout);
      if(!record){
        layout.fields[0]={...layout.fields[0],size:172,x:0,y:.1};
        layout.fields[1]={...layout.fields[1],x:.45,size:24,bold:true};
        layout.fields[2]={...layout.fields[2],x:.45,size:20,bold:true};
      }
      initial.onLoadStock(layout.paper);
    }
    index=0;selected=new Set([0]);dirty=!!(initial.onLoadStock && record && !record.layout.paper);typing="";undoStack.length=redoStack.length=0;
    inline.hidden=true;inlineIndex=null;el("name").value=record?.name??"My label";baseline=dirty?"":contents();
    el("library").replaceChildren(option("","New template"),...library.templates.map(t=>option(t.id,t.name)));
    el("library").value=id;el("status").textContent="";controls();
  }
  function changed(){saved=false;dirty=baseline!==contents();el("status").textContent="";controls();}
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
  for(const button of shapeButtons)button.onclick=()=>edit(()=>{
    const shape=button.dataset.shape;
    // A blank text fallback keeps the rest of the layout printable by older clients.
    const field={kind:"text",text:"",size:20,shape,stroke:2,radius:8,width:384,heightFraction:.92,
      x:shape==="vertical"?.5:.02,y:shape==="horizontal"?.74:.04};
    layout.fields.unshift(field);index=0;selected=new Set([0]);
  });
  el("titleSource").add(option("","Choose a field"));
  el("titleSource").options[0].disabled=true;
  for(const kind of ["name","part","barcode","category","space","quantity","text"])
    el("titleSource").add(option(kind,kind==="name"?"Item name":names[kind]));
  el("titleSource").onchange=()=>edit(()=>{
    const kind=el("titleSource").value;
    let field=titleField();
    if(!field){
      field={kind,x:.08,y:.08,size:23,text:""};layout.fields.push(field);
    }
    field.title=true;field.kind=kind;
    if(kind==="text"&&!field.text)field.text="Your text";
    index=layout.fields.indexOf(field);selected=new Set([index]);
  });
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
    const field=layout.fields[index];
    inlineIndex=index;
    inline.value=field.kind==="text"?field.text:String(preview.values[field.kind]??"").slice(0,200);
    el("inlineHint").hidden=field.kind==="text";
    inline.hidden=false;
    const svg=drawing.firstElementChild,matrix=svg.getScreenCTM(), rect=stage.getBoundingClientRect();
    const left=clamp(matrix.a*b.x+matrix.e-rect.left,0,Math.max(0,rect.width-90));
    inline.style.left=left+"px";inline.style.top=clamp(matrix.d*b.y+matrix.f-rect.top,0,Math.max(0,rect.height-32))+"px";
    inline.style.height=Math.min(rect.height,Math.max(44,b.height*matrix.d))+"px";
    inline.style.width=Math.min(rect.width-left,Math.max(90,b.width*matrix.a))+"px";
    inline.focus();inline.select();
  }
  function finishText(commit){
    if(inlineIndex===null)return;
    const field=layout.fields[inlineIndex];
    inlineIndex=null;inline.hidden=true;el("inlineHint").hidden=true;
    const original=field.kind==="text"?field.text:String(preview.values[field.kind]??"").slice(0,200);
    if(commit && inline.value!==original)edit(()=>{field.kind="text";field.text=inline.value;});
  }
  inline.onblur=()=>finishText(true);
  inline.onkeydown=e=>{
    if(!e.isComposing && ((e.key==="Enter"&&!e.shiftKey)||e.key==="Escape")){e.preventDefault();e.stopPropagation();finishText(e.key==="Enter");stage.focus();}
  };
  el("edit").onclick=beginText;
  el("multi").onclick=()=>{multi=!multi;controls();};
  el("canvasUnlock").onclick=()=>el("lock").click();
  el("lock").onclick=()=>edit(()=>{const lock=[...selected].every(i=>!layout.fields[i].locked);for(const i of selected)layout.fields[i].locked=lock;});
  function duplicate(){
    if(el("duplicate").disabled)return;
    edit(()=>{
      const copies=[...selected].sort((a,b)=>a-b).map(i=>({...layout.fields[i],locked:false,title:false}));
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
  for(const [control,key,factor] of [["shapeWidth","width",4],["shapeHeight","heightFraction",.01],["stroke","stroke",1],["radius","radius",1]]){
    const input=el(control);
    input.onchange=()=>{
      if(!Number.isFinite(input.valueAsNumber)){controls();return;}
      edit(()=>{const f=layout.fields[index];f[key]=clamp(input.valueAsNumber,Number(input.min),Number(input.max))*factor;constrain(f);});
    };
  }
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
    const i=index, field=layout.fields[i];
    // Auto-width text reflows into the remaining space as it moves right.
    const right=selected.size===1 && field.kind!=="qr" && field.width==null ? all[i].x+20 : b.right;
    dx=clamp(dx,-b.left,400-right);dy=clamp(dy,-b.top,h-b.bottom);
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
    const group=e.target.closest("[data-field],[data-handles-for]");
    if(!group){
      setSelection([]);drag={id:e.pointerId,pan:true,x:e.clientX,y:e.clientY,left:view.scrollLeft,top:view.scrollTop};lastTap=null;return;
    }
    const i=Number(group.dataset.field??group.dataset.handlesFor),corner=e.target.closest("[data-corner]")?.dataset.corner;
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
      if(f.shape){
        const h=canvasHeight();
        if(f.shape!=="vertical"){
          f.width=clamp(b.width+(west?-dx:dx),4,west?b.x+b.width:400-b.x);
          f.x=(west?b.x+b.width-f.width:b.x)/400;
        }
        if(f.shape!=="horizontal"){
          const next=clamp(b.height+(north?-dy:dy),Math.min(4,b.height),north?b.y+b.height:h-b.y);
          f.heightFraction=next/h;f.y=(north?b.y+b.height-next:b.y)/h;
        }
      }else{
        const ratio=1+((west?-dx:dx)*b.width+(north?-dy:dy)*b.height)/(b.width*b.width+b.height*b.height);
        f.size=clamp(drag.size*ratio,Number(el("size").min),Number(el("size").max));
        const scale=f.size/drag.size;
        if(f.kind!=="qr")f.width=clamp(b.width*scale,20,west?b.x+b.width:400-b.x);
        f.x=(west?b.x+b.width*(1-scale):b.x)/400;f.y=(north?b.y+b.height*(1-scale):b.y)/canvasHeight();constrain(f);
      }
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
  // The native double-click selection must not replace the inline text selection.
  stage.ondblclick=e=>{if(e.target!==inline)e.preventDefault();};
  stage.onpointerup=e=>end(e);stage.onpointercancel=e=>end(e,true);
  stage.onlostpointercapture=e=>{if(pointers.has(e.pointerId))end(e,true);};
  const sampleCount=initial.sampleCount??1;
  function sampleControls(){
    el("samples").hidden=sampleCount<2;
    el("prev").disabled=sampleIndex===0||busy;el("next").disabled=sampleIndex>=sampleCount-1||busy;
    el("sampleCount").textContent=(sampleIndex+1)+" / "+sampleCount;
    el("sample").textContent=el("sample").title=preview.values.name||"Item";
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
    if(busy)return;busy=true;root.querySelectorAll("input,textarea,select,button").forEach(v=>v.disabled=true);el("stage").inert=true;host.querySelector("[slot=stock]")?.setAttribute("inert","");
    const targets=currentTargets();
    let wrote=false;
    try{
      if(type!=="clear" && (dirty||!id)){
        const recordId=id||crypto.randomUUID?.()||"10000000-1000-4000-8000-100000000000".replace(/[018]/g,c=>(Number(c)^crypto.getRandomValues(new Uint8Array(1))[0]&15>>Number(c)/4).toString(16));
        library=await perform({action:"save",id:recordId,name:el("name").value.trim(),layout,revision});
        load(library.templates.find(t=>t.id===recordId));
        saved=true;wrote=true;
      }
      if(type!=="save" && targets.length){
        library=await perform({action:"apply",id:type==="clear"?null:id,targets});
        const scope=el("target").selectedOptions[0].textContent;
        el("status").textContent=type==="clear"?"Assignment cleared.":"Ready to print · "+el("name").value+" · "+scope;
      }else el("status").textContent="Saved to your template library.";
      if(type==="apply" && id && !disposed)initial.onUseForPrinting?.(id,layout);
    }catch(e){el("status").textContent=wrote?"Template saved. Applying it failed. Select Save for printing to retry.":e.message||"Could not sync changes. Try again.";}
    finally{busy=false;root.querySelectorAll("input,textarea,select,button").forEach(v=>v.disabled=false);el("stage").inert=false;host.querySelector("[slot=stock]")?.removeAttribute("inert");sampleControls();controls();}
  }
  for(const type of ["save","apply","clear"])el(type).onclick=()=>action(type);
  load(library.templates.find(t=>t.id===(initial.active??library.assignments[currentTargets()[0]])));
  return {setStock(paper){
    if(busy)return;
    stockValid=validStock(paper);
    if(!stockValid){saved=false;controls();return;}
    edit(()=>{layout.paper=paper;layout.height=paper.width===paper.height?400:paper.width>paper.height?200:600;},"paper");
  },dirty:()=>dirty,busy:()=>busy,dispose:()=>{disposed=true;sampleRequest++;stage.onpointermove=null;inline.onblur=null;}};
}
export {createDesigner, renderDesign, validLayout, templateStock, templateArea};
