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
  rememberPrinter({printer:profile});
  const onChange=jest.fn();render(<LabelPrintSettings onChange={onChange}/>);
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"device:test"}});
  expect(onChange).toHaveBeenLastCalledWith(null);
  fireEvent.click(screen.getByRole("button",{name:/^Use .* mm$/}));
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({printer:"test"}));
});

test("template shape updates the automatic size and preserves a manual override", async()=>{
  const onChange=jest.fn();
  const {rerender}=render(<LabelPrintSettings onChange={onChange} layoutHeight={200}/>);
  const roll={...profile,sizes:[{...profile.sizes[0],id:"square",width:50,height:50},{...profile.sizes[0],id:"short",width:50,height:28.13}]};
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"connect"}});
  fireEvent.click(screen.getByText("Set up or import a printer"));
  fireEvent.click(screen.getByText("Paste printer settings"));
  fireEvent.change(screen.getByLabelText("Settings from Print Setup"),{target:{value:"FindEZPrinter1."+btoa(JSON.stringify(roll))}});
  await waitFor(()=>expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({media:"short"})));
  rerender(<LabelPrintSettings onChange={onChange} layoutHeight={400}/>);
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({media:"square"}));
  fireEvent.click(screen.getByRole("button",{name:"Change size"}));
  fireEvent.change(screen.getByLabelText("Paper or label size"),{target:{value:"short"}});
  rerender(<LabelPrintSettings onChange={onChange} layoutHeight={500}/>);
  expect(onChange).toHaveBeenLastCalledWith(expect.objectContaining({media:"short"}));
});

test("choosing the Brother model offers its rolls without setup and follows the design shape", () => {
  const onChange=jest.fn();
  const {rerender}=render(<LabelPrintSettings onChange={onChange} layoutHeight={200}/>);
  expect(screen.queryByLabelText("Paper or label size")).toBeNull();
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"brother-ql820"}});
  const picker=screen.getByLabelText("Paper or label size") as HTMLSelectElement;
  expect(picker.selectedOptions[0].textContent).toMatch(/Suggested.*62 × 29 mm/);
  expect(onChange).toHaveBeenLastCalledWith({width:62,height:29});
  expect(screen.queryByText("Paste printer settings")).toBeNull();
  fireEvent.change(picker,{target:{value:"dk1202"}});
  rerender(<LabelPrintSettings onChange={onChange} layoutHeight={600}/>);
  expect(onChange).toHaveBeenLastCalledWith({width:62,height:100});
  fireEvent.change(screen.getByLabelText("Printer"),{target:{value:"sheet"}});
  fireEvent.change(picker,{target:{value:"letter"}});
  expect(onChange).toHaveBeenLastCalledWith("letter");
});
