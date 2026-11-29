/** @jest-environment jsdom */
import {fireEvent,screen,render,waitFor} from "@testing-library/react";
import {OrganizationLabels} from "@/components/site/organization-labels";
import {accountRequest} from "@/lib/account-request";
import {printLabels} from "@/lib/item-label";
jest.mock("@/lib/account-request",()=>({accountRequest:jest.fn()}));
jest.mock("@/lib/item-label",()=>({printLabels:jest.fn()}));
const api=accountRequest as jest.Mock;
const groups=[{inventory_id:"inv",spaces:[{id:"s",name:"Garage"}]}];
const items=["a","b","c"].map((id,index)=>({name:id,item_id:id,space_id:index===2?"other":"s",location:"Garage",part_number:""}));
beforeEach(()=>{jest.clearAllMocks();});
test("Print opens the device flow with only the selected Space records",async()=>{
 api.mockImplementation(async(_,path,o)=>path.endsWith("label-printer")?{printer:{name:o.method==="PUT"?o.body.name:"Studio"}}:{items});
 render(<OrganizationLabels world="org" account="member" groups={groups} initialSpace="s"/>);
 await screen.findByText(/Team printer · Studio/);
 expect(screen.queryByRole("textbox")).toBeNull();
 fireEvent.click(screen.getByText("Select entire Space"));
 fireEvent.click(screen.getByLabelText("b"));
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
