import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return'NVIDIA Corporation'; if(p===37446)return'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } });
await page.setViewportSize({width:640,height:400});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
const base = await page.evaluate(() => new Promise((resolve,reject)=>{
  const iframe=document.getElementById('viewer'); iframe.style.width='640px'; iframe.style.height='400px';
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),120000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){ window.__api=api; api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});api.getCameraLookAt((e,cam)=>resolve(cam));}); api.start(); },error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
const s=0.1, P=base.position.map(v=>v*s), T=base.target.map(v=>v*s);
const R=Math.hypot(P[0]-T[0],P[1]-T[1],P[2]-T[2]);
const dx=P[0]-T[0],dz=P[2]-T[2],hl=Math.hypot(dx,dz),front=[dx/hl,0,dz/hl];
const tiles=[]; let i=0;
for (const elev of [0,15,30,45,60,75,85,90]) {
  const e=elev*Math.PI/180;
  const pos=[T[0]-front[0]*Math.cos(e)*R, T[1]+Math.sin(e)*R, T[2]-front[2]*Math.cos(e)*R];
  await page.evaluate(({pos,tgt})=>new Promise(r=>window.__api.setCameraLookAt(pos,tgt,0,()=>r())),{pos,tgt:T});
  await page.waitForTimeout(700);
  const real=await page.evaluate(()=>new Promise(r=>window.__api.getCameraLookAt((e2,c)=>r(c))));
  const buf=await page.screenshot({omitBackground:true});
  const f=`tools/car_pipeline/elev_${elev}.png`; fs.writeFileSync(f,buf); tiles.push(f);
  console.log(elev, 'real', real.position.map(v=>v.toFixed(1)).join(','), 'dist', Math.hypot(real.position[0]-real.target[0],real.position[1]-real.target[1],real.position[2]-real.target[2]).toFixed(1));
}
const imgs=tiles.map(f=>sharp(f).resize(640,400));
await sharp({create:{width:1280,height:1600,channels:4,background:{r:0,g:0,b:0,alpha:0}}}).composite([{input:await imgs[0].toBuffer(),left:0,top:0},{input:await imgs[1].toBuffer(),left:640,top:0},{input:await imgs[2].toBuffer(),left:0,top:400},{input:await imgs[3].toBuffer(),left:640,top:400},{input:await imgs[4].toBuffer(),left:0,top:800},{input:await imgs[5].toBuffer(),left:640,top:800},{input:await imgs[6].toBuffer(),left:0,top:1200},{input:await imgs[7].toBuffer(),left:640,top:1200}]).png().toFile('tools/car_pipeline/elev_sheet.png');
await page.close();
