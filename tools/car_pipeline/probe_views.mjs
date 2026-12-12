import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';

const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const OUT = path.join(DIR, '_probe2');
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
const v3 = {
  add: (a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],
  sub: (a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],
  mul: (a,s)=>[a[0]*s,a[1]*s,a[2]*s],
  len: (a)=>Math.hypot(a[0],a[1],a[2]),
  norm: (a)=>{const l=Math.hypot(a[0],a[1],a[2])||1;return [a[0]/l,a[1]/l,a[2]/l];},
};
const UP = [0,0,1];

const ctx = await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw', {
  headless: false,
  executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  viewport: { width: 1200, height: 900 },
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

const getCam = () => page.evaluate(() => new Promise((r) => window.__api.getCameraLookAt((e,c)=>r(c))));
const setCam = async (pos, target) => {
  const err = await page.evaluate(({pos,target}) => new Promise((r) => window.__api.setCameraLookAt(pos,target,0,(e)=>{ if (e === undefined) r(null); else r(null); })), {pos,target});
  return err;
};
const cam0 = await getCam();
const T = cam0.target.slice();
const R = v3.len(v3.sub(cam0.position, T));
const fov = await page.evaluate(() => new Promise((r)=>window.__api.getFov((e,f)=>r(f))));
const a0 = v3.norm([cam0.position[0]-T[0], cam0.position[1]-T[1], 0]);
console.log('T', T.map(n=>+n.toFixed(3)), 'R', R.toFixed(3), 'fov', fov, 'a0', a0.map(n=>+n.toFixed(3)));

const front = a0;
const right = [front[1], -front[0], 0];
const cases = {
  rearFar:   v3.add(T, v3.add(v3.mul(front, -3.0*R), v3.mul(UP, 0.9*R))),
  rearMid:   v3.add(T, v3.add(v3.mul(front, -2.2*R), v3.mul(UP, 0.45*R))),
  rearLow:   v3.add(T, v3.add(v3.mul(front, -2.6*R), v3.mul(UP, 0.18*R))),
  rearChase: v3.add(T, v3.add(v3.mul(front, -2.0*R), v3.mul(UP, 0.30*R))),
  frontFar:  v3.add(T, v3.add(v3.mul(front, 2.4*R), v3.mul(UP, 0.35*R))),
  sideR:     v3.add(T, v3.mul(right, 2.6*R)),
  sideL:     v3.add(T, v3.mul(right, -2.6*R)),
};
const rows = [];
for (const [name, pos] of Object.entries(cases)) {
  await setCam(pos, T);
  await sleep(2200);
  const c = await getCam();
  const d = v3.sub(c.position, T);
  const elev = Math.atan2(d[2], Math.hypot(d[0], d[1])) * 180 / Math.PI;
  const az = Math.atan2(d[1], d[0]) * 180 / Math.PI;
  const az0 = Math.atan2(pos[1]-T[1], pos[0]-T[0]) * 180 / Math.PI;
  const dist = v3.len(d);
  const buf = await page.screenshot({ omitBackground: true });
  fs.writeFileSync(path.join(OUT, `${name}.png`), buf);
  console.log(name, 'reqDist', v3.len(v3.sub(pos,T)).toFixed(2), 'actDist', dist.toFixed(2), 'reqElev', (Math.atan2(pos[2]-T[2], Math.hypot(pos[0]-T[0],pos[1]-T[1]))*180/Math.PI).toFixed(1), 'actElev', elev.toFixed(1), 'azErr', (az-az0).toFixed(1));
  rows.push({ name, buf });
}

// contact sheet, each cell 400x300
const cells = [];
for (const r of rows) {
  const b = await sharp(r.buf).resize(400, 300, { fit: 'contain', background: { r: 245, g: 246, b: 248, alpha: 1 } }).png().toBuffer();
  cells.push({ b });
}
const W = 400 * 3, H = 300 * 3;
const comps = cells.map((c, i) => ({ input: c.b, left: (i % 3) * 400, top: Math.floor(i / 3) * 300 }));
await sharp({ create: { width: W, height: H, channels: 4, background: { r: 245, g: 246, b: 248, alpha: 1 } } })
  .composite(comps).png().toFile(path.join(OUT, 'sheet.png'));
console.log('sheet written');
await ctx.close();
