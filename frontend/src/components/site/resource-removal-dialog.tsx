"use client";
import { useEffect, useRef, useState } from "react";
import { Dialog, DialogContent, DialogDescription, DialogTitle } from "@/components/ui/dialog";
import { accountRequest } from "@/lib/account-request";
import { ApiError } from "@/lib/api";
import { userFacingError } from "@/lib/user-facing-error";
import styles from "./resource-removal-dialog.module.css";

export type RemovalKind = "organization" | "workspace" | "inventory" | "space";
type Preview = {kind:RemovalKind;id:string;name:string;workspaces:number;inventories:number;spaces:number;items:number;can_move:boolean;destinations:{id:string;name:string}[]};
const moveText:Record<RemovalKind,string>={organization:"Keep workspaces outside this organization",workspace:"Move inventories to their owners’ Personal area",inventory:"Move this inventory somewhere else",space:"Move items to another Space"};
const explanation:Record<RemovalKind,string>={organization:"Workspaces and their contents stay together. Existing workspace members keep their access. The organization and its memberships are removed.",workspace:"Inventories, Spaces, items and photos stay with their existing owners. Workspace tasks, files and memberships are removed; inventory sharing is revoked.",inventory:"Spaces, items and photos stay together with the existing owner. Previous sharing is revoked. Members of the destination workspace receive access through its permissions.",space:"Items, bins, photos and pending identifications move to the chosen Space. The original Space and its sharing links are removed."};
type RemovalProps = {kind:RemovalKind;id:string;name:string;accountId:string;onClose:()=>void;onDone:()=>void};
export function ResourceRemovalDialog(props: RemovalProps) {
 return <ResourceRemovalForm key={JSON.stringify([props.accountId, props.kind, props.id, props.name])} {...props} />;
}
function ResourceRemovalForm({kind,id,name,accountId,onClose,onDone}: RemovalProps) {
 const [preview,setPreview]=useState<Preview|null>(null),[error,setError]=useState(""),[action,setAction]=useState<"move"|"delete"|"">(""),[destination,setDestination]=useState(""),[entered,setEntered]=useState(""),[busy,setBusy]=useState(false),[revision,setRevision]=useState(0);
 const live=useRef(true),pending=useRef(false);
 const path=`/resource-removal/${kind}/${encodeURIComponent(id)}`;
 useEffect(()=>{let current=true;live.current=true;setPreview(null);setError("");void accountRequest<Preview>(accountId,path).then(value=>{if(!current)return;if(value.kind!==kind||value.id!==id||value.name!==name||!Array.isArray(value.destinations))throw new Error("The resource changed. Reopen the confirmation.");setPreview(value);}).catch(reason=>{if(current)setError(userFacingError(reason,"Could not check the contents."));});return()=>{current=false;live.current=false;};},[accountId,path,kind,id,name,revision]);
 async function submit(event:React.FormEvent){event.preventDefault();if(pending.current||!preview||!action||entered!==name||action==="move"&&(kind==="space"||kind==="inventory")&&!destination)return;pending.current=true;setBusy(true);setError("");try{
  const result=await accountRequest<{kind:string;id:string;action:string;deleted:boolean;moved:boolean}>(accountId,path,{method:"POST",body:{name,action,...(action==="move"&&(kind==="space"||kind==="inventory")&&destination!=="personal"?{destination_id:destination}:{})}});
  if(!live.current)return;if(result.kind!==kind||result.id!==id||result.action!==action||!(action==="delete"?result.deleted===true:result.moved===true)){setError("The change could not be confirmed. Refresh before retrying.");return;}window.dispatchEvent(new Event("findez-permissions-changed"));onDone();
 }catch(reason){if(live.current)setError(reason instanceof ApiError&&typeof reason.limitData==="string"?reason.limitData:userFacingError(reason,"The change could not be saved."));}finally{pending.current=false;if(live.current)setBusy(false);}}
 const counts = preview && [
   kind !== "organization" && preview.workspaces > 0 && `${preview.workspaces} workspace${preview.workspaces === 1 ? "" : "s"}`,
   kind !== "organization" && preview.inventories > 0 && `${preview.inventories} ${preview.inventories === 1 ? "inventory" : "inventories"}`,
   preview.spaces > 0 && `${preview.spaces} Space${preview.spaces === 1 ? "" : "s"}`,
   `${preview.items} item${preview.items === 1 ? "" : "s"}`,
 ].filter(Boolean).join(" · ");
 const needsDestination = action === "move" && (kind === "space" || kind === "inventory");
 return <Dialog open onOpenChange={open => { if (!open && !pending.current) onClose(); }}>
   <DialogContent className={`workspace-dialog ${styles.dialog}`}>
     <header className={styles.header}>
       <DialogTitle>Delete {kind}</DialogTitle>
       <DialogDescription>{name}{counts && <> · {counts}</>}</DialogDescription>
     </header>
     {!preview && !error && <p role="status">Checking contents…</p>}
     {error && <p role="alert" className="notice-error">{error}</p>}
     {preview ? <form className={styles.form} onSubmit={submit}>
       <fieldset className={styles.choices} disabled={busy}>
         <legend className="sr-only">What should happen to the contents?</legend>
         {preview.can_move && kind !== "organization" && <label className={styles.choice}>
           <input type="radio" name="removal-action" checked={action === "move"} onChange={() => setAction("move")} />
           <span>{moveText[kind]}</span>
         </label>}
         <label className={styles.choice}>
           <input type="radio" name="removal-action" checked={action === "delete"} onChange={() => setAction("delete")} />
           <span>Delete {kind} and all its contents</span>
         </label>
       </fieldset>
       {action === "move" && <p className={styles.note}>{explanation[kind]}</p>}
       {needsDestination && <label className={styles.field}>Destination
         <select className="product-select" value={destination} disabled={busy} onChange={event => setDestination(event.target.value)}>
           <option value="">Choose a destination</option>
           {preview.destinations.map(d => <option key={d.id} value={d.id}>{d.name}</option>)}
         </select>
       </label>}
       {action === "delete" && <p className={styles.note} role="note">This permanently deletes this {kind} and everything in it.</p>}
       <label className={styles.field}>
         <span>Type <strong>{name}</strong> to confirm</span>
         <input aria-label={`Type ${name} to confirm`} className="product-input" value={entered} disabled={busy} onChange={event => setEntered(event.target.value)} />
       </label>
       <footer className={styles.actions}>
         <button type="button" className="product-button" disabled={busy} onClick={onClose}>Cancel</button>
         <button className={action === "delete" ? "product-button danger" : "product-button"}
           disabled={busy || !action || entered !== name || (needsDestination && !destination)}>
           {busy ? "Saving…" : action === "move" ? "Move and continue" : `Delete ${kind}`}
         </button>
       </footer>
     </form> : <footer className={styles.actions}>
       {error && <button className="product-button" onClick={() => setRevision(v => v + 1)}>Retry</button>}
       <button className="product-button" onClick={onClose}>Cancel</button>
     </footer>}
   </DialogContent>
 </Dialog>;
}
