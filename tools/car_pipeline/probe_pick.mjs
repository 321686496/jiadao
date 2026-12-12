import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';

const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const OUT = path.join(DIR, '_probe5');
fs.mkdirSync(OUT, { recursive: true });
const HOST = 'file:///' + path.join(DIR, 'viewer_host.html').replaceAll('\\', '/');
const UID = process.env.UID || '04925f2cea0c4090a58d13d88e3f16d9';

const spoof = () => {
  for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) {
    if (!C) continue;
    const orig = C.prototype.getParameter;
    C.prototype.getParameter = function (p) {
      if (p === 37445) return 'NVIDIA Corporation';
      if (p === 37446) return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';
      return orig.call(this, p);
    };
  }
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const v3 = { add:(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]], sub:(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]], mul:(a,s)=>[a[0]*s,a[1]*s,a[2]*s], len:(a)=>Math.hypot(a[0],a[1],a[2]), norm:(a)=>{const l=Math.hypot(a[0],a[1],a[2])||1;return [a[0]/l,a[1]/l,a[2]/l];} };

const ctx = await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw', {
  headless: false,
  executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  viewport: { width: 1100, height: 1100 },
  args: ['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio'],
});
await ctx.addInitScript(spoof);
const page = await ctx.newPage();
await page.goto(HOST, { waitUntil: 'domcontentloaded' });
await page.evaluate((uid) => new Promise((resolve, reject) => {
  const iframe = document.getElementById('viewer');
  const client = new Sketchfab(iframe);
  const timer = setTimeout(() => reject(new Error('viewer timeout')), 180000);
  client.init(uid, {
    autostart: 1, transparent: 1, continuousRender: 1,
    ui_infos: 0, ui_controls: 0, ui_stop: 0, ui_watermark: 0, ui_annotations: 0,
    ui_hint: 0, ui_general_controls: 0, ui_help: 0, ui_settings: 0, ui_fullscreen: 0,
    ui_loading: 0, scrollwheel: 1, double_click: 0, shadow: 1,
    success(api) {
      window.__api = api;
      api.addEventListener('viewerready', () => { clearTimeout(timer); api.removeAllAnnotations(()=>{}); resolve(); });
      api.start();
    },
    error(e) { clearTimeout(timer); reject(new Error(String(e))); },
  });
}), UID);
for (const f of page.frames()) {
  if (!f.url().includes('/embed')) continue;
  await f.addStyleTag({ content: '.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view,.titlebar{display:none!important}' }).catch(()=>{});
}
await sleep(3200);

const env = await page.evaluate(() => new Promise((r) => window.__api.getEnvironment((e,v)=>r(v))));
console.log('ENV', JSON.stringify(env));
await page.evaluate((env) => new Promise((r) => window.__api.setEnvironment({ ...env, shadowEnabled: false }, () => r())), env);
await sleep(1200);

const cam0 = await page.evaluate(() => new Promise((r) => window.__api.getCameraLookAt((e,c)=>r(c))));
const T = cam0.target.slice();
const R = v3.len(v3.sub(cam0.position, T));
const a0 = v3.norm([cam0.position[0]-T[0], cam0.position[1]-T[1], 0]);
console.log('T', T, 'R', R);

// 关闭约束，直接设置垂直俯视
await page.evaluate(() => new Promise((r) => { try { window.__api.setEnableCameraConstraints(false, () => r()); } catch (e) { r(); } }));
const posTop = [T[0] + a0[0]*0.001, T[1] + a0[1]*0.001, T[2] + 2.4*R];
await page.evaluate(({p,t}) => new Promise((r)=>window.__api.setCameraLookAt(p,t,0,()=>r())), {p:posTop, t:T});
await sleep(1500);
const camTop = await page.evaluate(() => new Promise((r) => window.__api.getCameraLookAt((e,c)=>r(c))));
console.log('camTop', JSON.stringify(camTop));
const buf = await page.screenshot({ omitBackground: true });
fs.writeFileSync(path.join(OUT, 'top.png'), buf);

// 计算 bbox：只保留高 alpha 且非中性暗色（排除阴影）
const { data, info } = await sharp(buf).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
let x0=info.width,y0=info.height,x1=-1,y1=-1;
for (let y=0;y<info.height;y++) for (let x=0;x<info.width;x++) {
  const o=(y*info.width+x)*4, a=data[o+3], r=data[o], g=data[o+1], b=data[o+2];
  const mx=Math.max(r,g,b), mn=Math.min(r,g,b);
  const colorful = (mx-mn) > 14;
  const bright = mx > 90;
  if (a > 240 && (colorful || bright)) { if(x<x0)x0=x; if(x>x1)x1=x; if(y<y0)y0=y; if(y>y1)y1=y; }
}
console.log('CARBOX', {x0,y0,x1,y1,w:x1-x0+1,h:y1-y0+1});

const pick = (x, y) => page.evaluate(({x,y}) => new Promise((r) => { try { window.__api.pickFromScreen(x, y, (e, v) => r(v)); } catch (err) { r(null); } }), {x,y});
const pts = [];
const cx = Math.round((x0+x1)/2), cy = Math.round((y0+y1)/2);
for (const [dx,dy] of [[0,0],[0,-0.3],[0,0.3],[-0.25,0],[0.25,0]]) {
  const px = Math.round(cx + dx*(x1-x0)), py = Math.round(cy + dy*(y1-y0));
  const v = await pick(px, py);
  console.log('pick', px, py, JSON.stringify(v));
  pts.push({px,py,v});
}
// 尝试官方 focus
const before = await page.evaluate(() => new Promise((r) => window.__api.getCameraLookAt((e,c)=>r(c))));
await page.evaluate(() => new Promise((r) => { try { window.__api.focusOnVisibleGeometries(0, () => r()); } catch(e) { r(); } }));
await sleep(1500);
const after = await page.evaluate(() => new Promise((r) => window.__api.getCameraLookAt((e,c)=>r(c))));
console.log('focus before', JSON.stringify(before), 'after', JSON.stringify(after));
await ctx.close();

