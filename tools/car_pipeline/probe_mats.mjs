import { chromium } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const HOST = 'file:///' + path.join(DIR, 'viewer_host.html').replaceAll('\\', '/');
const UID = process.env.UID || '04925f2cea0c4090a58d13d88e3f16d9';
const spoof = () => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return 'NVIDIA Corporation'; if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } };
const sleep=(ms)=>new Promise(r=>setTimeout(r,ms));
const ctx = await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw', { headless:false, executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe', viewport:{width:900,height:700}, args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio']});
await ctx.addInitScript(spoof);
const page = await ctx.newPage();
await page.goto(HOST,{waitUntil:'domcontentloaded'});
await page.evaluate((uid)=>new Promise((resolve,reject)=>{ const iframe=document.getElementById('viewer'); const client=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('timeout')),200000); client.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,ui_general_controls:0,ui_help:0,ui_settings:0,ui_fullscreen:0,ui_loading:0,scrollwheel:1,double_click:0,shadow:1,success(api){window.__api=api;api.addEventListener('viewerready',()=>{clearTimeout(t);resolve();});api.start();},error(e){clearTimeout(t);reject(new Error(String(e)));}}); }),UID);
await sleep(3000);
const mats = await page.evaluate(() => new Promise((r) => {
  const timer = setTimeout(() => r({ timeout: true }), 25000);
  try { window.__api.getMaterialList((e, v) => { clearTimeout(timer); r(v); }); } catch (err) { clearTimeout(timer); r({ err: String(err) }); }
}));
fs.writeFileSync(path.join(DIR, '_probe_mats.json'), JSON.stringify(mats, null, 1));
const arr = Array.isArray(mats) ? mats : (mats && (mats.length ? mats : Object.values(mats)));
console.log('COUNT', Array.isArray(arr) ? arr.length : 'n/a', 'raw', JSON.stringify(mats).slice(0, 300));
if (Array.isArray(arr)) {
  for (const m of arr.slice(0, 80)) {
    console.log([m.name, m.uid, m.alphaMode, m.opacity, m.transparent, m.channelAlphaMode].join(' | '));
  }
}
await ctx.close();
