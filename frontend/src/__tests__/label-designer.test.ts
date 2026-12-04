/** @jest-environment jsdom */
import {createDesigner,renderDesign,type Change,type Library} from "@/lib/label-design";
import {assigned} from "@/lib/label-library";
import {fireEvent,waitFor} from "@testing-library/dom";

test("edit custom text and position, save, apply to a Space, then override one item",async()=>{
  const host=document.createElement("div");
  const library:Library={templates:[],assignments:{}};
  const qr={viewBox:"0 0 10 10",body:'<path d="M1 1h1v1z"/>'};
  async function perform(change:Change){
    if(change.action==="save")library.templates.push({...change,revision:1});
    else for(const key of change.targets)if(change.id)library.assignments[key]=change.id;else delete library.assignments[key];
    return library;
  }
  createDesigner(host,{qr,library,values:{name:"Fastener",space:"Haas"},targets:[
    {key:"space",label:"Haas",ids:["space:s"]},{key:"items",label:"Selected items",ids:["item:a"]}
  ]},perform);
  const control=(id:string)=>host.shadowRoot!.getElementById(id) as HTMLInputElement;
  fireEvent.change(control("kind"),{target:{value:"text"}});control("add").click();
  fireEvent.input(control("value"),{target:{value:"<Rack 2>"}});
  fireEvent.change(control("x"),{target:{value:"25"}});
  control("save").click();await waitFor(()=>expect(control("apply").disabled).toBe(false));
  control("apply").click();await waitFor(()=>expect(library.assignments["space:s"]).toBeTruthy());
  const original=assigned(library,"b","s")!;
  const output=renderDesign(original.layout,{name:"Actual item",space:"Haas"},qr);
  expect(output).toContain("Actual item");expect(output).toContain("&lt;Rack 2&gt;");expect(output).toContain("translate(100 ");
  control("copy").click();control("save").click();await waitFor(()=>expect(library.templates).toHaveLength(2));
  fireEvent.change(control("target"),{target:{value:"items"}});control("apply").click();
  await waitFor(()=>expect(assigned(library,"a","s")?.id).toBe(library.templates[1].id));
  expect(assigned(library,"b","s")).toBe(original);
  control("clear").click();await waitFor(()=>expect(assigned(library,"a","s")).toBe(original));
});

test("one action saves a portrait design and retries an interrupted assignment without duplicating it", async () => {
  const host = document.createElement("div");
  const library:Library = {templates:[],assignments:{}};
  const changes:string[] = [];
  const next=jest.fn();
  const editor = createDesigner(host,{onUseForPrinting:next,library,values:{name:"Bolt"},qr:{viewBox:"0 0 10 10",body:""},targets:[{key:"items",label:"Selected items",ids:["item:a","item:b"]}]},async change => {
    changes.push(change.action);
    if(change.action === "save") library.templates.push({...change,revision:1});
    else {
      if(changes.length === 2) throw Error("offline");
      for(const key of change.targets) library.assignments[key] = change.id!;
    }
    return library;
  });
  const control=(id:string)=>host.shadowRoot!.getElementById(id) as HTMLButtonElement;
  fireEvent.change(control("shape"),{target:{value:"600"}});
  fireEvent.change(control("x"),{target:{value:"28"}});
  control("apply").click();
  await waitFor(()=>expect(control("status").textContent).toMatch(/Applying it failed/));
  expect(next).not.toHaveBeenCalled();
  control("apply").click();
  await waitFor(()=>expect(control("status").textContent).toMatch(/Ready to print/));
  expect(changes).toEqual(["save","apply","apply"]);
  const saved=library.templates[0];
  expect(next).toHaveBeenCalledWith(saved.id,saved.layout);
  expect(saved.layout.height).toBe(600);
  expect(saved.layout.fields[0].x).toBe(.28);
  expect(library.assignments).toEqual({"item:a":saved.id,"item:b":saved.id});
  editor.dispose();
});

test("field editing, keyboard undo, locks, duplication, empty drafts and item previews", async () => {
  const host=document.body.appendChild(document.createElement("div"));
  const qr={viewBox:"0 0 9 9",body:"<rect/>"};
  const library:Library={templates:[],assignments:{}};
  const changes:Change[]=[];
  const editor=createDesigner(host,{library,qr,values:{name:"Washer"},targets:[],sampleCount:2,
    sampleAt:async()=>({values:{name:"Long cap screw"},qr:{viewBox:"0 0 12 12",body:"<path/>"}})},async c=>{
    changes.push(c);if(c.action==="save")library.templates.push({...c,revision:1});return library;
  });
  const control=(id:string)=>host.shadowRoot!.getElementById(id) as HTMLInputElement;
  const select=(id:string,value:string)=>fireEvent.change(control(id),{target:{value}});
  const stage=control("stage"), key=(k:string,more={})=>fireEvent.keyDown(stage,{key:k,...more});
  select("field","1");control("bold").click();key("d",{ctrlKey:true});
  expect(control("field").children).toHaveLength(4);
  key("Backspace");expect(control("field").children).toHaveLength(3);
  key("z",{metaKey:true});expect(control("field").children).toHaveLength(4);
  control("lock").click();key("Delete");expect(control("field").children).toHaveLength(4);
  control("lock").click();select("source","part");select("source","text");
  fireEvent.input(control("value"),{target:{value:"Rack 3"}});
  fireEvent.keyDown(control("value"),{key:"Backspace"});
  expect(control("field").children).toHaveLength(4);
  key("ArrowDown",{shiftKey:true});const pos=control("y").value;
  key("z",{ctrlKey:true});expect(control("y").value).not.toBe(pos);
  key("z",{ctrlKey:true,shiftKey:true});expect(control("y").value).toBe(pos);
  control("in").click();expect(control("zoom").textContent).toBe("125%");
  control("next").click();await waitFor(()=>expect(stage.textContent).toContain("Long cap screw"));
  expect(control("drawing").innerHTML).toContain('viewBox="0 0 12 12"');
  control("apply").click();await waitFor(()=>expect(changes).toHaveLength(1));
  const saved=library.templates[0].layout;
  expect(saved.fields[3]).toMatchObject({kind:"text",text:"Rack 3",bold:true});
  expect(renderDesign(saved,{name:"Bolt"},qr)).not.toMatch(/data-corner|Select multiple|stroke="#2876cc"/);
  for(let i=0;i<4;i++){select("field","0");key("Delete");}
  expect(control("apply").disabled).toBe(true);
  key("z",{ctrlKey:true});expect(control("field").children).toHaveLength(1);
  editor.dispose();host.remove();
});

