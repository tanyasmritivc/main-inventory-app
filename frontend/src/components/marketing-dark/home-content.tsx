import {HeaderMarkup as SharedHeader} from "./public-chrome";
export {FooterMarkup} from "./public-chrome";
// Homepage and Solutions already mount the same scroll behavior via HeaderMotion.
export function HeaderMarkup(props: {cadHref?:string;currentPage?:string} = {}) {
  return <SharedHeader {...props} manageScroll={false}/>;
}
// Literal server-rendered copy and sample data from the supplied landing design.
export function BackgroundMarkup(){return (<canvas id={"x-bg"} aria-hidden={"true"}></canvas>);}
export function PinnedMarkup(){return (<section className={"pm"} id={"pm"}><div className={"pm-st"}><canvas id={"pmc"} aria-hidden={"true"}></canvas>
<div className={"pm-cp"}><h2 className={"x-h2"}>{"From a photo to a parts list."}<span >{"Scroll to watch FindEZ work."}</span></h2>
<div className={"pm-ph"}><div className={"pm-r on"}><i ></i><div className={"t"}>{"See every bin"}</div><div className={"d"}>{"Every pixel of the photo is read, every bin and everything in it."}</div></div>
<div className={"pm-r"}><i ></i><div className={"t"}>{"Pick out every part"}</div><div className={"d"}>{"Each part is separated from the clutter around it."}</div></div>
<div className={"pm-r"}><i ></i><div className={"t"}>{"Turn it into a list"}</div><div className={"d"}>{"Names and counts, ready for a quick review."}</div></div></div></div></div></section>);}
