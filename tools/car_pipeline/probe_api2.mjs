import { chromium } from 'playwright-core';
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
  const client = new Sketchfab(iframe);
  const timer = setTimeout(() => reject(new Error('viewer timeout')), 120000);
  client.init('04925f2cea0c4090a58d13d88e3f16d9', {
    autostart: 1, transparent: 1, ui_infos: 0, ui_controls: 0, ui_stop: 0, ui_watermark: 0,
    success(api) {
      api.addEventListener('viewerready', () => {
        clearTimeout(timer);
        api.getCameraLookAt((err, cam) => {
          const keys = Object.keys(api).filter((k) => typeof api[k] === 'function');
          resolve({ ok: true, cam, err: err ? String(err) : null, keys });
        });
      });
      api.start();
    },
    error(e) { clearTimeout(timer); reject(new Error('init error: ' + String(e))); },
  });
}));
console.log(JSON.stringify(info, null, 1).slice(0, 6000));
await page.waitForTimeout(1500);
await page.screenshot({ path: 'api_test.png', omitBackground: true });
await page.close();
