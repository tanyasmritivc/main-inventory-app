/** @jest-environment jsdom */
import {fireEvent,screen,render,waitFor} from "@testing-library/react";
import {OrganizationLabels} from "@/components/site/organization-labels";
import {TextEncoder} from "node:util";
import {accountRequest} from "@/lib/account-request";
import {printLabels} from "@/lib/item-label";
jest.mock("@/lib/label-library",()=>({...jest.requireActual("@/lib/label-library"),readLibrary:jest.fn(async()=>({templates:[],assignments:{}}))}));
jest.mock("@/lib/account-request",()=>({accountRequest:jest.fn()}));
jest.mock("@/lib/item-label",()=>({printLabels:jest.fn()}));
const api=accountRequest as jest.Mock;
const groups=[{inventory_id:"inv",spaces:[{id:"s",name:"Garage"}]}];
const items=["a","b","c"].map((id,index)=>({name:id,item_id:id,space_id:index===2?"other":"s",location:"Garage",part_number:""}));
beforeAll(()=>{
 HTMLDialogElement.prototype.showModal=function(){this.open=true;};
 HTMLDialogElement.prototype.close=function(){this.open=false;};
});
beforeEach(()=>{jest.clearAllMocks();});
test("Print opens the device flow with only the selected Space records",async()=>{
 api.mockImplementation(async(_,path,o)=>path.endsWith("label-printer")?{printer:{name:o.method==="PUT"?o.body.name:"Studio"}}:{items});
 render(<OrganizationLabels world="org" account="member" groups={groups} initialSpace="s"/>);
 await screen.findByText("Select entire Space");
 expect(screen.queryByText(/Team printer · Studio/)).toBeNull();
 expect(api.mock.calls.some(([,path])=>path.endsWith("label-printer"))).toBe(false);
 expect(screen.queryByRole("textbox")).toBeNull();
 fireEvent.click(screen.getByText("Select entire Space"));
 fireEvent.click(screen.getByLabelText("b"));
 expect(screen.queryByLabelText("Label size")).toBeNull();
 fireEvent.click(screen.getByRole("button",{name:"Print"}));
 await waitFor(()=>expect(printLabels).toHaveBeenCalledTimes(1));
 expect((printLabels as jest.Mock).mock.calls[0][0]).toEqual([{title:"a",subtitle:"Garage",details:[],data:"https://findez.ai/inventory?item=a&inventory=inv"}]);
 expect(screen.queryByLabelText("c")).toBeNull();
});
test("items moved before print are excluded and require a fresh selection",async()=>{
 let reads=0;
 api.mockImplementation(async(_,path)=>path.endsWith("label-printer")?{printer:null}:{items:++reads===1?items:[]});
 render(<OrganizationLabels world="org" account="member" groups={groups} initialSpace="s"/>);
 fireEvent.click(await screen.findByText("Select entire Space"));
 fireEvent.click(screen.getByRole("button",{name:"Print"}));
 await screen.findByRole("alert");
 expect(printLabels).not.toHaveBeenCalled();
});

test("search keeps checked items across queries and selects the entire Space when filtered", async () => {
 const rows = [
   {...items[0], name:"Carbide end mill", part_number:"09-0368"},
   {...items[1], name:"Rubber mallet", part_number:"93-4574"},
   {...items[2], name:"Outside part"}
 ];
 api.mockImplementation(async (_, path) => path.endsWith("label-printer") ? {printer:null} : {items:rows});
 render(<OrganizationLabels world="org" account="member" groups={groups} initialSpace="s"/>);
 const search = await screen.findByRole("searchbox", {name:"Search items in this Space"});
 fireEvent.change(search,{target:{value:"090368 MILL"}});
 expect(screen.getAllByRole("checkbox")).toHaveLength(1);
 fireEvent.click(screen.getByRole("checkbox",{name:/09-0368.*Carbide end mill/}));
 fireEvent.change(search,{target:{value:"no match"}});
 expect(screen.getByText("No items match your search.")).toBeTruthy();
 expect(screen.getByText("0 found · 1 of 2 selected")).toBeTruthy();
 fireEvent.click(screen.getByRole("button",{name:"Print"}));
 await waitFor(() => expect(printLabels).toHaveBeenCalledTimes(1));
 expect((printLabels as jest.Mock).mock.calls[0][0].map((l:{title:string}) => l.title)).toEqual(["09-0368"]);
 fireEvent.click(screen.getByRole("button",{name:"Select entire Space"}));
 fireEvent.click(screen.getByRole("button",{name:"Clear search"}));
 expect(screen.getAllByRole("checkbox").every(c => (c as HTMLInputElement).checked)).toBe(true);
 expect(screen.getByText("2 of 2 selected")).toBeTruthy();
 expect(screen.queryByText("Outside part")).toBeNull();
});

