import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';

const DIR = path.dirname(new URL(import.meta.url).pathname.replace(/^\//, ''));
const OUT = path.join(DIR, '_probe_models');
fs.mkdirSync(OUT, { recursive: true });
const HOST = 'file:///' + path.join(DIR, 'viewer_host.html').replaceAll('\\', '/');
const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe';

const TARGETS = [
  ['a8_d4_szymon', '44f95a01a6774b07b3a7fb7fa5bafc7b'],
  ['a8_2011_niev', '034ca2941e704dcfb286cd1800c08e08'],
  ['p911_carreraS_car2022', '97785983d3a949cf87e9ee6bf49f4032'],
  ['p911_carrera4s_car2022', 'a38a94062bbd471e868084af2886d7da'],
  ['p911_turboS_992', '86b221dd27514b408f8a8ed4e625bbea'],
  ['p911_2015_midpoly', '4cef7c1e22ab40fd937507eae9a62cd8'],
];

const spoof = () => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return 'NVIDIA Corporation'; if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } };
const sleep=(ms)=>new Promise(r=>setTimeout(r,ms));

const ctx = await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw', { headless:false, executablePath:CHROME, viewport:{width:700,height:700}, args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio']});
await ctx.addInitScript(spoof);

const rows = [];
for (const [tag, uid] of TARGETS) {
  const page = await ctx.newPage();
  try {
    await page.goto(HOST, { waitUntil: 'domcontentloaded' });
    await page.evaluate((uid) => new Promise((resolve, reject) => {
      const iframe = document.getElementById('viewer');
      const client = new Sketchfab(iframe);
      const t = setTimeout(() => reject(new Error('timeout')), 200000);
      client.init(uid, { autostart:1, transparent:1, continuousRender:1, ui_infos:0, ui_controls:0, ui_stop:0, ui_watermark:0, ui_annotations:0, ui_hint:0, ui_general_controls:0, ui_help:0, ui_settings:0, ui_fullscreen:0, ui_loading:0, scrollwheel:1, double_click:0, shadow:0,
        success(api){ window.__api=api; api.addEventListener('viewerready',()=>{ clearTimeout(t); resolve(); }); api.start(); },
        error(e){ clearTimeout(t); reject(new Error(String(e))); } });
    }), uid);
    for (const f of page.frames()) if (f.url().includes('/embed')) await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view,.titlebar{display:none!important}'}).catch(()=>{});
    await sleep(3000);
    await page.evaluate(()=>new Promise(r=>{try{window.__api.focusOnVisibleGeometries(0,()=>r());}catch(e){r();}}));
    await sleep(1200);
    await page.evaluate(()=>new Promise(r=>{try{window.__api.setEnableCameraConstraints(false,()=>r());}catch(e){r();}}));
    const cam = await page.evaluate(()=>new Promise(r=>window.__api.getCameraLookAt((e,c)=>r(c))));
    const C = cam.target.slice();
    const R = Math.hypot(cam.position[0]-C[0], cam.position[1]-C[1], cam.position[2]-C[2]);
    await page.evaluate(()=>new Promise(r=>window.__api.setFov(32,()=>r())));
    const d = 1.7 * R;
    await page.evaluate(({p,t})=>new Promise(r=>window.__api.setCameraLookAt(p,t,0,()=>r())), { p:[C[0], C[1], C[2]+d], t:C });
    await sleep(1400);
    const buf = await page.screenshot({ omitBackground: true });
    fs.writeFileSync(path.join(OUT, tag + '.png'), buf);
    const { data, info } = await sharp(buf).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    let x0=info.width,y0=info.height,x1=-1,y1=-1;
    for (let y=0;y<info.height;y++) for (let x=0;x<info.width;x++) if (data[(y*info.width+x)*4+3] >= 20) { if(x<x0)x0=x; if(x>x1)x1=x; if(y<y0)y0=y; if(y>y1)y1=y; }
    const w = x1-x0+1, h = y1-y0+1;
    console.log(tag, 'bbox', w, 'x', h, 'aspect', (h/w).toFixed(2), 'R', R.toFixed(2));
    rows.push({ tag, w, h, aspect: h/w });
  } catch (e) {
    console.log(tag, 'FAIL', e.message);
    rows.push({ tag, fail: e.message });
  } finally {
    await page.close().catch(()=>{});
  }
}

const cw=350, ch=350, cols=3, n=rows.length;
const comps=[];
for (let i=0;i<rows.length;i++){
  const f = path.join(OUT, rows[i].tag + '.png');
  if (!fs.existsSync(f)) continue;
  const b = await sharp(f).resize(cw,ch,{fit:'contain',background:{r:240,g:241,b:243,alpha:1}}).png().toBuffer();
  comps.push({input:b,left:(i%cols)*cw,top:Math.floor(i/cols)*ch});
}
await sharp({create:{width:cw*cols,height:ch*Math.ceil(n/cols),channels:4,background:{r:240,g:241,b:243,alpha:1}}}).composite(comps).png().toFile(path.join(OUT,'sheet.png'));
console.log('sheet ok');
await ctx.close();
