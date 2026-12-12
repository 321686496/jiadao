import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const OUT = path.join(DIR, '_probe_glass'); fs.mkdirSync(OUT, { recursive: true });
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
await page.evaluate((uid)=>new Promise((resolve,reject)=>{ const iframe=document.getElementById('viewer'); const client=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('timeout')),200000); client.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,ui_general_controls:0,ui_help:0,ui_settings:0,ui_fullscreen:0,ui_loading:0,scrollwheel:1,double_click:0,shadow:1,success(api){window.__api=api;api.addEventListener('viewerready',()=>{clearTimeout(t);resolve();});api.start();},error(e){clearTimeout(t);reject(new Error(String(e)));}}); }),UID);
for (const f of page.frames()) if (f.url().includes('/embed')) await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view,.titlebar{display:none!important}'}).catch(()=>{});
await sleep(3000);
await page.evaluate(()=>new Promise(r=>{try{window.__api.setEnableCameraConstraints(false,()=>r());}catch(e){r();}}));
const env=await page.evaluate(()=>new Promise(r=>window.__api.getEnvironment((e,v)=>r(v))));
await page.evaluate((env)=>new Promise(r=>window.__api.setEnvironment({...env,shadowEnabled:false},()=>r())),env);

const C = info.C; const front = info.front; const right = info.right; const scale = info.scale; const groundZ = info.groundZ;
const eyeH = 1.10, lonF = -0.06, lat = 0.36;
const lonOff = lonF * 5.05 / scale, latOff = -lat / scale;
const eye = [C[0] + front[0]*lonOff + right[0]*latOff, C[1] + front[1]*lonOff + right[1]*latOff, groundZ + eyeH/scale];
const look = v3.add(eye, v3.add(v3.mul(front, 6), v3.mul(UP, -0.6)));
await page.evaluate(()=>new Promise(r=>window.__api.setFov(66,()=>r())));
await page.evaluate(({p,t})=>new Promise(r=>window.__api.setCameraLookAt(p,t,0,()=>r())),{p:eye,t:look});
await sleep(1200);

const shotBefore = await page.screenshot({ omitBackground: true });
fs.writeFileSync(path.join(OUT,'before.png'), shotBefore);

const mats = await page.evaluate(() => new Promise((r) => window.__api.getMaterialList((e,v)=>r(v))));
const glass = mats.filter((m) => /translucent|glass|window|glaz/i.test(m.name));
console.log('glass mats', glass.map(m=>m.name));
const res = await page.evaluate(({mats}) => new Promise((r) => {
  const gl = mats.filter((m) => /translucent|glass|window|glaz/i.test(m.name));
  let pending = gl.length, out = [];
  if (!pending) return r(['none']);
  for (const m of gl) {
    const next = JSON.parse(JSON.stringify(m));
    next.channels.Opacity.enable = true;
    next.channels.Opacity.factor = 0.04;
    next.channels.Opacity.type = 'alphaBlend';
    window.__api.setMaterial(m.id, next, (e) => { out.push(m.name + ':' + (e ? 'err' : 'ok')); if (--pending === 0) r(out); });
  }
}), {mats});
console.log('setMaterial', res);
await sleep(2000);
const shotAfter = await page.screenshot({ omitBackground: true });
fs.writeFileSync(path.join(OUT,'after.png'), shotAfter);

const stats = async (b) => { const {data,info} = await sharp(b).ensureAlpha().raw().toBuffer({resolveWithObject:true}); let t=0; for(let i=3;i<data.length;i+=4) if(data[i]<8) t++; return (t/(info.width*info.height)*100).toFixed(1); };
console.log('transparent% before', await stats(shotBefore), 'after', await stats(shotAfter));
await ctx.close();
