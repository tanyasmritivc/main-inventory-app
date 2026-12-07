const categories = new Set(['Shop stock','Warehouse','Machines','Engineering','Robotics']);
const buttons = new Set(['download_iphone','open_web_app','nav_download','nav_demo']);
const reject = () => new Response(null,{status:400});

export async function POST(request:Request) {
  if(request.headers.get('sec-fetch-site')==='cross-site')return reject();
  if(Number(request.headers.get('content-length'))>512)return reject();
  const reader=request.body?.getReader();
  if(!reader)return reject();
  let size=0, text='';
  const decoder=new TextDecoder();
  try {
    while(true){
      const {value,done}=await reader.read();
      if(done)break;
      size+=value.length;
      if(size>512){await reader.cancel();return reject();}
      text+=decoder.decode(value,{stream:true});
    }
    const event=JSON.parse(text+decoder.decode());
    if(!event || Object.keys(event).sort().join(',')!=='name,props' || !event.props || typeof event.props!=='object')return reject();
    const fields=Object.keys(event.props).sort().join(',');
    if(event.name==='hero_category_click' && fields==='category' && categories.has(event.props.category)){
      console.info(JSON.stringify({name:event.name,category:event.props.category}));
    }else if(event.name==='hero_cta_click' && fields==='cta,scene' && buttons.has(event.props.cta) && categories.has(event.props.scene)){
      console.info(JSON.stringify({name:event.name,cta:event.props.cta,scene:event.props.scene}));
    }else return reject();
    return new Response(null,{status:204});
  }catch{return reject();}
}
