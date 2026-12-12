import { chromium } from 'playwright-core';
import sharp from 'sharp';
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
console.log('base', JSON.stringify(base));
const {position:P0,target:T0}=base.cam;
const R=Math.hypot(P0[0]-T0[0],P0[1]-T0[1],P0[2]-T0[2]);
const dx=P0[0]-T0[0], dz=P0[2]-T0[2], hl=Math.hypot(dx,dz);
const front=[dx/hl,0,dz/hl]; const right=[front[2]*1,0,-front[0]*1]; // cross(front, up) = (fz,0,-fx)
console.log('R',R,'front',front,'right',right);
async function shot(name,pos,tgt,wait=900){
  await page.evaluate(({pos,tgt})=>new Promise(r=>window.__api.setCameraLookAt(pos,tgt,0,()=>r())),{pos,tgt});
  await page.waitForTimeout(wait);
  await page.screenshot({path:`tools/car_pipeline/cal_${name}.png`,omitBackground:true});
  const real=await page.evaluate(()=>new Promise(r=>window.__api.getCameraLookAt((e,c)=>r(c))));
  console.log(name,'pos',pos.map(v=>v.toFixed(1)).join(','),'-> real',real.position.map(v=>v.toFixed(1)).join(','),'target',real.target.map(v=>v.toFixed(1)).join(','));
}
await shot('default',P0.slice(),T0.slice());
await shot('behind',[T0[0]-front[0]*R, T0[1]+0.30*R, T0[2]-front[2]*R],T0.slice());
await shot('top',[T0[0],T0[1]+R,T0[2]],T0.slice());
await shot('side',[T0[0]+right[0]*R,T0[1],T0[2]+right[2]*R],T0.slice());
await shot('card',[T0[0]+(front[0]*0.82+(-right[0])*0.57)*R, T0[1]+0.22*R, T0[2]+(front[2]*0.82+(-right[2])*0.57)*R],T0.slice());
await page.close();
