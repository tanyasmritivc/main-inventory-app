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
function renderDesign(layout,values,qr,selected=-1) {
  if(!validLayout(layout)) throw new Error("Invalid label layout");
  const ctx=typeof CanvasRenderingContext2D!=="undefined"?document.createElement("canvas").getContext("2d"):null;
  const fields=layout.fields.map((f,index)=>{
    const {x,y}=bounds(f,layout.height);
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
  return '<svg xmlns="http://www.w3.org/2000/svg" width="400" height="'+layout.height+'" viewBox="0 0 400 '+layout.height+'" role="img" aria-label="Label preview"><rect width="100%" height="100%" fill="white"/>'+fields.join("")+'</svg>';
}
function createDesigner(host, initial, perform) {
  const root=host.attachShadow({mode:"open"});
  root.innerHTML=`<style>
  :host{display:block;color:inherit;font:14px/1.4 system-ui,sans-serif;color-scheme:light dark}
  *{box-sizing:border-box} .bar,.controls{display:flex;align-items:end;gap:8px;flex-wrap:wrap}
  label{display:grid;gap:3px;font-size:13px}button,select,input{font:inherit;color:inherit;border:1px solid #8888;border-radius:7px;background:Canvas;padding:7px 10px;min-height:36px;max-width:100%}
  button{cursor:pointer}button:disabled{opacity:.5}button.primary{background:CanvasText;color:Canvas}
  .stage{width:min(100%,440px,calc(40vh * var(--label-ratio)));margin:14px auto;background:white;outline:1px solid #8888;border-radius:3px;line-height:0;touch-action:none}
  .stage>svg{display:block;width:100%;height:auto}
  [data-field]{cursor:move}.controls{padding-block:6px}.wide{flex:1 1 140px}.number{width:65px}
  .actions{border-top:1px solid #8885;margin-top:12px;padding-top:10px}p{margin:5px 0} [role=status]:empty{display:none}
  </style>
  <div class="bar"><label class="wide">Template<select id="library"></select></label><button id="new">New</button><button id="copy">Duplicate</button></div>
  <div class="controls"><label class="wide">Template name<input id="name" maxlength="80"></label><label>Shape<select id="shape"><option value="200">Landscape</option><option value="400">Square</option><option value="600">Portrait</option></select></label></div>
  <div class="stage" id="stage"></div>
  <div class="controls"><label class="wide">Selected field<select id="field"></select></label><label>Add field<select id="kind"></select></label><button id="add">Add</button><button id="remove">Remove</button></div>
  <div class="controls"><label class="wide" id="custom">Text<input id="value" maxlength="200"></label><label>Size<input class="number" id="size" type="number"></label><label>X (%)<input class="number" id="x" type="number" min="0" max="100"></label><label>Y (%)<input class="number" id="y" type="number" min="0" max="100"></label></div>
  <div class="bar actions"><button id="save" class="primary">Save template</button><label class="wide">Apply to<select id="target"></select></label><button id="apply">Apply template</button><button id="clear">Clear assignment</button></div>
  <p id="assignment"></p><p aria-live="polite" role="status" id="status"></p>`;
  const el=id=>root.getElementById(id);
  const option=(value,label)=>new Option(label,value);
  let library=initial.library, id="", revision=0, layout=startLayout(), index=0, dirty=false, busy=false, drag;
  for(const [key,name] of Object.entries(names)) el("kind").add(option(key,name));
  for(const target of initial.targets) el("target").add(option(target.key,target.label));
  const currentTargets=()=>initial.targets.find(t=>t.key===el("target").value)?.ids??[];
  function paint(){
    const stage=el("stage");
    stage.style.setProperty("--label-ratio",String(400/layout.height));
    // Keep the pressed SVG node alive throughout the gesture, including touch capture.
    if(drag){
      for(const group of stage.querySelectorAll("[data-field]")){
        const i=Number(group.dataset.field),p=bounds(layout.fields[i],layout.height);
        group.setAttribute("transform","translate("+p.x+" "+p.y+")");
        group.lastElementChild.setAttribute("stroke",index===i?"#2876cc":"none");
      }
    }else stage.innerHTML=renderDesign(layout,initial.values,initial.qr,index);
  }
  function controls(){
    const f=layout.fields[index];
    el("field").replaceChildren(...layout.fields.map((v,i)=>option(i,(i+1)+". "+names[v.kind]+(v.kind==="text"&&v.text?" · "+v.text:""))));
    el("field").value=index; el("size").min=f.kind==="qr"?24:8; el("size").max=f.kind==="qr"?180:72;
    el("size").value=f.size; el("x").value=Math.round(f.x*100); el("y").value=Math.round(f.y*100);
    el("custom").style.display=f.kind==="text"?"grid":"none"; el("value").value=f.text;
    el("remove").disabled=layout.fields.length===1; el("add").disabled=layout.fields.length===32;
    el("save").disabled=busy||!dirty||!el("name").value.trim();
    el("apply").disabled=busy||dirty||!id||!currentTargets().length;
    el("clear").disabled=busy||!currentTargets().some(k=>library.assignments[k]);
    const ids=currentTargets(), used=new Set(ids.map(k=>library.assignments[k]??""));
    const current=library.templates.find(t=>used.has(t.id));
    el("assignment").textContent=!ids.length?"Select items or a Space to apply a saved template.":
      used.size>1?"Selection uses multiple assignments.":current?"Assigned template · "+current.name:
      ids[0].startsWith("item:")?"These items use their Space default.":"This Space uses the standard layout.";
    paint();
  }
  function load(record){
    id=record?.id??"";revision=record?.revision??0;layout=record?JSON.parse(JSON.stringify(record.layout)):startLayout();
    index=0;dirty=!record;el("name").value=record?.name??"My label";el("shape").value=layout.height;
    el("library").replaceChildren(option("","New template"),...library.templates.map(t=>option(t.id,t.name)));
    el("library").value=id;controls();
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
  el("name").oninput=changed; el("target").onchange=controls;el("field").onchange=()=>{index=Number(el("field").value);controls();};
  const constrain=f=>{const p=bounds(f,layout.height);f.x=p.x/400;f.y=p.y/layout.height;};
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
    index=Number(group.dataset.field);const f=layout.fields[index], p=point(e);drag={id:e.pointerId,dx:p.x-f.x*400,dy:p.y-f.y*layout.height};
    controls();};
  const gestures=new AbortController();
  window.addEventListener("pointermove",e=>{if(!drag || drag.id!==e.pointerId || !e.buttons)return;const p=point(e),f=layout.fields[index];
    f.x=(p.x-drag.dx)/400;f.y=(p.y-drag.dy)/layout.height;constrain(f);changed();},{signal:gestures.signal});
  for(const event of ["pointerup","pointercancel","blur"])window.addEventListener(event,()=>{drag=null;},{signal:gestures.signal});
  async function action(type){
    if(busy)return;busy=true;root.querySelectorAll("input,select,button").forEach(v=>v.disabled=true);el("stage").inert=true;
    try{
      const recordId=id||(crypto.randomUUID?.()??"10000000-1000-4000-8000-100000000000".replace(/[018]/g,c=>(Number(c)^crypto.getRandomValues(new Uint8Array(1))[0]&15>>Number(c)/4).toString(16)));
      library=await perform(type==="save"?{action:type,id:recordId,name:el("name").value.trim(),layout,revision}:
        {action:"apply",id:type==="clear"?null:id,targets:currentTargets()});
      if(type==="save")load(library.templates.find(t=>t.id===recordId));
      el("status").textContent=type==="save"?"Template saved.":type==="clear"?"Assignment cleared.":"Template applied.";
    }catch(e){el("status").textContent=e.message||"Could not save changes. Try again.";}
    finally{busy=false;root.querySelectorAll("input,select,button").forEach(v=>v.disabled=false);el("stage").inert=false;controls();}
  }
  for(const type of ["save","apply","clear"])el(type).onclick=()=>action(type);
  load(library.templates.find(t=>t.id===(initial.active??library.assignments[currentTargets()[0]]))??library.templates[0]);
  return {dirty:()=>dirty,busy:()=>busy,dispose:()=>gestures.abort()};
}
export {createDesigner, renderDesign, validLayout};
