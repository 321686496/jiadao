import { chromium } from 'playwright-core';
import fs from 'node:fs';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.addInitScript(() => {
  for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) {
    if (!C) continue;
    const orig = C.prototype.getParameter;
    C.prototype.getParameter = function (p) {
      if (p === 37445) return 'NVIDIA Corporation';
      if (p === 37446) return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';
      return orig.call(this, p);
    };
  }
});
await page.setViewportSize({ width: 1280, height: 800 });
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
const out = await page.evaluate(() => new Promise((resolve, reject) => {
  const iframe = document.getElementById('viewer');
  iframe.style.width = '1280px'; iframe.style.height = '800px';
  const client = new Sketchfab(iframe);
  const timer = setTimeout(() => reject(new Error('timeout')), 120000);
  client.init('04925f2cea0c4090a58d13d88e3f16d9', {
    autostart: 1, transparent: 1, ui_infos: 0, ui_controls: 0, ui_stop: 0, ui_watermark: 0, ui_annotations: 0, ui_hint: 0,
    success(api) {
      api.addEventListener('viewerready', () => {
        clearTimeout(timer);
        api.getSceneGraph((e1, sg) => {
          api.getNodeMap((e2, nm) => {
            api.getFov((e3, fov) => {
              api.getCameraLookAt((e4, cam) => {
                resolve({ sg, nm, fov, cam });
              });
            });
          });
        });
      });
      api.start();
    },
    error(e) { clearTimeout(timer); reject(new Error(String(e))); },
  });
}));
fs.writeFileSync('tools/car_pipeline/scene_probe.json', JSON.stringify(out, null, 1));
const s = JSON.stringify(out);
console.log('bytes', s.length, 'fov', out.fov, 'cam', JSON.stringify(out.cam));
for (const kw of ['bbox','bound','size','min','max']) console.log(kw, (s.match(new RegExp('"'+kw+'"','g'))||[]).length);
console.log('nodeMap type', typeof out.nm, Array.isArray(out.nm) ? 'arr '+out.nm.length : Object.keys(out.nm).length);
console.log('nodeMap sample', JSON.stringify(out.nm).slice(0, 1200));
await page.close();
