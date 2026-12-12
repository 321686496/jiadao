import { chromium } from 'playwright-core';

const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const context = browser.contexts()[0];
const page = await context.newPage();

await page.addInitScript(() => {
  for (const ctor of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) {
    if (!ctor) continue;
    const original = ctor.prototype.getParameter;
    ctor.prototype.getParameter = function (parameter) {
      if (parameter === 37445) return 'NVIDIA Corporation';
      if (parameter === 37446) return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';
      return original.call(this, parameter);
    };
  }
});

await page.goto('https://sketchfab.com/models/04925f2cea0c4090a58d13d88e3f16d9/embed?autostart=1&ui_infos=0&ui_controls=0&ui_stop=0', {
  waitUntil: 'domcontentloaded',
  timeout: 90000,
});
await page.waitForTimeout(15000);
console.log((await page.locator('body').innerText()).slice(0, 700));
console.log(await page.evaluate(() => [...document.querySelectorAll('canvas')].map((c) => {
  const rect = c.getBoundingClientRect();
  return { cls: c.className, w: c.width, h: c.height, rect: [rect.x, rect.y, rect.width, rect.height] };
})));
console.log(await page.evaluate(() => {
  const e = document.elementFromPoint(innerWidth / 2, innerHeight / 2);
  return { tag: e?.tagName, cls: e?.className };
}));
await page.screenshot({ path: 'probe_spoof.png' });
await browser.close();
