import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const HOST = 'file:///' + path.join(DIR, 'viewer_host.html').replaceAll('\\', '/');
const UID = '04925f2cea0c4090a58d13d88e3f16d9';
const spoof = () => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return 'NVIDIA Corporation'; if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } };
const sleep=(ms)=>new Promise(r=>setTimeout(r,ms));
const ctx = await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw', { headless:false, executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe', viewport:{width:1200,height:540}, args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio']});
await ctx.addInitScript(spoof);
const page = await ctx.newPage();
page.on('console', m => { if (/err|Error/.test(m.text())) console.log('console:', m.text().slice(0,300)); });
await page.goto(HOST,{waitUntil:'domcontentloaded'});
await page.evaluate((uid)=>new Promise((resolve,reject)=>{ const iframe=document.getElementById('viewer'); const client=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('timeout')),200000); client.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,ui_general_controls:0,ui_help:0,ui_settings:0,ui_fullscreen:0,ui_loading:0,scrollwheel:1,double_click:0,shadow:1,success(api){window.__api=api;api.addEventListener('viewerready',()=>{clearTimeout(t);resolve();});api.start();},error(e){clearTimeout(t);reject(new Error(String(e)));}}); }),UID);
await sleep(3000);
const mats = await page.evaluate(() => new Promise((r) => window.__api.getMaterialList((e,v)=>r(v))));
const glass = mats.find(m=>/translucent/i.test(m.name));
console.log('glass id', glass.id, 'keys', Object.keys(glass));
// 变体 1：只传 channels
const r1 = await page.evaluate((g) => new Promise((r) => window.__api.setMaterial(g.id, { channels: { Opacity: { enable: true, factor: 0.03, type: 'alphaBlend' } } }, (e) => r(String(e)))), glass);
console.log('variant1 partial channels ->', r1);
// 变体 2：完整对象 + version+1
const g2 = JSON.parse(JSON.stringify(glass)); g2.version = (g2.version||1)+1; g2.channels.Opacity.enable = true; g2.channels.Opacity.factor = 0.03;
const r2 = await page.evaluate((g) => new Promise((r) => window.__api.setMaterial(g.id, g, (e) => r(String(e)))), g2);
console.log('variant2 full+version ->', r2);
// 变体 3：hide 节点
const nodes = await page.evaluate(() => new Promise((r) => window.__api.getNodeMap((e,v)=>r(v))));
const glassId = glass.id;
const hits = [];
(function walk(n){ if(!n||typeof n!=='object')return; if(n.materialID===glassId) hits.push(n); for(const k of Object.keys(n)){const v=n[k]; if(v&&typeof v==='object') walk(v);} })(nodes);
console.log('glass nodes', hits.map(h=>({name:h.name, instanceID:h.instanceID})));
for (const h of hits.slice(0,3)) {
  const rr = await page.evaluate((id) => new Promise((r) => { try { window.__api.hide(id, (e)=>r(String(e))); } catch(err) { r('throw '+err); } }), h.instanceID);
  console.log('hide', h.instanceID, '->', rr);
}
await sleep(1500);
const buf = await page.screenshot({ omitBackground: true });
fs.writeFileSync(path.join(DIR, '_probe_glass', 'after2.png'), buf);
const {data,info} = await sharp(buf).ensureAlpha().raw().toBuffer({resolveWithObject:true});
let t=0; for(let i=3;i<data.length;i+=4) if(data[i]<8) t++;
console.log('transparent%', (t/(info.width*info.height)*100).toFixed(1));
await ctx.close();