test("larger type reflows inside its box and prints each line at the chosen size",()=>{
  const qr={viewBox:"0 0 10 10",body:""};
  const field={kind:"name" as const,x:0,y:0,size:10,width:100,text:""};
  function lines(size:number, value:string, editing=false){
    const svg=renderDesign({height:200,fields:[{...field,size}]},{name:value},qr,editing?[0]:-1);
    const doc=new DOMParser().parseFromString(svg,"image/svg+xml");
    expect(doc.querySelector("text")?.getAttribute("font-size")).toBe(String(size));
    return Array.from(doc.querySelectorAll("tspan"),t=>[t.textContent,t.getAttribute("y")]);
  }
  expect(lines(10,"Rack one Rack two")).toHaveLength(2);
  const large=lines(24,"Rack one Rack two");
  expect(large.map(l=>l[0])).toEqual(["Rack","one","Rack","two"]);
  expect(large).toEqual(lines(24,"Rack one Rack two",true));
  expect(large.map(l=>l[1])).toEqual(["24","54","84","114"]);
  expect(lines(20,"A\n\n123456789").map(l=>l[0])).toEqual(["A","","12345678","9"]);
});

test("a designer with no items can save to the library and hand the saved layout back to the print page",async()=>{
  const host=document.createElement("div");
  const library:Library={templates:[],assignments:{}};
  const next=jest.fn();
  createDesigner(host,{library,qr:{viewBox:"0 0 10 10",body:""},values:{},targets:[],onUseForPrinting:next},async change=>{
    if(change.action==="save")library.templates.push({...change,revision:1});
    return library;
  });
  const button=(id:string)=>host.shadowRoot!.getElementById(id) as HTMLButtonElement;
  button("save").click();
  await waitFor(()=>expect(button("save").textContent).toBe("✓ Saved"));
  expect(next).not.toHaveBeenCalled();
  button("apply").click();
  await waitFor(()=>expect(next).toHaveBeenCalledWith(library.templates[0].id,library.templates[0].layout));
});

test("saves editable dividers and a frame with a title bound separately for each printed item", async () => {
  const host = document.createElement("div");
  const library:Library = {templates:[],assignments:{}};
  const qr = {viewBox:"0 0 1 1",body:""};
  createDesigner(host,{library,qr,values:{name:"Screw",part:"PN-F118"},targets:[]}, async change => {
    if (change.action==="save") library.templates.push({...change,revision:1});
    return library;
  });
  const root=host.shadowRoot!;
  const control=(id:string)=>root.getElementById(id) as HTMLInputElement;
  const set=(id:string,value:string)=>fireEvent.change(control(id),{target:{value}});
  set("titleSource","part");
  control("duplicate").click();
  for(const shape of ["border","horizontal","vertical"]){
    (root.querySelector('[data-shape="'+shape+'"]') as HTMLButtonElement).click();
    set("stroke","3");
  }
  set("shapeHeight","60");
  control("undo").click();
  expect(control("shapeHeight").value).toBe("92");
  control("redo").click();
  control("apply").click();
  await waitFor(()=>expect(library.templates).toHaveLength(1));
  const {layout}=library.templates[0];
  expect(layout.fields[0]).toMatchObject({shape:"vertical",stroke:3,heightFraction:.6});
  for(const part of ["PN-F118","PN-F119",""]){
    const svg=new DOMParser().parseFromString(renderDesign(layout,{name:"Screw",part},qr),"image/svg+xml");
    expect(Array.from(svg.querySelectorAll("tspan")).filter(t=>part && t.textContent===part)).toHaveLength(part?2:0);
    expect(svg.documentElement.textContent).not.toContain("Screw");
    expect(svg.querySelector('[data-field="2"] rect')?.getAttribute("rx")).toBe("8");
    expect(svg.querySelector('[data-field="1"] rect')?.getAttribute("height")).toBe("3");
    expect(svg.querySelector('[data-field="0"] rect')?.getAttribute("width")).toBe("3");
    expect(svg.querySelector("[data-corner]")).toBeNull();
  }
});
