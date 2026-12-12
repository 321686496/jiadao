import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return'NVIDIA Corporation'; if(p===37446)return'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } });
await page.setViewportSize({width:800,height:600});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
await page.evaluate(() => new Promise((resolve,reject)=>{
  const iframe=document.getElementById('viewer'); iframe.style.width='800px'; iframe.style.height='600px';
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),120000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){ window.__api=api; api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});resolve();}); api.start(); },error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
await page.waitForTimeout(1200);
for (const f of page.frames()) if (f.url().includes('/embed')) await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint{display:none!important}'}).catch(()=>{});
const tiles=[];
async function snap(n){ const b=await page.screenshot({omitBackground:true}); fs.writeFileSync(`tools/car_pipeline/down_${n}.png`,b); tiles.push(await sharp(b).resize(800,600).toBuffer()); }
async function drag(dy){ await page.mouse.move(400,300); await page.mouse.down(); await page.mouse.move(400,300+dy,{steps:25}); await page.mouse.up(); await page.waitForTimeout(900); }
await drag(120); await snap('120');
await drag(180); await snap('300');
await drag(200); await snap('500');
await page.mouse.move(400,300); await page.mouse.wheel(0,900); await page.waitForTimeout(1200); await snap('zoomout');
await sharp({create:{width:1600,height:1200,channels:4,background:{r:255,g:255,b:255,alpha:1}}}).composite(tiles.map((b,i)=>({input:b,left:(i%2)*800,top:Math.floor(i/2)*600}))).png().toFile('tools/car_pipeline/down_sheet.png');
await page.close();
