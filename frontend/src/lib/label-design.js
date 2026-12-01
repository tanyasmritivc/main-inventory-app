// Shared with the offline Flutter editor in mobile/assets/labels/label-design.js.
// Layout coordinates are fractions of the canvas. Font and QR sizes use a 400-unit width.
const names = {qr:"QR code", name:"Name", part:"Part number", space:"Space", quantity:"Quantity", category:"Category", barcode:"Barcode", text:"Custom text"};
const clamp = (v,min,max) => Math.max(min,Math.min(max,v));
const escape = value => String(value ?? "").replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const startLayout = () => ({height:200,fields:[
  {kind:"qr",x:.03,y:.18,size:126,text:""},
  {kind:"name",x:.39,y:.29,size:23,text:""},
  {kind:"space",x:.39,y:.54,size:16,text:""}
]});
function validLayout(layout) {
  return layout && [200,400,600].includes(layout.height) && Array.isArray(layout.fields) && layout.fields.length>0 && layout.fields.length<=32 &&
    layout.fields.every(f=>f && Object.hasOwn(names,f.kind) && [f.x,f.y].every(n=>Number.isFinite(n)&&n>=0&&n<=1) &&
      Number.isFinite(f.size)&&f.size>=8&&f.size<=180 && typeof f.text==="string"&&f.text.length<=200);
}
function bounds(f,height) {
  return {x:clamp(f.x*400,0,400-(f.kind==="qr"?f.size:20)),y:clamp(f.y*height,0,height-(f.kind==="qr"?f.size:f.size*1.25))};
}
function renderDesign(layout,values,qr,selected=-1,canvasHeight=layout.height) {
  if(!validLayout(layout)) throw new Error("Invalid label layout");
  const ctx=typeof CanvasRenderingContext2D!=="undefined"?document.createElement("canvas").getContext("2d"):null;
  const fields=layout.fields.map((field,index)=>{
    const f={...field,size:Math.min(field.size,field.kind==="qr"?canvasHeight:canvasHeight/1.25)};
    const {x,y}=bounds(f,canvasHeight);
    const value=f.kind==="text"?f.text:(values[f.kind]??"");
    const available=400-x;
    if(ctx) ctx.font=f.size+"px Arial";
    const measured=ctx?ctx.measureText(value).width:value.length*f.size*.6;
    const font=f.size*Math.min(1,available/Math.max(1,measured));
    const width=f.kind==="qr"?f.size:Math.min(available,Math.max(16,measured));
    const height=f.kind==="qr"?f.size:f.size*1.25;
    const art=f.kind==="qr"?'<svg width="'+f.size+'" height="'+f.size+'" viewBox="'+qr.viewBox+'">'+qr.body+'</svg>':
      '<text x="0" y="'+font+'" font-family="Arial, sans-serif" font-size="'+font+'" fill="#111">'+escape(value)+'</text>';
    return '<g transform="translate('+x+' '+y+')" data-field="'+index+'">'+art+
      (selected>=0?'<rect width="'+width+'" height="'+height+'" fill="transparent" stroke="'+(index===selected?'#2876cc':'none')+'" stroke-dasharray="4 2"/>':'')+'</g>';
  });
  return '<svg xmlns="http://www.w3.org/2000/svg" width="400" height="'+canvasHeight+'" viewBox="0 0 400 '+canvasHeight+'" role="img" aria-label="Label preview"><rect width="100%" height="100%" fill="white"/>'+fields.join("")+'</svg>';
}
function createDesigner(host, initial, perform) {
  const root=host.attachShadow({mode:"open"});
  root.innerHTML=`<style>
  :host{display:block;container-type:inline-size;color:inherit;font:14px/1.45 system-ui,sans-serif;color-scheme:inherit;--line:color-mix(in srgb,currentColor 17%,transparent);--soft:color-mix(in srgb,CanvasText 5%,Canvas)}
  *,*:before,*:after{box-sizing:border-box}label{display:grid;min-width:0;gap:4px;font-size:12px}
  input,select,button{font:inherit;font-size:14px;min-width:0;min-height:36px;border:1px solid var(--line);border-radius:7px;background:Canvas;color:CanvasText;padding:6px 9px}
  select,input{width:100%}button{cursor:pointer;white-space:normal}button:disabled{opacity:.45;cursor:default}
  :focus-visible{outline:2px solid Highlight;outline-offset:2px}
  .row,.library,.footer{display:flex;align-items:end;gap:8px;flex-wrap:wrap}.grow{flex:1 1 120px}
  .library{margin-bottom:14px}.workspace{display:grid;grid-template-columns:minmax(0,1.15fr) minmax(0,1fr);gap:16px;align-items:start}
  .board{background:var(--soft);border:1px solid var(--line);border-radius:10px;padding:12px;min-width:0}
  .board-head{display:flex;align-items:center;justify-content:space-between;gap:8px}.board-head label{display:flex;align-items:center;gap:6px}
  .stage{width:min(100%,440px,calc(40vh * var(--label-ratio)));margin:16px auto 4px;background:white;outline:1px solid #aaa;border-radius:2px;line-height:0;touch-action:none}
  .stage>svg{display:block;width:100%;height:auto}[data-field]{cursor:move}
  .inspector{display:grid;gap:10px}.numbers{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:8px}
  .footer{border-top:1px solid var(--line);padding-top:12px;margin-top:16px}.primary{background:CanvasText;color:Canvas;font-weight:600}
  .links{display:flex;gap:12px;flex-wrap:wrap;margin-top:5px}.links button{padding:2px 0;min-height:30px;border:0;background:transparent;text-decoration:underline;text-underline-offset:3px;font-size:12px}
  p{margin:5px 0 0;font-size:12px}p:empty{display:none}#status button{margin-left:6px}
  @container(max-width:570px){.workspace{grid-template-columns:minmax(0,1fr);gap:12px}.stage{width:min(100%,calc(27vh * var(--label-ratio)))}}
  </style>
  <div class="library"><label class="grow">Template library<select id="library"></select></label><button id="new">New</button><button id="copy">Duplicate</button></div>
  <div class="workspace">
    <section class="board" aria-label="Label preview"><div class="board-head"><strong>Preview</strong><label>Shape<select id="shape"><option value="200">Landscape</option><option value="400">Square</option><option value="600">Portrait</option></select></label></div>
      <div class="stage" id="stage"></div></section>
    <div class="inspector">
      <label>Template name<input id="name" maxlength="80"></label>
      <div class="row"><label class="grow">Selected field<select id="field"></select></label><button id="remove">Remove</button></div>
      <label id="custom">Text<input id="value" maxlength="200"></label>
      <div class="numbers"><label>Size<input id="size" type="number"></label><label>X (%)<input id="x" type="number" min="0" max="100"></label><label>Y (%)<input id="y" type="number" min="0" max="100"></label></div>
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
  function paint(){
    const stage=el("stage");
    stage.style.setProperty("--label-ratio",String(400/canvasHeight()));
    // Keep the pressed SVG node alive throughout the gesture, including touch capture.
    if(drag){
      for(const group of stage.querySelectorAll("[data-field]")){
        const i=Number(group.dataset.field),p=bounds(layout.fields[i],canvasHeight());
        group.setAttribute("transform","translate("+p.x+" "+p.y+")");
        group.lastElementChild.setAttribute("stroke",index===i?"#2876cc":"none");
      }
    }else stage.innerHTML=renderDesign(layout,initial.values,initial.qr,index,canvasHeight());
  }
  function controls(){
    const f=layout.fields[index];
    el("field").replaceChildren(...layout.fields.map((v,i)=>option(i,(i+1)+". "+names[v.kind]+(v.kind==="text"&&v.text?" · "+v.text:""))));
    el("field").value=index; el("size").min=f.kind==="qr"?24:8; el("size").max=f.kind==="qr"?180:72;
    el("size").value=f.size; el("x").value=Math.round(f.x*100); el("y").value=Math.round(f.y*100);
    el("custom").style.display=f.kind==="text"?"grid":"none"; el("value").value=f.text;
    el("remove").disabled=layout.fields.length===1; el("add").disabled=layout.fields.length===32;
    const hasTarget=currentTargets().length>0;
    el("destination").hidden=!hasTarget;el("destination").style.display=hasTarget?"grid":"none";
    el("save").hidden=!hasTarget;
    el("apply").textContent=hasTarget?(dirty||!id?"Save and use for printing":"Use for printing"):"Save to library";
    el("save").disabled=busy||(!dirty&&!!id)||!el("name").value.trim();
    el("apply").disabled=busy||!el("name").value.trim()||(!hasTarget&&!dirty&&!!id);
    el("clear").hidden=!currentTargets().some(k=>library.assignments[k]);el("clear").disabled=busy;
    const ids=currentTargets(), used=new Set(ids.map(k=>library.assignments[k]??""));
    const current=library.templates.find(t=>used.has(t.id));
    el("assignment").textContent=!ids.length?"Select items or a Space to apply a saved template.":
      used.size>1?"Selection uses multiple assignments.":current?"Assigned template · "+current.name:
      ids[0].startsWith("item:")?"Selected items inherit their Space layout.":"This Space uses the standard layout.";
    paint();
  }
  function load(record){
    id=record?.id??"";revision=record?.revision??0;layout=record?JSON.parse(JSON.stringify(record.layout)):startLayout();
    index=0;dirty=false;el("name").value=record?.name??"My label";el("shape").value=layout.height;
    el("library").replaceChildren(option("","New template"),...library.templates.map(t=>option(t.id,t.name)));
    el("library").value=id;el("status").textContent="";controls();
  }
  const changed=()=>{dirty=true;el("status").textContent="";controls();};
  function discard(next){
    if(!dirty){next();return;}
    const notice=el("status");notice.replaceChildren("Discard unsaved changes? ");
    for(const label of ["Keep editing","Discard"]){
      const button=document.createElement("button");button.textContent=label;button.onclick=()=>{notice.replaceChildren();if(label==="Discard")next();};notice.append(button);
    }
  }
  el("library").onchange=()=>{const next=el("library").value;el("library").value=id;discard(()=>load(library.templates.find(t=>t.id===next)));};
  el("new").onclick=()=>discard(()=>load());
  el("copy").onclick=()=>{id="";revision=0;el("library").value="";el("name").value=(el("name").value.slice(0,74)+" copy");changed();};
  el("name").oninput=changed; el("target").onchange=()=>{el("status").textContent="";controls();};el("field").onchange=()=>{index=Number(el("field").value);controls();};
  const constrain=f=>{const p=bounds(f,canvasHeight());f.x=p.x/400;f.y=p.y/canvasHeight();};
  el("shape").onchange=()=>{layout.height=Number(el("shape").value);layout.fields.forEach(constrain);changed();};
  el("add").onclick=()=>{const kind=el("kind").value;layout.fields.push({kind,x:.08,y:.08,size:kind==="qr"?100:20,text:kind==="text"?"Your text":""});index=layout.fields.length-1;changed();};
  el("remove").onclick=()=>{layout.fields.splice(index,1);index=Math.min(index,layout.fields.length-1);changed();};
  el("value").oninput=()=>{layout.fields[index].text=el("value").value;changed();};
  for(const key of ["size","x","y"]) el(key).onchange=()=>{const input=el(key);if(!input.value||!Number.isFinite(input.valueAsNumber)){controls();return;}
    layout.fields[index][key]=clamp(input.valueAsNumber,Number(input.min),Number(input.max))/(key==="size"?1:100);constrain(layout.fields[index]);changed();};
  function point(e){
    const svg=el("stage").firstElementChild, p=svg.createSVGPoint();p.x=e.clientX;p.y=e.clientY;
    return p.matrixTransform(svg.getScreenCTM().inverse());
  }
  el("stage").onpointerdown=e=>{const group=e.target.closest("[data-field]");if(!group)return;e.preventDefault();
    index=Number(group.dataset.field);const f=layout.fields[index], p=point(e);drag={id:e.pointerId,dx:p.x-bounds(f,canvasHeight()).x,dy:p.y-bounds(f,canvasHeight()).y};
    controls();};
  const gestures=new AbortController();
  window.addEventListener("pointermove",e=>{if(!drag || drag.id!==e.pointerId || !e.buttons)return;const p=point(e),f=layout.fields[index];
    f.x=(p.x-drag.dx)/400;f.y=(p.y-drag.dy)/canvasHeight();constrain(f);changed();},{signal:gestures.signal});
  for(const event of ["pointerup","pointercancel","blur"])window.addEventListener(event,()=>{drag=null;},{signal:gestures.signal});
  async function action(type){
    if(busy)return;busy=true;root.querySelectorAll("input,select,button").forEach(v=>v.disabled=true);el("stage").inert=true;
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
    finally{busy=false;root.querySelectorAll("input,select,button").forEach(v=>v.disabled=false);el("stage").inert=false;controls();}
  }
  for(const type of ["save","apply","clear"])el(type).onclick=()=>action(type);
  load(library.templates.find(t=>t.id===(initial.active??library.assignments[currentTargets()[0]])));
  return {dirty:()=>dirty,busy:()=>busy,dispose:()=>gestures.abort()};
}
export {createDesigner, renderDesign, validLayout};
