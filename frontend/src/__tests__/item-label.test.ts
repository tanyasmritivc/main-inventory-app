/** @jest-environment jsdom */
import { TextEncoder } from 'node:util';
beforeAll(() => Object.assign(globalThis, {TextEncoder}));
import { escapeLabel, itemLabel, labelImage, printLabels } from '@/lib/item-label';
import { selectInventory } from '@/lib/inventory-selection';
import type { InventoryItem } from '@/lib/api';
const item={item_id:'item-id',name:'5mm Timing Belts - Tooth Count 120.0',location:'Fastener DB',quantity:1} as InventoryItem;
afterEach(()=>selectInventory(null));
test('item label preserves the selected inventory in the QR destination',()=>{
 selectInventory({inventory_id:'inventory-id'} as never);
 expect(itemLabel(item).data).toBe('https://findez.ai/inventory?item=item-id&inventory=inventory-id');
 expect(itemLabel(item).details).toEqual(['Qty: 1']);
});
test('SVG label keeps long titles, whitespace and markup safe with a scalable QR quiet zone',async()=>{
 const svg=await labelImage({...itemLabel(item),title:'<script>alert("x")</script> '+ 'W'.repeat(200)});
 expect(svg).not.toContain('<script>'); expect(svg).toContain('&lt;script&gt;');
 expect(svg).toContain('FindEZ AI'); expect(svg).toContain('findez.ai');
 expect(svg).toContain('width="680"'); expect(svg.match(/<text /g)!.length).toBeGreaterThan(10);
 expect(escapeLabel('a&b"<>')).toBe('a&amp;b&quot;&lt;&gt;');
});

test('system print sees only the selected label job and cancellation cleans up', async () => {
  const nativePrint = jest.spyOn(window, 'print').mockImplementation(() => {
    const job = document.querySelector('body > .findez-print-job');
    expect(job?.querySelectorAll('article')).toHaveLength(1);
    expect(job?.querySelectorAll('article > .roll-label-art')).toHaveLength(1);
    expect(job?.querySelector('style')?.textContent).toContain('@page');
    expect(job?.textContent).toContain(item.name);
    expect(document.querySelector('iframe')).toBeNull();
    window.dispatchEvent(new Event('afterprint'));
  });
  try {
    await printLabels([]);
    expect(nativePrint).not.toHaveBeenCalled();
    await printLabels([itemLabel(item)]);
    expect(nativePrint).toHaveBeenCalledTimes(1);
    expect(document.querySelector('.findez-print-job')).toBeNull();
  } finally {
    nativePrint.mockRestore();
  }
});

test('legacy templates print at the same physical size as the editor before resaving', async () => {
  const standard = itemLabel(item);
  const custom = {
    ...standard,
    layout: {height:400, fields:[{kind:'name' as const, x:0.2, y:0.5, size:30, text:''}]},
  };
  const jobs:HTMLElement[] = [];
  const print = jest.spyOn(window,'print').mockImplementation(() => {
    jobs.push(document.querySelector<HTMLElement>('.findez-print-job')!);
    window.dispatchEvent(new Event('afterprint'));
  });
  try {
    await printLabels([standard,custom]);
    await printLabels([custom],'sheet');
    await printLabels([custom],{width:50,height:28.13});
    await printLabels([standard]);
    expect(jobs.map(job => job.dataset.exactStock)).toEqual(['',undefined,undefined,undefined]);
    expect(jobs[0].querySelector('style')?.textContent).toContain('size: 50mm 50mm');
    const articles = jobs[0].querySelectorAll('article');
    expect(articles[0].hasAttribute('data-template')).toBe(false);
    expect(articles[1].querySelector('.sized-label-art svg')?.getAttribute('viewBox')).toBe('0 0 400 400');
    expect(articles[1].hasAttribute('data-template')).toBe(true);
  } finally {
    print.mockRestore();
  }
});

test("saved stock prints the same artwork as the preview at physical dimensions",async()=>{
 const paper={width:50,height:28.13,margins:[1,2,3,4] as [number,number,number,number]};
 const label={...itemLabel(item),layout:{height:200,paper,fields:[{kind:"qr" as const,x:.03,y:.05,size:175,text:""}]}};
 const preview=new DOMParser().parseFromString(await labelImage(label),"text/html").querySelector("svg > svg")!;
 expect(preview.getAttribute("x")).toBe("4");
 const print=jest.spyOn(window,"print").mockImplementation(()=>{
   const job=document.querySelector(".findez-print-job")!;
   const card=job.querySelector("article")!;
   expect(job.querySelector("style")?.textContent).toContain("size: 50mm 28.13mm; margin: 1mm 2mm 3mm 4mm");
   expect(card.style.width).toBe("44mm");
   expect(card.querySelector("svg")?.innerHTML).toBe(preview.innerHTML);
   window.dispatchEvent(new Event("afterprint"));
 });
 try{
   await printLabels([label,label]);
   await expect(printLabels([label,{...label,layout:{...label.layout,paper:{width:80,height:40}}}])).rejects.toThrow("different label sizes");
   expect(print).toHaveBeenCalledTimes(1);
 }finally{print.mockRestore();}
});

test("Large print produces identical artwork and physical pages before and after saving stock",async()=>{
  const layout={height:200,fields:[
    {kind:"qr" as const,x:0,y:.05,size:180,text:""},
    {kind:"name" as const,x:.46,y:.04,size:24,bold:true,text:""}
  ]};
  const old={...itemLabel(item),title:"OIL REFILL, HYDRAULIC FLUID DTE 24 - 1 GL / 3.78 L",layout};
  const saved={...old,layout:{...layout,paper:{width:50,height:28.13}}};
  expect(await labelImage(old)).toEqual(await labelImage(saved));
  const pages:string[]=[];
  const print=jest.spyOn(window,"print").mockImplementation(()=>{
    pages.push(document.querySelector(".findez-print-job")!.outerHTML);
    window.dispatchEvent(new Event("afterprint"));
  });
  try {
    await printLabels([old]); await printLabels([saved]);
    expect(pages[0]).toBe(pages[1]);
    expect(pages[0]).toContain("size: 50mm 28.13mm");
    await expect(printLabels([old,{...saved,layout:{...layout,height:400}}])).rejects.toThrow("different label sizes");
  } finally {print.mockRestore();}
});
