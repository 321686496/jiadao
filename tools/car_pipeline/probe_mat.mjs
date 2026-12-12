import { chromium } from 'playwright-core';
import fs from 'node:fs';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return'NVIDIA Corporation'; if(p===37446)return'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } });
await page.setViewportSize({width:800,height:500});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
await page.evaluate(() => new Promise((resolve,reject)=>{
  const iframe=document.getElementById('viewer');
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),240000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){ window.__api=api; api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});resolve();}); api.start(); },error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
await page.waitForTimeout(3000);
const mats = await page.evaluate(()=>new Promise(r=>window.__api.getMaterialList((e,m)=>r(m))));
console.log('materials', mats?.length);
console.log(JSON.stringify(mats?.[0],null,1).slice(0,2000));
fs.writeFileSync('tools/car_pipeline/materials.json', JSON.stringify(mats,null,1));
await page.close();
