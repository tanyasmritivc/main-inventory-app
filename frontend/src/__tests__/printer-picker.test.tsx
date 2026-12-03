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
  render(<LabelPrintSettings account="one" onChange={onChange}/>);
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"connect"}});
  fireEvent.click(screen.getByText("Set up or import a printer"));
  fireEvent.click(screen.getByText("Paste printer settings"));
  fireEvent.change(screen.getByLabelText("Settings from Print Setup"),{target:{value:"FindEZPrinter1."+btoa(JSON.stringify(profile))}});
  await waitFor(()=>expect((screen.getByLabelText("Printer") as HTMLSelectElement).value).toBe("device:test"));
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({width:25,height:50,media:"a"}));
  expect(screen.getAllByRole("option").map(o=>o.textContent)).not.toContain("4 × 6 in");
  fireEvent.click(screen.getByRole("button",{name:"Change size"}));
  fireEvent.change(screen.getByLabelText("Paper or label size"),{target:{value:"b"}});
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({media:"b"}));
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"system"}});
  expect(onChange).toHaveBeenLastCalledWith("auto");
});
test("a saved printer without confirmed stock or history waits for stock selection",()=>{
  rememberPrinter("one",{printer:profile});
  const onChange=jest.fn();render(<LabelPrintSettings account="one" onChange={onChange}/>);
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"device:test"}});
  expect(onChange).toHaveBeenLastCalledWith(null);
  fireEvent.click(screen.getByRole("button",{name:/^Use .* mm$/}));
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({printer:"test"}));
});

test("template shape updates the automatic size and preserves a manual override", async()=>{
  const onChange=jest.fn();
  const {rerender}=render(<LabelPrintSettings account="one" onChange={onChange} layoutHeight={200}/>);
  const roll={...profile,sizes:[{...profile.sizes[0],id:"square",width:50,height:50},{...profile.sizes[0],id:"short",width:50,height:28.13}]};
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"connect"}});
  fireEvent.click(screen.getByText("Set up or import a printer"));
  fireEvent.click(screen.getByText("Paste printer settings"));
  fireEvent.change(screen.getByLabelText("Settings from Print Setup"),{target:{value:"FindEZPrinter1."+btoa(JSON.stringify(roll))}});
  await waitFor(()=>expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({media:"short"})));
  rerender(<LabelPrintSettings account="one" onChange={onChange} layoutHeight={400}/>);
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({media:"square"}));
  fireEvent.click(screen.getByRole("button",{name:"Change size"}));
  fireEvent.change(screen.getByLabelText("Paper or label size"),{target:{value:"short"}});
  rerender(<LabelPrintSettings account="one" onChange={onChange} layoutHeight={500}/>);
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({media:"short"}));
});

test("named printers belong to the signed-in account on this browser", () => {
  const name = "Brother QL-820NWB";
  const record = {printer:{...profile,name}};
  localStorage.setItem("findez.print.profiles.v1",JSON.stringify([record]));
  rememberPrinter("owner",record);
  const onChange = jest.fn();
  const {unmount} = render(<LabelPrintSettings account="other" onChange={onChange}/>);
  fireEvent.click(screen.getByText("Print settings"));
  expect(screen.queryByRole("option",{name})).toBeNull();
  expect(onChange).toHaveBeenLastCalledWith("auto");
  unmount();
  render(<LabelPrintSettings account="owner" onChange={onChange}/>);
  fireEvent.click(screen.getByText("Print settings"));
  expect(screen.getByRole("option",{name})).toBeTruthy();
});
