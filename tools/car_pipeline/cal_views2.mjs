import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => {
  for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) {
    if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return'NVIDIA Corporation'; if(p===37446)return'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); };
  }
});
await page.setViewportSize({width:1280,height:800});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
const base = await page.evaluate(() => new Promise((resolve,reject)=>{
  const iframe=document.getElementById('viewer'); iframe.style.width='1280px'; iframe.style.height='800px';
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),120000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){
    window.__api=api;
    api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});api.getCameraLookAt((e,cam)=>api.getFov((e2,fov)=>resolve({cam,fov})));});
    api.start();
  },error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
const s=0.1;
const P=base.cam.position.map(v=>v*s), T=base.cam.target.map(v=>v*s);
const R=Math.hypot(P[0]-T[0],P[1]-T[1],P[2]-T[2]);
const dx=P[0]-T[0], dz=P[2]-T[2], hl=Math.hypot(dx,dz);
const front=[dx/hl,0,dz/hl], right=[front[2],0,-front[0]];
console.log('P',P,'T',T,'R',R,'front',front);
const frames=page.frames();
async function setup(){ for (const f of page.frames()) if (f.url().includes('/embed')) { await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view{display:none!important}'}).catch(()=>{}); } }
await setup();
async function shot(name,pos,tgt,w=1280,h=800,wait=1000){
  await page.setViewportSize({width:w,height:h});
  await page.evaluate(({w,h})=>{document.getElementById('viewer').style.width=w+'px';document.getElementById('viewer').style.height=h+'px';},{w,h});
  await page.evaluate(({pos,tgt})=>new Promise(r=>window.__api.setCameraLookAt(pos,tgt,0,()=>r())),{pos,tgt});
  await page.waitForTimeout(wait);
  const buf=await page.screenshot({omitBackground:true});
  fs.writeFileSync(`tools/car_pipeline/v2_${name}.png`,buf);
  const st=await alphaBBox(buf,250);
  console.log(name, JSON.stringify(st));
}
async function alphaBBox(buf,thr){ const {data,info}=await sharp(buf).ensureAlpha().raw().toBuffer({resolveWithObject:true}); let x0=info.width,y0=info.height,x1=-1,y1=-1; for(let y=0;y<info.height;y++)for(let x=0;x<info.width;x++){if(data[(y*info.width+x)*4+3]>=thr){if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y;if(y>y1)y1=y;}} return {x0,y0,x1,y1,w:x1-x0+1,h:y1-y0+1}; }
await shot('default10',P,T);
await shot('top10',[T[0],T[1]+0.95*R,T[2]],T);
await shot('side10',[T[0]+right[0]*0.95*R,T[1],T[2]+right[2]*0.95*R],T);
await shot('chase10',[T[0]-front[0]*0.9*R,T[1]+0.28*R,T[2]-front[2]*0.9*R],[T[0],T[1],T[2]]);
await shot('card10',[T[0]+(front[0]*0.86-right[0]*0.5)*R,T[1]+0.2*R,T[2]+(front[2]*0.86-right[2]*0.5)*R],T);
await page.close();
