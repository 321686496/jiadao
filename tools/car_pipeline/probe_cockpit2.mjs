import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';

const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const OUT = path.join(DIR, '_probe4');
fs.mkdirSync(OUT, { recursive: true });
const HOST = 'file:///' + path.join(DIR, 'viewer_host.html').replaceAll('\\', '/');
const UID = process.env.UID || '04925f2cea0c4090a58d13d88e3f16d9';
const sp = { front: [0.07222358096420713, 0.9958531200239401, 0], right: [0.9958531200239401, -0.07222358096420713, 0], lengthUnits: 24.831679600775868, scale: 0.2033692477186365, height: 1.46 };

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
const v3 = { add:(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]], sub:(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]], mul:(a,s)=>[a[0]*s,a[1]*s,a[2]*s], len:(a)=>Math.hypot(a[0],a[1],a[2]) };
const UP=[0,0,1];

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

const pp = await page.evaluate(() => new Promise((r) => { try { window.__api.getPostProcessing((e,v)=>r(v)); } catch (err) { r('ERR '+err); } }));
console.log('POSTPROC', JSON.stringify(pp));
const env = await page.evaluate(() => new Promise((r) => { try { window.__api.getEnvironment((e,v)=>r(v)); } catch (err) { r('ERR '+err); } }));
console.log('ENV', JSON.stringify(env));

// 关闭相机约束
await page.evaluate(() => new Promise((r) => { try { window.__api.setEnableCameraConstraints(false, () => r()); } catch (e) { r(); } }));
await sleep(300);
console.log('constraints off');

const cam0 = await page.evaluate(() => new Promise((r) => window.__api.getCameraLookAt((e,c)=>r(c))));
const T = cam0.target.slice();
const front = sp.front, right = sp.right;
const L = sp.lengthUnits, s = sp.scale;
const groundZ = T[2] - (sp.height / s) / 2;
await page.evaluate(() => new Promise((r) => window.__api.setFov(66, () => r())));

const setCam = async (pos, target) => { await page.evaluate(({pos,target}) => new Promise((r)=>window.__api.setCameraLookAt(pos,target,0,()=>r())), {pos,target}); await sleep(700); };
const shots = [];
for (const [fm, h] of [[-0.18,1.10],[-0.10,1.18],[-0.02,1.18],[0.06,1.10]]) {
  const eye = v3.add([T[0], T[1], groundZ + h / s], v3.add(v3.mul(front, fm * L), v3.mul(right, -0.36 / s)));
  const look = v3.add(eye, v3.add(v3.mul(front, 6), v3.mul(UP, -0.9 / s)));
  await setCam(eye, look);
  const got = await page.evaluate(() => new Promise((r) => window.__api.getCameraLookAt((e,c)=>r(c))));
  console.log('f', fm, 'h', h, 'reqZ', eye[2].toFixed(2), 'gotZ', got.position[2].toFixed(2), 'gotDistToT', v3.len(v3.sub(got.position, T)).toFixed(2));
  const buf = await page.screenshot({ omitBackground: true });
  fs.writeFileSync(path.join(OUT, `ck_${fm}_${h}.png`), buf);
  shots.push(buf);
}
const cw=600, ch=338;
const comps = [];
for (let i=0;i<shots.length;i++){
  const b = await sharp(shots[i]).resize(cw,ch,{fit:'contain',background:{r:245,g:246,b:248,alpha:1}}).png().toBuffer();
  comps.push({input:b,left:(i%2)*cw,top:Math.floor(i/2)*ch});
}
await sharp({create:{width:cw*2,height:ch*2,channels:4,background:{r:245,g:246,b:248,alpha:1}}}).composite(comps).png().toFile(path.join(OUT,'sheet.png'));
console.log('done');
await ctx.close();
