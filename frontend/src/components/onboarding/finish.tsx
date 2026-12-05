"use client";
import { useEffect, useRef, useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { Camera, Check, Layers, Table2 } from "lucide-react";
import { accountRequest } from "@/lib/account-request";
import { createSupabaseBrowserClient } from "@/lib/supabase/browser";
import { categoryNames, draftKey, setOnboardingPhoto, type Answers, type FirstAction, type FirstSpace } from "@/lib/onboarding-answers";
import { userFacingError } from "@/lib/user-facing-error";
import "./onboarding.css";

type Props = {account:string; answers:Answers; referral:string; attempt:number};
type Pending = { attempt:number; name:string; receipt?:FirstSpace };
type Space = {id:string; name:string; inventory_id:string; can_edit:boolean; item_count:number};
export function FinishOnboarding({account,answers,referral,attempt}:Props) {
  const router=useRouter(), picker=useRef<HTMLInputElement>(null);
  const [count,setCount]=useState(0), [error,setError]=useState(""), [retry,setRetry]=useState(0);
  const [receipt,setReceipt]=useState<FirstSpace>(), [name,setName]=useState(answers.start==="sample"?"Bearings demo":String(categoryNames[answers.category]));
  const {category,people,need,start}=answers;
  useEffect(()=>{
    let live=true;
    const key="findez.first-space."+account;
    // Give each completed step a frame on screen. The checks only follow confirmed work.
    async function completeStep(step: number) {
      if (!live) return;
      setCount(step);
      if (!window.matchMedia?.("(prefers-reduced-motion: reduce)").matches) {
        await new Promise(resolve => setTimeout(resolve, 200));
      }
    }
    async function run() {
      const auth=createSupabaseBrowserClient().auth;
      const {data,error:authError}=await auth.getUser();
      if(authError || data.user?.id!==account) throw new Error("Sign in again to finish setup.");
      if(!live) return;
      const raw=localStorage.getItem(key);
      let pending:Pending|null=raw?JSON.parse(raw):null;
      if(pending && pending.attempt!==attempt || !pending && data.user.user_metadata.onboarding) {router.replace("/worlds");return;}
      const directory=()=>accountRequest<{spaces:Space[]}>(account,"/worlds/personal/spaces");
      if(!pending) {
        const [current,orgs]=await Promise.all([directory(),accountRequest<{organizations:{is_personal?:boolean}[]}>(account,"/organizations")]);
        if(!live) return;
        if(orgs.organizations.some(o=>!o.is_personal) || (orgs.organizations.length>0 && current.spaces.some(s=>s.name.toLowerCase()!=="unsorted"))) {router.replace("/worlds");return;}
        const base=categoryNames[category];
        const names=new Set(current.spaces.map(s=>s.name.toLowerCase()));
        let chosen:string=base;
        for(let i=2;names.has(chosen.toLowerCase());i++) chosen=base+" "+i;
        pending={attempt,name:start==="sample"?"Bearings demo":chosen};
        localStorage.setItem(key,JSON.stringify(pending));
      }
      if(!live) return;
      const current=await auth.getUser();
      if(current.error || current.data.user?.id!==account) throw new Error("Sign in again to finish setup.");
      if(!current.data.user.user_metadata.onboarding) {
        const saved=await auth.updateUser({data:{onboarding:{use_case:category,used_by:people,main_need:need,
          ...(referral?{heard_from:referral}:{}),completed_at:new Date().toISOString()}}});
        if(saved.error || saved.data.user?.id!==account) throw new Error("Your answers could not be saved. Try again.");
      }
      if(!live) return;
      setName(pending.name);
      let space=pending.receipt;
      if(!space) {
        if(start==="sample") space=await accountRequest<FirstSpace>(account,"/demo-packs/bearings/install",{method:"POST"});
        else {
          const result=await accountRequest<{space:Space}>(account,"/organization-setup",{method:"POST",body:{
            request_id:account,space:pending.name,name:"Personal",personal:true}});
          space={space_id:result.space.id,space:result.space.name,inventory_id:result.space.inventory_id};
        }
        if(!space.space || !space.inventory_id || !space.space_id) throw new Error("The Space could not be confirmed. Try again.");
        pending.receipt=space;localStorage.setItem(key,JSON.stringify(pending));
      }
      if(!live) return;
      setName(space.space); await completeStep(1);
      const visible=(await directory()).spaces.find(s=>s.id===space.space_id && s.inventory_id===space.inventory_id);
      if(start==="sample" && !(visible && visible.item_count>0)) throw new Error("The sample items could not be confirmed.");
      if(!visible?.can_edit) throw new Error("Access to your Space could not be verified.");
      if(!live) return;
      await completeStep(2);
      if(!live) return;
      localStorage.setItem("findez.first-ask."+account,need);
      if(!live) return;
      await completeStep(3);
      if(!live) return;
      const action:FirstAction={...space,account,start,invite:people!=="solo"};
      sessionStorage.setItem("findez.first-action."+account,JSON.stringify(action));
      sessionStorage.removeItem(draftKey);
      router.prefetch("/inventory?"+new URLSearchParams({inventory:space.inventory_id,space:space.space}));
      await completeStep(4);
      if(live) setReceipt(space);
    }
    const job=navigator.locks?navigator.locks.request(key,run):run();
    job.catch(e=>{if(live)setError(userFacingError(e,"Setup could not finish. Try again."));});
    return ()=>{live=false;};
  },[account,category,people,need,start,referral,attempt,retry,router]);
  function enter(file?:File) {
    if(!receipt) return;
    if(file) setOnboardingPhoto({account,spaceId:receipt.space_id,file});
    const query=new URLSearchParams({inventory:receipt.inventory_id,space:receipt.space,first:receipt.space_id});
    localStorage.removeItem("findez.first-space."+account);

    router.push("/inventory?"+query);
  }
  const Icon=start==="snap"?Camera:start==="sheet"?Table2:Layers;
  return <main className="ob"><div className="bar final" aria-hidden><span style={{height:46}}/></div><div className="stage"><section className="q" key={receipt?"ready":"setup"}>
    <h1 data-enter>{receipt?name+" is ready.":"Setting up "+name}</h1><p className="sub" data-enter>{!receipt?"This takes a few seconds.":start==="snap"?"Point your camera at a shelf, drawer or bin. FindEZ lists what it sees, you check it, done.":start==="sheet"?"Pick a CSV or Excel file. Your items land in "+name+".":"It has sample items so you can try Ask right away."}</p>
    {receipt?<div className="cta" data-enter><input hidden type="file" accept="image/*" capture="environment" ref={picker} onChange={e=>{const file=e.target.files?.[0];if(file)enter(file);}}/>
      <button className="btn pri" onClick={()=>start==="snap"?picker.current?.click():enter()}><Icon/>{start==="snap"?"Snap your first shelf":start==="sheet"?"Choose a spreadsheet":"Open "+name}</button></div>
    :<div className="steps" aria-live="polite">{["Creating the "+name+" space",people==="solo"?"Making it private to you":"Getting sharing ready","Picking your first questions",start==="snap"?"Getting the camera ready":start==="sheet"?"Preparing the import":"Adding sample items"].map((line,i)=><div key={i} className={"st"+(i<count?" done":"")}><i><Check color="white"/></i>{line}</div>)}</div>}
    {error && <div role="alert">{error}<button className="btn" onClick={()=>{setError("");setRetry(v=>v+1);}}>Try again</button><Link className="btn" href="/worlds">Continue to my workspace</Link></div>}
  </section></div></main>;
}
