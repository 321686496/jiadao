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
const info = await page.evaluate(() => new Promise((resolve, reject) => {
  const iframe = document.getElementById('viewer');
  iframe.style.width = '1280px'; iframe.style.height = '800px';
  const client = new Sketchfab(iframe);
  const timer = setTimeout(() => reject(new Error('timeout')), 180000);
  client.init('04925f2cea0c4090a58d13d88e3f16d9', {
    autostart: 1, transparent: 1, ui_infos: 0, ui_controls: 0, ui_stop: 0, ui_watermark: 0, ui_annotations: 0, ui_hint: 0,
    ui_general_controls: 0, ui_help: 0, ui_settings: 0, ui_fullscreen: 0, ui_loading: 0, scrollwheel: 0, double_click: 0,
    success(api) {
      window.__api = api;
      api.addEventListener('viewerready', () => {
        clearTimeout(timer);
        api.removeAllAnnotations(() => {});
        api.getCameraLookAt((e, cam) => {
          api.getFov((e2, fov) => {
            const dx = cam.position[0]-cam.target[0], dz = cam.position[2]-cam.target[2];
            const len = Math.hypot(dx,dz); const front=[dx/len,0,dz/len];
            const R = Math.hypot(dx, cam.position[1]-cam.target[1], dz);
            api.setFov(40, () => {});
            api.setCameraLookAt([cam.target[0], cam.target[1]+2.2*R, cam.target[2]], cam.target, 0, () => {
              const up=[-front[0],0,-front[2]];
              api.setCameraLookAt([cam.target[0], cam.target[1]+2.2*R, cam.target[2]], cam.target, 0, () => resolve({cam,fov,R,front}));
            });
          });
        });
      });
      api.start();
    },
    error(e) { clearTimeout(timer); reject(new Error(String(e))); },
  });
}));
console.log(JSON.stringify(info));
await page.waitForTimeout(2500);
await page.screenshot({ path: 'tools/car_pipeline/top_probe.png', omitBackground: true });
await page.close();
