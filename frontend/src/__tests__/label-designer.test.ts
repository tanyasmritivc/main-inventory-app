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
  fireEvent.change(control("x"),{target:{value:"28"}});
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
