import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return'NVIDIA Corporation'; if(p===37446)return'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } });
await page.setViewportSize({width:640,height:480});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
const base = await page.evaluate(() => new Promise((resolve,reject)=>{
  const iframe=document.getElementById('viewer'); iframe.style.width='640px'; iframe.style.height='480px';
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),120000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){ window.__api=api; api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});api.getCameraLookAt((e,cam)=>resolve(cam));}); api.start(); },error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
const T=base.target.map(v=>v*0.1);
console.log('T',T);
const shots=[['z30',[T[0],T[1],T[2]+30]],['z45',[T[0],T[1],T[2]+45]],['z60',[T[0],T[1],T[2]+60]],['zm30',[T[0],T[1],T[2]-30]]];
const tiles=[];
for (const [name,pos] of shots) {
  await page.evaluate(({pos,tgt})=>new Promise(r=>window.__api.setCameraLookAt(pos,tgt,0,()=>r())),{pos,tgt:T});
  await page.waitForTimeout(1300);
  const buf=await page.screenshot({omitBackground:true});
  fs.writeFileSync(`tools/car_pipeline/z_${name}.png`,buf);
  tiles.push(await sharp(buf).resize(640,480).toBuffer());
  const real=await page.evaluate(()=>new Promise(r=>window.__api.getCameraLookAt((e2,c)=>r(c))));
  console.log(name, real.position.map(v=>v.toFixed(1)).join(','));
}
await sharp({create:{width:1280,height:960,channels:4,background:{r:255,g:255,b:255,alpha:1}}}).composite(tiles.map((b,i)=>({input:b,left:(i%2)*640,top:Math.floor(i/2)*480}))).png().toFile('tools/car_pipeline/z_sheet.png');
await page.close();
