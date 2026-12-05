/** @jest-environment jsdom */
import { act, render, screen, fireEvent } from "@testing-library/react";
import { accountRequest } from "@/lib/account-request";
import { FinishOnboarding } from "@/components/onboarding/finish";
import { defaults, readAnswers, suggestions } from "@/lib/onboarding-answers";

const mockRouter = {replace:jest.fn(),prefetch:jest.fn(),push:jest.fn()};
const mockUser = jest.fn(), mockSave = jest.fn();
jest.mock("next/navigation",()=>({useRouter:()=>mockRouter}));
jest.mock("@/lib/supabase/browser",()=>({createSupabaseBrowserClient:()=>({auth:{getUser:mockUser,updateUser:mockSave}})}));
jest.mock("@/lib/account-request",()=>({accountRequest:jest.fn()}));
const request = accountRequest as jest.Mock;
const props={account:"actor",answers:defaults,referral:"newsletter",attempt:100,prompt:""};
const space={id:"space",name:"Workshop",can_edit:true,inventory_id:"inventory",item_count:0};
beforeEach(()=>{
  Object.defineProperty(window,"matchMedia",{configurable:true,value:()=>({matches:true})});
  jest.clearAllMocks();localStorage.clear();sessionStorage.clear();
  mockUser.mockResolvedValue({data:{user:{id:"actor",user_metadata:{}}}});
  mockSave.mockResolvedValue({data:{user:{id:"actor"}}});
  let created=false;
  request.mockImplementation(async (_id,path)=>{
    if(path==="/organizations") return {organizations:[{is_personal:true}]};
    if(path==="/organization-setup"){created=true;return {space};}
    return {spaces:created?[space]:[]};
  });
});
test("creates once and uses the iPhone answer fields",async()=>{
  await act(async()=>{render(<FinishOnboarding {...props}/>)});
  expect(screen.getByText("Workshop is ready.")).toBeTruthy();
  expect(request).toHaveBeenCalledWith("actor","/organization-setup",{method:"POST",body:{name:"Personal",personal:true,request_id:"actor",space:"Workshop"}});
  expect(mockSave).toHaveBeenCalledWith({data:{onboarding:{use_case:"workshop",used_by:"solo",main_need:"find",heard_from:"newsletter",completed_at:expect.any(String)}}});
  expect(localStorage.getItem("findez.first-ask.actor")).toBe("find");
});
test("an interrupted request is replayed with its original id and name",async()=>{
  localStorage.setItem("findez.first-space.actor",JSON.stringify({attempt:100,name:"Workshop"}));
  request.mockRejectedValueOnce(new Error("offline"));
  await act(async()=>{render(<FinishOnboarding {...props}/>)});
  await act(async()=>{fireEvent.click(screen.getByText("Try again"))});
  const posts=request.mock.calls.filter(c=>c[2]?.method==="POST");
  expect(posts).toHaveLength(2);expect(posts[0]).toEqual(posts[1]);
});
test("existing accounts with personal Spaces are left alone",async()=>{
  request.mockImplementation(async (_id,path)=>path==="/organizations"?{organizations:[{is_personal:true}]}:{spaces:[space]});
  await act(async()=>{render(<FinishOnboarding {...props}/>)});
  expect(mockRouter.replace).toHaveBeenCalledWith("/worlds");
  expect(request.mock.calls.some(c=>c[2]?.method==="POST")).toBe(false);
  expect(mockSave).not.toHaveBeenCalled();
});
test("validates sample availability, rejects unknown keys and deduplicates Ask chips",()=>{
  expect(readAnswers(new URLSearchParams({...defaults,start:"sample"}))).toBeNull();
  expect(readAnswers(new URLSearchParams({...defaults,category:"constructor"}))).toBeNull();
  expect(readAnswers(new URLSearchParams({...defaults,category:"robotics",start:"sample"}))?.start).toBe("sample");
  expect(suggestions("counts")).toEqual(["What's running low?","What do I have here?"]);
});

test("spreadsheet hands off the verified destination and team invitation", async () => {
  await act(async () => { render(<FinishOnboarding {...props} answers={{...defaults,start:"sheet",people:"team"}}/>); });
  fireEvent.click(screen.getByText("Choose a spreadsheet"));
  expect(mockRouter.push).toHaveBeenCalledWith("/inventory?inventory=inventory&space=Workshop&first=space");
  expect(JSON.parse(sessionStorage.getItem("findez.first-action.actor")!)).toMatchObject({space_id:"space",start:"sheet",invite:true});
});
test("sample verifies the installed contents and opens the real pack Space", async () => {
  let installed = false;
  request.mockImplementation(async (_id,path) => {
    if(path==="/organizations") return {organizations:[]};
    if(path==="/demo-packs/bearings/install"){
      installed=true; return {space:"Bearings demo",space_id:"demo",inventory_id:"inv"};
    }
    return {spaces:installed?[{id:"demo",name:"Bearings demo",inventory_id:"inv",item_count:7,can_edit:true}]:[]};
  });
  await act(async()=>{render(<FinishOnboarding {...props} answers={{...defaults,category:"robotics",start:"sample"}}/>);});
  fireEvent.click(screen.getByText("Open Bearings demo"));
  expect(mockRouter.push).toHaveBeenCalledWith("/inventory?inventory=inv&space=Bearings+demo&first=demo");
  expect(request.mock.calls.filter(c=>c[2]?.method==="POST")).toHaveLength(1);
});
test("snap requests the rear camera and retains its file for the verified Space", async () => {
  const view=render(<FinishOnboarding {...props}/>);
  await screen.findByText("Snap your first shelf");
  const picker=view.container.querySelector("input[type=file]") as HTMLInputElement;
  expect(picker.accept).toBe("image/*");
  expect(picker.getAttribute("capture")).toBe("environment");
  const file=new File(["image"],"shelf.jpg",{type:"image/jpeg"});
  fireEvent.change(picker,{target:{files:[file]}});
  expect(mockRouter.push).toHaveBeenCalledWith("/inventory?inventory=inventory&space=Workshop&first=space");
});
