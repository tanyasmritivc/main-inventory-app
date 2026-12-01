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
test("paired settings constrain choices, reselecting a cached queue requires a choice, manual mode still works",async()=>{
  const onChange=jest.fn();
  render(<LabelPrintSettings onChange={onChange}/>);
  fireEvent.click(screen.getByText("Connect printer"));
  fireEvent.click(screen.getByText("Paste printer settings"));
  fireEvent.change(screen.getByLabelText("Settings from Print Setup"),{target:{value:"FindEZPrinter1."+btoa(JSON.stringify(profile))}});
  await waitFor(()=>expect((screen.getByLabelText("Printer") as HTMLSelectElement).value).toBe("test"));
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({width:25,height:50,media:"a"}));
  expect(screen.getAllByRole("option").map(o=>o.textContent)).not.toContain("4 × 6 in");
  fireEvent.change(screen.getByLabelText("Paper or label size"),{target:{value:"b"}});
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({media:"b"}));
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:""}});
  expect(onChange).toHaveBeenLastCalledWith("auto");
});
test("a saved printer without confirmed stock or history waits for stock selection",()=>{
  rememberPrinter({printer:profile});
  const onChange=jest.fn();render(<LabelPrintSettings onChange={onChange}/>);
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"test"}});
  expect(screen.getByRole("option",{name:"Choose a supported size"})).toBeTruthy();
  expect(onChange).toHaveBeenLastCalledWith(null);
});
