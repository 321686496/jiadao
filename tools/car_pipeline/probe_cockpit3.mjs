import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';

const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const OUT = path.join(DIR, '_probe6');
fs.mkdirSync(OUT, { recursive: true });
const HOST = 'file:///' + path.join(DIR, 'viewer_host.html').replaceAll('\\', '/');
const UID = '04925f2cea0c4090a58d13d88e3f16d9';
const spoof = () => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return 'NVIDIA Corporation'; if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } };
const sleep=(ms)=>new Promise(r=>setTimeout(r,ms));
const v3={add:(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],sub:(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],mul:(a,s)=>[a[0]*s,a[1]*s,a[2]*s],len:(a)=>Math.hypot(a[0],a[1],a[2])};
const UP=[0,0,1];
const ctx = await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw', { headless:false, executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe', viewport:{width:1600,height:720}, args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio']});
await ctx.addInitScript(spoof);
const page = await ctx.newPage();
await page.goto(HOST,{waitUntil:'domcontentloaded'});
await page.evaluate((uid)=>new Promise((resolve,reject)=>{ const iframe=document.getElementById('viewer'); const client=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('timeout')),180000); client.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,ui_general_controls:0,ui_help:0,ui_settings:0,ui_fullscreen:0,ui_loading:0,scrollwheel:1,double_click:0,shadow:1,success(api){window.__api=api;api.addEventListener('viewerready',()=>{clearTimeout(t);resolve();});api.start();},error(e){clearTimeout(t);reject(new Error(String(e)));}}); }),UID);
for (const f of page.frames()) if (f.url().includes('/embed')) await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view,.titlebar{display:none!important}'}).catch(()=>{});
await sleep(3200);
await page.evaluate(()=>new Promise(r=>window.__api.focusOnVisibleGeometries(0,()=>r())));
await sleep(1200);
const cam=await page.evaluate(()=>new Promise(r=>window.__api.getCameraLookAt((e,c)=>r(c))));
const C=cam.target.slice();
await page.evaluate(()=>new Promise(r=>{try{window.__api.setEnableCameraConstraints(false,()=>r());}catch(e){r();}}));
const env=await page.evaluate(()=>new Promise(r=>window.__api.getEnvironment((e,v)=>r(v))));
await page.evaluate((env)=>new Promise(r=>window.__api.setEnvironment({...env,shadowEnabled:false},()=>r())),env);
await page.evaluate(()=>new Promise(r=>window.__api.setFov(66,()=>r())));

const front=[0,1,0], right=[1,0,0];
const scale=0.2397, groundZ=-0.13, L=5.05;
const setCam=async(pos,t)=>{await page.evaluate(({pos,t})=>new Promise(r=>window.__api.setCameraLookAt(pos,t,0,()=>r())),{pos,t});await sleep(900);};
const shots=[];
for (const [lat,h,lon,tag] of [[-0.36,1.16,-0.09,'L_norm'],[0.36,1.16,-0.09,'R_norm'],[-0.36,1.30,-0.18,'L_high'],[-0.36,1.16,-0.02,'L_fwd']]) {
  const eye=v3.add([C[0],groundZ+h/scale,C[2]], v3.add(v3.mul(front,lon*L/scale), v3.mul(right,-lat/scale)));
  await setCam(eye, v3.add(eye, v3.add(v3.mul(front,6), v3.mul(UP,-0.6))));
  const buf=await page.screenshot({omitBackground:true});
  fs.writeFileSync(path.join(OUT,tag+'.png'),buf);
  shots.push({tag,buf});
  console.log(tag,'ok');
}
const cw=800,ch=360;
const comps=[];
for(let i=0;i<shots.length;i++){ const b=await sharp(shots[i].buf).resize(cw,ch,{fit:'contain',background:{r:245,g:246,b:248,alpha:1}}).png().toBuffer(); comps.push({input:b,left:(i%2)*cw,top:Math.floor(i/2)*ch}); }
await sharp({create:{width:cw*2,height:ch*2,channels:4,background:{r:245,g:246,b:248,alpha:1}}}).composite(comps).png().toFile(path.join(OUT,'sheet.png'));
await ctx.close();
console.log('done');
