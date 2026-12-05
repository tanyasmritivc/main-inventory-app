import { Wrench, Cog, FlaskConical, Box, House, UserRound, UsersRound, Building2, Search, ChartNoAxesColumnIncreasing, Share2, ShoppingCart, Sparkles, Camera, Table2, Layers, Home, type LucideIcon } from "lucide-react";
import type { Answers } from "@/lib/onboarding-answers";
type Option = { key: string; title: string; icon: LucideIcon; sub?: string; gradient?: string };
type Question = { key: keyof Answers; title: string; sub: string; options: Option[] };
export const questions: Question[] = [
  { key: "category", title: "What are you organizing?", sub: "FindEZ sets up your first space for it.", options: [
    { key:"workshop", title:"Workshop or garage", sub:"Tools, parts, bins", icon:Wrench, gradient:"copper" },
    { key:"robotics", title:"Robotics or hardware", sub:"Parts, kits, prototypes", icon:Cog, gradient:"slate" },
    { key:"lab", title:"Lab or classroom", sub:"Equipment and supplies", icon:FlaskConical, gradient:"sage" },
    { key:"business", title:"Business", sub:"Stock, supplies, assets", icon:Box, gradient:"maroon" },
    { key:"home", title:"Home", sub:"Closets, garage, kitchen", icon:House, gradient:"dusk" }] },
  { key:"people", title:"Who will use FindEZ?", sub:"Sharing is set up to match.", options:[
    { key:"solo",title:"Just me",sub:"Your personal organization",icon:UserRound },
    { key:"household",title:"Me and my household",sub:"Family or roommates",icon:Home },
    { key:"team",title:"A team or class",sub:"A club, lab, class or robotics team",icon:UsersRound },
    { key:"org",title:"A company or organization",sub:"Shared across departments or sites",icon:Building2 }] },
  { key:"need",title:"What should FindEZ help with most?",sub:"Your first suggestions are picked from this.",options:[
    {key:"find",title:"Finding things when I need them",icon:Search},
    {key:"counts",title:"Knowing what is running low",icon:ChartNoAxesColumnIncreasing},
    {key:"shared",title:"Keeping track of shared or borrowed items",icon:Share2},
    {key:"dupes",title:"Not buying things I already own",icon:ShoppingCart},
    {key:"setup",title:"Getting started from scratch",icon:Sparkles}] },
  { key:"start",title:"How do you want to start?",sub:"You can do all three later.",options:[
    {key:"snap",title:"Snap a shelf",sub:"FindEZ lists everything in one photo",icon:Camera},
    {key:"sheet",title:"Import a spreadsheet",sub:"CSV or Excel, straight into your space",icon:Table2},
    {key:"sample",title:"Try a sample space",sub:"Explore a filled space first",icon:Layers}] },
];
