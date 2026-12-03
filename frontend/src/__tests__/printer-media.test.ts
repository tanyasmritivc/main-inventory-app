/** @jest-environment jsdom */
import {readPrinter,suggestMedia,rememberPrinter,printersOnDevice} from "@/lib/printer-media";
import {printableArea,printLabels,labelImage, type PrintableLabel, type SizedPaper} from "@/lib/item-label";
import {TextEncoder} from "node:util";

const printer=readPrinter({id:"driver",name:"Label printer",version:1,sizes:[
  {id:"roll",name:"Loaded roll",width:38,height:90,ready:1,margins:[1,2,3,4]},
  {id:"other",name:"Other roll",width:29,height:90},
  {id:"default",name:"Default roll",width:62,height:100,preferred:true}
]});
test("driver-ready stock, supported history and driver defaults in order; stale and removed stock ignored",()=>{
  expect(suggestMedia({printer,last:"other"},true).size.id).toBe("roll");
  expect(suggestMedia({printer,last:"other"},false).size.id).toBe("other");
  expect(suggestMedia({printer,last:"removed"},false).size.id).toBe("default");
  const updated=readPrinter({...printer,sizes:[printer.sizes[1],printer.sizes[1],{width:0}]});
  expect(updated.sizes).toHaveLength(1);
  expect(suggestMedia({printer:updated,last:"roll"},true).reason).toBe("Supported size");
  expect(()=>readPrinter({...printer,sizes:[]})).toThrow();
});
test("connected media drives the same SVG in preview and print, with unequal hard margins and per-printer history",async()=>{
  Object.assign(globalThis,{TextEncoder});
  const paper:SizedPaper={...printer.sizes[0],printer:printer.id,media:"roll"};
  const area=printableArea(paper);
  expect(area.width).toBe(31);expect(area.height).toBe(85);
  const label:PrintableLabel={data:"https://findez.ai",title:"Bolt",subtitle:"Pit",details:[],layout:{height:200,fields:[{kind:"name",x:.25,y:.5,size:30,text:""}]}};
  const svg=await labelImage(label,paper);
  expect(svg).toContain('viewBox="0 0 400 '+400*85/31+'"');
  rememberPrinter("user",{printer});rememberPrinter("user",{printer:{...printer,id:"sheet"},last:"letter"});
  const print=jest.spyOn(window,"print").mockImplementation(()=>{
    const job=document.querySelector(".findez-print-job")!;
    expect(job.querySelector("style")?.textContent).toContain("size: 38mm 90mm; margin: 1mm 2mm 3mm 4mm");
    expect(job.querySelector("article")?.innerHTML).toBe(new DOMParser().parseFromString(svg,"text/html").body.innerHTML);
    window.dispatchEvent(new Event("afterprint"));
  });
  try {await printLabels([label],paper,"user");expect(printersOnDevice("user").map(p=>p.last)).toEqual(["roll","letter"]);}
  finally {print.mockRestore();}
});
