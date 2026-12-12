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
        const t0 = performance.now();
        const jobs = [];
        for (let y = 20; y < 800; y += 32) for (let x = 20; x < 1280; x += 32) jobs.push([x, y]);
        const pts = await Promise.all(jobs.map(([x, y]) => new Promise((res) => api.pickFromScreen([x, y], (e, r) => res(r?.position3D ? [r.position3D[0], r.position3D[1], r.position3D[2]] : null)))));
        const hits = pts.filter(Boolean);
        const mn = [Infinity, Infinity, Infinity], mx = [-Infinity, -Infinity, -Infinity];
        for (const p of hits) for (let i = 0; i < 3; i++) { mn[i] = Math.min(mn[i], p[i]); mx[i] = Math.max(mx[i], p[i]); }
        resolve({ n: jobs.length, hits: hits.length, ms: Math.round(performance.now() - t0), mn, mx });
      });
      api.start();
    },
    error(e) { clearTimeout(timer); reject(new Error(String(e))); },
  });
}));
console.log(JSON.stringify(out));
await page.close();
