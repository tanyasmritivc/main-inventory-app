// Physical stock is stored in the shared template. Only discovery uses native UI.
function installStockControls(host, setup) {
  const section = document.createElement("section");
  section.slot = "stock";
  section.innerHTML = `<label>Label size<select></select></label>
    <div hidden><label>Width<input type="number" step="any"></label>
    <label>Height<input type="number" step="any"></label>
    <label>Units<select><option>mm</option><option>in</option></select></label>
    <small hidden>Each side must be between 10 and 1000 mm.</small></div>
    <button type="button">Rotate label</button>`;
  host.append(section);
  const [sizes, units] = section.querySelectorAll("select");
  const [width,height] = section.querySelectorAll("input");
  const custom = section.querySelector("div"), rotate = section.querySelector("button"), error = section.querySelector("small");
  const standards = [[50,28.13],[50,50],[62,29],[90,29],[100,62],[54,29],[25.4,88.9],[101.6,152.4],[210,297],[215.9,279.4]];
  let paper;
  const dimensions = p => p.width + " × " + p.height + " mm";
  function show(p) {
    paper=p;
    custom.hidden=true;
    rotate.hidden=p.width===p.height;
    sizes.replaceChildren(...standards.map(([width,height],i)=>new Option(dimensions({width,height}),String(i))));
    const index=standards.findIndex(([w,h])=>w===p.width && h===p.height);
    if (index < 0 || p.printer || p.margins) {
      sizes.add(new Option(dimensions(p)+" · Saved size","saved"));
      sizes.value="saved";
    } else sizes.value=String(index);
    sizes.add(new Option("Custom dimensions…","custom"));
    sizes.add(new Option("Get sizes from a printer…","printer"));
  }
  function apply(p) { show(p); window.editor.setStock(p); }
  setup.onLoadStock=show;
  window.applyPrinterStock=apply;
  function updateCustom() {
    const factor=units.value==="in"?25.4:1;
    const w=Number(width.value)*factor,h=Number(height.value)*factor;
    const valid=[w,h].every(n=>Number.isFinite(n)&&n>=10&&n<=1000);
    error.hidden=valid;
    if(valid) paper={width:w,height:h};
    window.editor.setStock(valid?paper:null);
  }
  width.oninput=height.oninput=updateCustom;
  units.onchange=()=>{
    const factor=units.value==="in"?1/25.4:25.4;
    for(const field of [width,height]) if(field.value) field.value=String(Number((Number(field.value)*factor).toFixed(6)));
    updateCustom();
  };
  sizes.onchange=()=>{
    if(sizes.value==="printer"){apply(paper);LabelPrinter.postMessage(JSON.stringify(paper));return;}
    if(sizes.value==="custom"){
      custom.hidden=false;rotate.hidden=true;units.value="mm";width.value=paper.width;height.value=paper.height;updateCustom();return;
    }
    if(sizes.value==="saved") return;
    const [width,height]=standards[Number(sizes.value)];
    apply({width,height});
  };
  rotate.onclick=()=>{
    const m=paper.margins;
    apply({...paper,width:paper.height,height:paper.width,...(m?{margins:[m[3],m[0],m[1],m[2]]}:{})});
  };
}
