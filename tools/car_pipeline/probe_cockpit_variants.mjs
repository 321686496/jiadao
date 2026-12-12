import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const OUT = path.join(DIR, '_probe_glass');
fs.mkdirSync(OUT, { recursive: true });
const HOST = 'file:///' + path.join(DIR, 'viewer_host.html').replaceAll('\\', '/');
const UID = '04925f2cea0c4090a58d13d88e3f16d9';
const info = JSON.parse(fs.readFileSync(path.join(DIR, '_shots', 'audi_a6_c8_info.json'), 'utf8'));
const spoof = () => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return 'NVIDIA Corporation'; if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } };
const sleep=(ms)=>new Promise(r=>setTimeout(r,ms));
const v3={add:(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],mul:(a,s)=>[a[0]*s,a[1]*s,a[2]*s]};
const UP=[0,0,1];
const ctx = await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw', { headless:false, executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe', viewport:{width:1600,height:720}, args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio']});
await ctx.addInitScript(spoof);
const page = await ctx.newPage();
await page.goto(HOST,{waitUntil:'domcontentloaded'});
await page.evaluate((uid)=>new Promise((resolve,reject)=>{ const iframe=document.getElementById('viewer'); const client=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('timeout')),300000); client.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,ui_general_controls:0,ui_help:0,ui_settings:0,ui_fullscreen:0,ui_loading:0,scrollwheel:1,double_click:0,shadow:1,success(api){window.__api=api;api.addEventListener('viewerready',()=>{clearTimeout(t);resolve();});api.start();},error(e){clearTimeout(t);reject(new Error(String(e)));}}); }),UID);
for (const f of page.frames()) if (f.url().includes('/embed')) await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view,.titlebar{display:none!important}'}).catch(()=>{});
await sleep(3000);
await page.evaluate(()=>new Promise(r=>{try{window.__api.setEnableCameraConstraints(false,()=>r());}catch(e){r();}}));
const env=await page.evaluate(()=>new Promise(r=>window.__api.getEnvironment((e,v)=>r(v))));
await page.evaluate((env)=>new Promise(r=>window.__api.setEnvironment({...env,shadowEnabled:false},()=>r())),env);
const C=info.C, front=info.front, right=info.right, scale=info.scale, groundZ=info.groundZ;
const lonOff=-0.06*5.05/scale, latOff=-0.36/scale;
const eye=[C[0]+front[0]*lonOff+right[0]*latOff, C[1]+front[1]*lonOff+right[1]*latOff, groundZ+1.10/scale];
const look=v3.add(eye, v3.add(v3.mul(front,6), v3.mul(UP,-0.6)));
await page.evaluate(()=>new Promise(r=>window.__api.setFov(66,()=>r())));
await page.evaluate(({p,t})=>new Promise(r=>window.__api.setCameraLookAt(p,t,0,()=>r())),{p:eye,t:look});
await sleep(1200);
const mats = await page.evaluate(() => new Promise((r) => window.__api.getMaterialList((e,v)=>r(v))));
const nodes = await page.evaluate(() => new Promise((r) => window.__api.getNodeMap((e,v)=>r(v))));
const byMat = new Map(); const seen = new Set();
(function walk(n){ if(!n||typeof n!=='object'||seen.has(n))return; seen.add(n); if(n.materialID&&n.instanceID!==undefined){ if(!byMat.has(n.materialID))byMat.set(n.materialID,new Set()); byMat.get(n.materialID).add(n.instanceID);} for(const k of Object.keys(n)){const v=n[k]; if(v&&typeof v==='object')walk(v);} })(nodes);
const byName = new Map(mats.map(m=>[m.name, [...(byMat.get(m.id)||[])]]));
const hide = (id)=>page.evaluate((id)=>new Promise(r=>window.__api.hide(id,()=>r())),id);
const show = (id)=>page.evaluate((id)=>new Promise(r=>window.__api.show(id,()=>r())),id);
async function shot(name){
  await sleep(700);
  const buf=await page.screenshot({omitBackground:true});
  fs.writeFileSync(path.join(OUT,`a6_${name}.png`),buf);
  const {data,info:im}=await sharp(buf).ensureAlpha().raw().toBuffer({resolveWithObject:true});
  let bandT=0,bandN=0,dashOpaque=0,dashN=0;
  const y0=Math.round(im.height*0.30),y1=Math.round(im.height*0.52),y2=Math.round(im.height*0.62),y3=Math.round(im.height*0.96);
  for(let y=y0;y<y1;y++)for(let x=0;x<im.width;x++){bandN++;if(data[(y*im.width+x)*4+3]<8)bandT++;}
  for(let y=y2;y<y3;y++)for(let x=0;x<im.width;x++){dashN++;if(data[(y*im.width+x)*4+3]>=8)dashOpaque++;}
  console.log(name,'bandClear',(bandT/bandN*100).toFixed(1),'dashSolid',(dashOpaque/dashN*100).toFixed(1));
}
await shot('none');
for (const name of ['material_0','material_3','material_5','Metallic']) {
  for(const id of byName.get(name)||[]) await hide(id);
  await shot(name);
  for(const id of byName.get(name)||[]) await show(id);
}
for(const id of byName.get('material_3')||[]) await hide(id);
for(const id of byName.get('material_5')||[]) await hide(id);
await shot('material_3_5');
for(const id of byName.get('material_3')||[]) await show(id);
for(const id of byName.get('material_5')||[]) await show(id);
for(const id of byName.get('material_0')||[]) await hide(id);
for(const id of byName.get('material_3')||[]) await hide(id);
await shot('material_0_3');
await ctx.close();
