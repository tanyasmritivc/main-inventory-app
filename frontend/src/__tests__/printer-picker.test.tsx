/** @jest-environment jsdom */
import {fireEvent,render,screen,waitFor} from "@testing-library/react";
import {TextDecoder} from "node:util";
import {LabelPrintSettings} from "@/components/site/label-print-settings";
import {rememberPrinter, readPrinter} from "@/lib/printer-media";

const profile=readPrinter({id:"test",name:"Shop printer",version:1,sizes:[
  {id:"a",name:"Roll A",width:25,height:50,ready:true},
  {id:"b",name:"Roll B",width:38,height:90}
]});
beforeEach(()=>{Object.assign(globalThis,{TextDecoder});localStorage.clear();});
const initial={width:50,height:28.13};
test("selects supported media directly and uses reported margins when pairing",async()=>{
 const change=jest.fn();
 render(<LabelPrintSettings account="one" initialPaper={initial} onChange={change}/>);
 const picker=screen.getByLabelText("Label size");
 fireEvent.change(picker,{target:{value:"connect"}});
 fireEvent.click(screen.getByText("Set up or import a printer"));
 fireEvent.click(screen.getByText("Paste printer settings"));
 fireEvent.change(screen.getByLabelText("Settings from Print Setup"),{target:{value:"FindEZPrinter1."+btoa(JSON.stringify(profile))}});
 await waitFor(()=>expect(change).toHaveBeenLastCalledWith(expect.objectContaining({printer:"test",media:"a",width:25,height:50})));
 fireEvent.change(picker,{target:{value:JSON.stringify(["test","b"])}});
 expect(change).toHaveBeenLastCalledWith(expect.objectContaining({media:"b",width:38,height:90}));
});
test("only offers this account’s connected printers; permits manual sizes in inches",()=>{
 rememberPrinter("owner",{printer:profile});
 const change=jest.fn();
 const {unmount}=render(<LabelPrintSettings account="other" initialPaper={initial} onChange={change}/>);
 expect(screen.queryByRole("group",{name:"Shop printer"})).toBeNull();
 fireEvent.change(screen.getByLabelText("Label size"),{target:{value:"custom"}});
 fireEvent.change(screen.getByLabelText("Units"),{target:{value:"in"}});
 fireEvent.change(screen.getByLabelText("Width (in)"),{target:{value:""}});
 expect(change).toHaveBeenLastCalledWith(null);
 fireEvent.change(screen.getByLabelText("Width (in)"),{target:{value:"4"}});
 fireEvent.change(screen.getByLabelText("Height (in)"),{target:{value:"6"}});
 expect(change.mock.lastCall[0].width).toBeCloseTo(101.6);
 expect(change.mock.lastCall[0].height).toBeCloseTo(152.4);
 unmount();
 render(<LabelPrintSettings account="owner" initialPaper={initial} onChange={change}/>);
 expect(screen.getByRole("group",{name:"Shop printer"})).toBeTruthy();
});
