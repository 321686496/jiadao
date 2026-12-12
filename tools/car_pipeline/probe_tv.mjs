import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return'NVIDIA Corporation'; if(p===37446)return'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } });
await page.setViewportSize({width:700,height:700});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
const cam = await page.evaluate(() => new Promise((resolve,reject)=>{
  const iframe=document.getElementById('viewer'); iframe.style.width='700px'; iframe.style.height='700px';
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),120000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){ window.__api=api; api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});api.getCameraLookAt((e,cam)=>resolve(cam));}); api.start(); },error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
await page.waitForTimeout(1500);
for (const f of page.frames()) if (f.url().includes('/embed')) await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint{display:none!important}'}).catch(()=>{});
const s=0.1,P=cam.position.map(v=>v*s),T=cam.target.map(v=>v*s);
const dx=P[0]-T[0],dz=P[2]-T[2],hl=Math.hypot(dx,dz),front=[dx/hl,0,dz/hl];
const tiles=[];
async function setFront(d){ const pos=[T[0]+front[0]*d,T[1],T[2]+front[2]*d]; await page.evaluate(({pos,tgt})=>new Promise(r=>window.__api.setCameraLookAt(pos,tgt,0,()=>r())),{pos,tgt:T}); await page.waitForTimeout(1000); }
async function drag(dy){ await page.mouse.move(350,350); await page.mouse.down(); await page.mouse.move(350,350+dy,{steps:30}); await page.mouse.up(); await page.waitForTimeout(1000); }
async function snap(n){ const b=await page.screenshot({omitBackground:true}); fs.writeFileSync(`tools/car_pipeline/tv_${n}.png`,b); tiles.push(await sharp(b).resize(700,700).toBuffer()); }
await setFront(40); await snap('front40');
await drag(150); await snap('drag150');
await drag(100); await snap('drag250');
await drag(80); await snap('drag330');
await page.mouse.move(350,350); for(let i=0;i<5;i++){await page.mouse.wheel(0,240); await page.waitForTimeout(250);} await page.waitForTimeout(800); await snap('zoomout');
await sharp({create:{width:1400,height:2100,channels:4,background:{r:255,g:255,b:255,alpha:1}}}).composite(tiles.map((b,i)=>({input:b,left:(i%2)*700,top:Math.floor(i/2)*700}))).png().toFile('tools/car_pipeline/tv_sheet.png');
await page.close();
