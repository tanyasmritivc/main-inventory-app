"use client";
import { useEffect, useRef, useState, type CSSProperties } from "react";
import { useSearchParams } from "next/navigation";
import { Check, ChevronLeft } from "lucide-react";
import { AuthForm } from "@/components/site/auth-form";
import { defaults, draftKey, readAnswers, type Answers } from "@/lib/onboarding-answers";
import { questions } from "./questions";
import "./onboarding.css";

export function SignupEntry() {
  const query = useSearchParams(), redirect = query.get("redirect") || "";
  // Invitation, recovery, and campaign entry points own their redirect contracts.
  if (query.get("prompt") || /^\/(demo|join|reset-password|auth)(\/|\?|$)/.test(redirect)) return <AuthForm mode="signup" />;
  return <SignupFlow referral={(query.get("ref") || query.get("utm_source") || "").slice(0,160)} />;
}

function SignupFlow({referral}: {referral:string}) {
  const [step, setStep] = useState(0), [answers, setAnswers] = useState<Partial<Answers>>({});
  const [leaving, setLeaving] = useState(false), [reverse, setReverse] = useState(false);
  const [started, setStarted] = useState(0), [source, setSource] = useState(referral);
  const lock = useRef(false), timer = useRef<ReturnType<typeof setTimeout> | undefined>(undefined);
  const title = useRef<HTMLHeadingElement>(null);
  useEffect(() => {
    const frame = requestAnimationFrame(() => {
      let stamp = Date.now();
      try {
        const saved = JSON.parse(sessionStorage.getItem(draftKey) || "null");
        if (saved && Number.isInteger(saved.step) && saved.step >= 0 && saved.step < questions.length &&
          saved.stamp > stamp - 86400000 && readAnswers(new URLSearchParams({...defaults,...saved.answers}))) {
          setAnswers(saved.answers);
          setStep(saved.step);
          setSource(referral || saved.source || "");
          stamp = saved.stamp;
        }
      } catch {}
      setStarted(stamp);
    });
    return () => {cancelAnimationFrame(frame);clearTimeout(timer.current);};
  }, [referral]);
  useEffect(() => {
    if (!started) return;
    // The auth callback carries submitted answers. Only unfinished questions resume here.
    try {
      if (step === questions.length) sessionStorage.removeItem(draftKey);
      else sessionStorage.setItem(draftKey,JSON.stringify({answers,step,source,stamp:started}));
    } catch { /* Answers remain available in memory for this signup. */ }
  }, [answers,step,started,source]);
  const question = questions[step];
  const options = question?.options.filter(o => o.key !== "sample" || answers.category === "robotics") || [];
  const reduced = () => window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  function change(next:number) {
    lock.current = true; setReverse(next < step); setLeaving(true);
    timer.current = setTimeout(() => {
      setStep(next); setLeaving(false); window.scrollTo(0,0);
      requestAnimationFrame(() => title.current?.focus({preventScroll:true}));
      timer.current = setTimeout(() => {lock.current=false;},reduced()?0:400);
    },reduced()?0:260);
  }
  function pick(value:string) {
    if (lock.current || !question || !started) return;
    lock.current = true;
    setAnswers(prev => {
      const updated = {...prev,[question.key]:value};
      if (updated.category !== "robotics" && updated.start === "sample") delete updated.start;
      return updated;
    });
    timer.current = setTimeout(() => change(step+1),reduced()?0:460);
  }
  function back() { if (!lock.current && step > 0) change(step-1); }
  useEffect(() => {
    const key = (event:KeyboardEvent) => {
      if (event.altKey || event.ctrlKey || event.metaKey || event.repeat || lock.current) return;
      if (event.key === "Escape") { back(); return; }
      if (question && /^[1-5]$/.test(event.key)) {
        const option=options[Number(event.key)-1]; if (option) pick(option.key);
      }
    };
    window.addEventListener("keydown",key); return () => window.removeEventListener("keydown",key);
  });
  const values={...defaults,...answers};
  const query=new URLSearchParams({...values,at:String(started)});
  if(source) query.set("ref",source);

  const delay=(i:number)=>({"--delay":i*45+"ms"} as CSSProperties);
  if (!question) return <AuthForm mode="signup" onboardingReturn={"/onboarding/finish?"+query} onboardingReview={
    <details className="ob-review"><summary>Your answers</summary>
      <dl>{questions.map((q,i)=><div key={q.key}><dt>{["Organizing","Used by","Main need","Starting with"][i]}</dt><dd>{q.options.find(o=>o.key===values[q.key])?.title}</dd></div>)}</dl>
      <button type="button" onClick={back}>Edit answers</button>
    </details>
  }/>;
  return <main className="ob ob-questions"><div className="bar">
    <button type="button" className="back" aria-label="Back" disabled={!step} onClick={back}><ChevronLeft size={16}/></button>
    <div className="track" role="progressbar" aria-label="Signup progress" aria-valuemin={0} aria-valuemax={4} aria-valuenow={step}><div className="fill" style={{width:step*25+"%"}}/></div>
    <button className="skip" hidden={!question} onClick={()=>{if(!lock.current && started){setAnswers(values);change(4);}}}>Skip</button>
  </div><div className="stage"><section key={step} className={["q",reverse?"reverse":"",leaving?"leaving":""].join(" ")}>
    <h1 id="ob-title" data-enter tabIndex={-1} ref={title}>{question?.title || "Create your account"}</h1>
    <p data-enter className="sub" style={delay(1)}>{question?.sub || "Your answers are saved to it."}</p>
    <div className="opts" role="group" aria-labelledby="ob-title">{options.map((o,i)=>{
      const selected=answers[question.key]===o.key;
      return <button data-enter style={delay(i+2)} className={"opt"+(selected?" on":"")} key={o.key} aria-pressed={selected} onClick={()=>pick(o.key)}>
        <span className={"ic"+(o.gradient?" tint g-"+o.gradient:"")}><o.icon aria-hidden/></span>
        <span className="tx"><b>{o.title}{o.key==="snap" && <span className="tag">Fastest</span>}</b>{o.sub && <span>{o.sub}</span>}</span>
        <span className="rd"><Check aria-hidden color="white" strokeWidth={3.4}/></span>
      </button>;
    })}</div>
  </section></div></main>;
}
