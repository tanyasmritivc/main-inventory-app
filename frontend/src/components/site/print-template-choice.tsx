import type {Library} from "@/lib/label-design";

export function PrintTemplateChoice({library,value,onChange,assignedNames}:{
  library:Library|null;value:string;onChange:(value:string)=>void;assignedNames:Set<string>;
}){
  const summary=assignedNames.size>1?"Mixed layouts":Array.from(assignedNames)[0]??"Standard layout";
  return <label style={{display:"grid",gap:4,fontSize:13,flex:"1 1 190px",minWidth:0}}>
    Layout for this print
    <select className="product-input" value={value} disabled={!library} onChange={e=>onChange(e.target.value)}>
      <option value="">{library?"Assigned · "+summary:"Loading layouts…"}</option>
      {library?.templates.map(t=><option key={t.id} value={t.id}>{t.name}</option>)}
    </select>
  </label>;
}
