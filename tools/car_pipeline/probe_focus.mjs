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

const url = 'https://sketchfab.com/models/04925f2cea0c4090a58d13d88e3f16d9/embed?autostart=1&ui_infos=0&ui_controls=0&ui_stop=0&ui_hint=0&ui_annotations=0&ui_help=0&ui_settings=0&ui_fullscreen=0&ui_general_controls=0&ui_watermark=0&ui_watermark_link=0';
await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 90000 });
await page.waitForTimeout(12000);
const vp = await page.evaluate(() => ({ w: innerWidth, h: innerHeight }));
const cx = vp.w / 2;
const cy = vp.h / 2;

await page.mouse.dblclick(720, 480);
await page.waitForTimeout(2000);
await page.screenshot({ path: 'focus_dbl.png', omitBackground: true });

await page.mouse.move(720, 480);
await page.mouse.down({ button: 'right' });
await page.mouse.move(900, 480, { steps: 25 });
await page.mouse.up({ button: 'right' });
await page.waitForTimeout(2000);
await page.screenshot({ path: 'focus_rightpan.png', omitBackground: true });

await page.mouse.move(cx, cy);
await page.mouse.down();
await page.mouse.move(cx + 60, cy, { steps: 20 });
await page.mouse.up();
await page.waitForTimeout(2000);
await page.screenshot({ path: 'focus_smalldrag.png', omitBackground: true });

await browser.close();
