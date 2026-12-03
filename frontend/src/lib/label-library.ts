import {createSupabaseBrowserClient} from "./supabase/browser";
import {validLayout, type Change, type Library} from "./label-design";
import type {InventoryItem} from "./api";

function check<T>(result:{data:T;error:unknown}) {
  if(result.error) throw new Error("Could not sync label templates. Reopen the designer to load the latest version.");
  return result.data;
}
export async function readLibrary(account?:string|null,change?:Change):Promise<Library>{
  const client=createSupabaseBrowserClient();
  const {data:{session}}=await client.auth.getSession();
  if(!session || (account && session.user.id!==account)) throw new Error("Reopen labels in your signed-in account.");
  if(change?.action==="save"){
    check(await client.rpc("save_label_template",{p_id:change.id,p_name:change.name,p_layout:change.layout,p_revision:change.revision}));
  } else if(change?.action==="apply"){
    check(await client.rpc("apply_label_template",{p_id:change.id,p_targets:change.targets}));
  }
  const value=check(await client.rpc("my_label_library")) as Library;
  if(!value || !Array.isArray(value.templates) || !value.assignments || !value.templates.every(t=>validLayout(t.layout))) throw new Error("Could not read the saved label layouts.");
  return value;
}
export function assigned(lib:Library|null, item?:string|null, space?:string|null){
  if (!lib) return undefined;
  const itemKey = "item:" + item;
  const spaceKey = "space:" + space;
  const itemTemplate = item && lib.assignments[itemKey];
  const spaceTemplate = space && lib.assignments[spaceKey];
  // For older assignments whose order is unknown, preserve the original item override.
  const spaceIsNewer = (lib.assignmentOrder?.[spaceKey] ?? 0) > (lib.assignmentOrder?.[itemKey] ?? 0);
  const id = spaceTemplate && spaceIsNewer ? spaceTemplate : itemTemplate || spaceTemplate;
  return lib.templates.find(t => t.id === id);
}
export function labelValues(item:InventoryItem,space?:string){
  return {name:item.name,part:item.part_number??"",space:space??item.location,quantity:String(item.quantity),category:item.category,barcode:item.barcode??""};
}
