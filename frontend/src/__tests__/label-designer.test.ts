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
  expect(control("inspector").hidden).toBe(true);
  fireEvent.change(control("kind"),{target:{value:"text"}});
  expect(control("inspector").hidden).toBe(false);
  fireEvent.input(control("value"),{target:{value:"<Rack 2>"}});
  fireEvent.change(control("x"),{target:{value:"25"}});
  control("review").click();
  expect(control("design").hidden).toBe(true);
  control("save").click();await waitFor(()=>expect(control("apply").disabled).toBe(false));
  control("apply").click();await waitFor(()=>expect(library.assignments["space:s"]).toBeTruthy());
  const original=assigned(library,"b","s")!;
  const output=renderDesign(original.layout,{name:"Actual item",space:"Haas"},qr);
  expect(output).toContain("Actual item");expect(output).toContain("&lt;Rack 2&gt;");expect(output).toContain("translate(100 ");
  control("back").click();control("templates").click();
  expect(control("libraryPanel").hidden).toBe(false);
  control("copy").click();control("review").click();control("save").click();await waitFor(()=>expect(library.templates).toHaveLength(2));
  fireEvent.change(control("target"),{target:{value:"items"}});control("apply").click();
  await waitFor(()=>expect(assigned(library,"a","s")?.id).toBe(library.templates[1].id));
  expect(assigned(library,"b","s")).toBe(original);
  control("clear").click();await waitFor(()=>expect(assigned(library,"a","s")).toBe(original));
});

test("one action saves a portrait design and retries an interrupted assignment without duplicating it", async () => {
  const host = document.createElement("div");
  const library:Library = {templates:[],assignments:{}};
  const changes:string[] = [];
  const editor = createDesigner(host,{library,values:{name:"Bolt"},qr:{viewBox:"0 0 10 10",body:""},targets:[{key:"items",label:"Selected items",ids:["item:a","item:b"]}]},async change => {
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
  fireEvent.change(control("field"),{target:{value:"0"}});
  fireEvent.change(control("x"),{target:{value:"28"}});
  control("review").click();
  control("apply").click();
  await waitFor(()=>expect(control("status").textContent).toMatch(/Applying it failed/));
  control("apply").click();
  await waitFor(()=>expect(control("status").textContent).toMatch(/Ready to print/));
  expect(changes).toEqual(["save","apply","apply"]);
  const saved=library.templates[0];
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
  expect(control("field").querySelectorAll('option:not([value=""])')).toHaveLength(4);
  key("Backspace");expect(control("field").querySelectorAll('option:not([value=""])')).toHaveLength(3);
  key("z",{metaKey:true});expect(control("field").querySelectorAll('option:not([value=""])')).toHaveLength(4);
  control("lock").click();key("Delete");expect(control("field").querySelectorAll('option:not([value=""])')).toHaveLength(4);
  control("lock").click();select("source","part");select("source","text");
  fireEvent.input(control("value"),{target:{value:"Rack 3"}});
  fireEvent.keyDown(control("value"),{key:"Backspace"});
  expect(control("field").querySelectorAll('option:not([value=""])')).toHaveLength(4);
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
  key("z",{ctrlKey:true});expect(control("field").querySelectorAll('option:not([value=""])')).toHaveLength(1);
  editor.dispose();host.remove();
});
