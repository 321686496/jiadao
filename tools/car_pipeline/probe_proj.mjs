import { chromium } from 'playwright-core';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o=C.prototype.getParameter; C.prototype.getParameter=function(p){ if(p===37445)return'NVIDIA Corporation'; if(p===37446)return'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this,p); }; } });
await page.setViewportSize({width:1000,height:800});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
await page.evaluate(() => new Promise((resolve,reject)=>{
  const iframe=document.getElementById('viewer'); iframe.style.width='1000px'; iframe.style.height='800px';
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),120000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){ window.__api=api; api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});resolve();}); api.start(); },error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
await page.waitForTimeout(3500);
const out = await page.evaluate(() => new Promise((resolve) => {
  const api = window.__api;
  api.getCameraLookAt((e, cam) => {
    const T = cam.target;
    const pts = { T, x: [T[0]+10,T[1],T[2]], y: [T[0],T[1]+10,T[2]], z: [T[0],T[1],T[2]+10] };
    const res = {};
    let left = 4;
    for (const [k,p] of Object.entries(pts)) {
      api.getWorldToScreenCoordinates(p, (err, s) => {
        res[k] = { err: err?String(err):null, s };
        if (--left === 0) resolve({ cam, res });
      });
    }
  });
}));
console.log(JSON.stringify(out, null, 1));
await page.close();
