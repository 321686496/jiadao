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
        const done = {};
        api.getSceneGraph((err, sg) => {
          done.sgErr = err ? String(err) : null;
          try { done.sceneGraph = sg; } catch {}
          api.getMatrix('root', (e2, m) => {
            done.matrixErr = e2 ? String(e2) : null;
            done.rootMatrix = m;
            api.getScreenShot(1280, 800, (e3, data) => {
              done.shotErr = e3 ? String(e3) : null;
              done.shotPrefix = data ? String(data).slice(0, 60) : null;
              done.shotLen = data ? String(data).length : 0;
              if (data && String(data).startsWith('data:image')) fsWrite(String(data));
              resolve(done);
            });
          });
        });
      });
      api.start();
    },
    error(e) { clearTimeout(timer); reject(new Error(String(e))); },
  });
  function fsWrite(dataUrl) { window.__shot = dataUrl; }
}));
// save screenshot from window.__shot
const shot = await page.evaluate(() => window.__shot || null);
if (shot) fs.writeFileSync('api_screenshot.png', Buffer.from(shot.split(',')[1], 'base64'));
const sg = JSON.stringify(out.sceneGraph);
console.log('sgErr', out.sgErr, 'len', sg?.length);
console.log('sceneGraph head', sg?.slice(0, 2500));
console.log('matrixErr', out.matrixErr, 'rootMatrix', JSON.stringify(out.rootMatrix));
console.log('shotErr', out.shotErr, 'len', out.shotLen, out.shotPrefix);
await page.close();
