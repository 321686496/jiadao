import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return'NVIDIA Corporation'; if(p===37446)return'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } });
await page.setViewportSize({width:700,height:500});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
const cam = await page.evaluate(() => new Promise((resolve,reject)=>{
  const iframe=document.getElementById('viewer'); iframe.style.width='700px'; iframe.style.height='500px';
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),120000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){ window.__api=api; api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});resolve();}); api.start(); },error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
await page.waitForTimeout(3500);
for (const f of page.frames()) if (f.url().includes('/embed')) await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint{display:none!important}'}).catch(()=>{});
const camNow = await page.evaluate(()=>new Promise(r=>window.__api.getCameraLookAt((e,c)=>r(c))));
console.log('settled', JSON.stringify(camNow));
await page.screenshot({path:'tools/car_pipeline/conv_ref.png',omitBackground:true});
const P=camNow.position, T=camNow.target;
const candidates = {
  a: [[P[0], P[2], -P[1]],[T[0], T[2], -T[1]]],
  b: [[P[0], -P[2], P[1]],[T[0], -T[2], T[1]]],
  c: [[P[0], P[2], P[1]],[T[0], T[2], T[1]]],
};
for (const [k,[pos,tgt]] of Object.entries(candidates)) {
  await page.evaluate(({pos,tgt})=>new Promise(r=>window.__api.setCameraLookAt(pos,tgt,0,()=>r())),{pos,tgt});
  await page.waitForTimeout(1200);
  await page.screenshot({path:`tools/car_pipeline/conv_${k}.png`,omitBackground:true});
  const real=await page.evaluate(()=>new Promise(r=>window.__api.getCameraLookAt((e,c)=>r(c))));
  console.log(k, JSON.stringify(real.position.map(v=>+v.toFixed(1))));
}
await sharp({create:{width:1400,height:1000,channels:4,background:{r:255,g:255,b:255,alpha:1}}}).composite([
 {input:'tools/car_pipeline/conv_ref.png',left:0,top:0},{input:'tools/car_pipeline/conv_a.png',left:700,top:0},{input:'tools/car_pipeline/conv_b.png',left:0,top:500},{input:'tools/car_pipeline/conv_c.png',left:700,top:500},
]).png().toFile('tools/car_pipeline/conv_sheet.png');
await page.close();