test.each([
 {order:undefined, heights:[400,200]},
 {order:{"space:s":2,"item:a":1}, heights:[200,200]},
 {order:{"space:s":2,"item:a":3}, heights:[400,200]},
])("two selected items print from the latest applicable assignment ($heights)",async({order,heights})=>{
 const {readLibrary}=jest.requireMock("@/lib/label-library");
 const templates=["Space layout","Item layout","Portrait"].map((name,i)=>({name,id:name,revision:1,layout:{height:[200,400,600][i],fields:[{kind:"name",text:"",x:0.25,y:0.2,size:16}]}}));
 readLibrary.mockResolvedValue({templates,assignments:{"space:s":"Space layout","item:a":"Item layout"},assignmentOrder:order});
 api.mockImplementation(async(_,path)=>path.endsWith("label-printer")?{printer:null}:{items});
 render(<OrganizationLabels world="org" account="member" groups={groups} initialSpace="s"/>);
 fireEvent.click(await screen.findByText("Select entire Space"));
 expect(screen.queryByLabelText("Layout for this print")).toBeNull();
 fireEvent.click(screen.getByRole("button",{name:"Print"}));
 await waitFor(()=>expect(printLabels).toHaveBeenCalledTimes(1));
 const jobs=(printLabels as jest.Mock).mock.calls;
 expect(jobs[0][0].map((l:{layout:{height:number}})=>l.layout.height)).toEqual(heights);
 expect(jobs[0][0].map((l:{data:string})=>l.data)).toEqual(["a","b"].map(id=>"https://findez.ai/inventory?item="+id+"&inventory=inv"));
 expect(readLibrary.mock.calls.every((args:unknown[])=>args.length===1)).toBe(true);
});


test("saving with items selected shows confirmation and waits for a separate print action",async()=>{
 const {readLibrary}=jest.requireMock("@/lib/label-library");
 const library:import("@/lib/label-design").Library={templates:[],assignments:{}};
 readLibrary.mockImplementation(async(_account:string,change?:import("@/lib/label-design").Change)=>{
   if(change?.action==="save")library.templates.push({...change,revision:1});
   if(change?.action==="apply")for(const key of change.targets)library.assignments[key]=change.id!;
   return {...library,templates:[...library.templates],assignments:{...library.assignments}};
 });
 Object.assign(globalThis,{TextEncoder});
 api.mockImplementation(async(_,path)=>path.endsWith("label-printer")?{printer:null}:{items});
 render(<OrganizationLabels world="org" account="member" groups={groups} initialSpace="s"/>);
 fireEvent.click(await screen.findByLabelText("a"));
 fireEvent.click(screen.getByRole("button",{name:"Label template maker"}));
 const editor=await screen.findByRole("dialog",{name:"Label template maker"});
 const apply=()=>Array.from(editor.querySelectorAll("div")).find(el=>el.shadowRoot)?.shadowRoot?.getElementById("apply");
 await waitFor(()=>expect(apply()).toBeTruthy());
 fireEvent.change(await screen.findByLabelText("Label size"),{target:{value:"62 × 29 mm"}});
 fireEvent.click(apply()!);
 await screen.findByText("Saved");
 expect(printLabels).not.toHaveBeenCalled();
 expect(library.templates[0].layout.paper).toEqual({width:62,height:29});
 fireEvent.click(screen.getByRole("button",{name:"Print"}));
 await waitFor(()=>expect(printLabels).toHaveBeenCalledWith(
   [expect.objectContaining({layout:library.templates[0].layout})],undefined,"member"
 ));
 fireEvent.click(screen.getByLabelText("b"));
 fireEvent.click(screen.getByRole("button",{name:"Print"}));
 await waitFor(()=>expect(printLabels).toHaveBeenCalledTimes(2));
 const rows=(printLabels as jest.Mock).mock.calls[1][0];
 expect(rows[0].layout).toEqual(library.templates[0].layout);
 expect(rows[1].layout).toBeUndefined();
 expect(screen.queryByRole("dialog")).toBeNull();
});

test("using a template without selected items returns to item selection",async()=>{
 const {readLibrary}=jest.requireMock("@/lib/label-library");
 const template={name:"Shop",id:"shop",revision:1,layout:{height:200,fields:[{kind:"name",text:"",x:0,y:0,size:16}]}};
 readLibrary.mockResolvedValue({templates:[template],assignments:{"space:s":"shop"}});
 api.mockImplementation(async(_,path)=>path.endsWith("label-printer")?{printer:null}:{items});
 render(<OrganizationLabels world="org" account="member" groups={groups} initialSpace="s"/>);
 fireEvent.click(await screen.findByRole("button",{name:"Label template maker"}));
 const editor=await screen.findByRole("dialog",{name:"Label template maker"});
 const apply=()=>Array.from(editor.querySelectorAll("div")).find(el=>el.shadowRoot)?.shadowRoot?.getElementById("apply");
 await waitFor(()=>expect(apply()).toBeTruthy());
 fireEvent.click(apply()!);
 await waitFor(()=>expect(document.activeElement).toBe(screen.getByRole("searchbox")));
 expect(screen.queryByRole("dialog")).toBeNull();
 expect(printLabels).not.toHaveBeenCalled();
});

test("empty Print shows a selection hint and selecting an item clears it", async () => {
  api.mockResolvedValue({items});
  render(<OrganizationLabels world="org" account="member" groups={groups} initialSpace="s"/>);
  const first = await screen.findByLabelText("a");
  fireEvent.click(screen.getByRole("button", {name:"Print"}));
  expect(screen.getByText("Select an item first.")).toBeTruthy();
  expect(printLabels).not.toHaveBeenCalled();
  fireEvent.click(first);
  expect(screen.queryByText("Select an item first.")).toBeNull();
});
