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
const out = await page.evaluate(() => new Promise((resolve, reject) => {
  const iframe = document.getElementById('viewer');
  iframe.style.width = '1280px'; iframe.style.height = '800px';
  const client = new Sketchfab(iframe);
  const timer = setTimeout(() => reject(new Error('timeout')), 180000);
  client.init('04925f2cea0c4090a58d13d88e3f16d9', {
    autostart: 1, transparent: 1, ui_infos: 0, ui_controls: 0, ui_stop: 0, ui_watermark: 0, ui_annotations: 0, ui_hint: 0,
    success(api) {
      api.addEventListener('viewerready', async () => {
        clearTimeout(timer);
        const results = [];
        for (let y = 300; y <= 500; y += 50) for (let x = 540; x <= 740; x += 50) {
          const r = await new Promise((res) => api.pickFromScreen([x, y], (e, v) => res(v ? [x, y, v.position3D?.[0]?.toFixed(1), v.position3D?.[1]?.toFixed(1), v.position3D?.[2]?.toFixed(1)] : [x, y, null])));
          results.push(r);
        }
        const canvas = document.querySelector('iframe').contentDocument?.querySelector('canvas');
        resolve({ results, canvas: canvas ? { w: canvas.width, h: canvas.height, cw: canvas.clientWidth, ch: canvas.clientHeight } : null });
      });
      api.start();
    },
    error(e) { clearTimeout(timer); reject(new Error(String(e))); },
  });
}));
console.log(JSON.stringify(out));
await page.close();
