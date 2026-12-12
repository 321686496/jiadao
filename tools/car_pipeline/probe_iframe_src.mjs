import { chromium } from 'playwright-core';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
const r = await page.evaluate(() => new Promise((resolve, reject) => {
  const iframe = document.getElementById('viewer');
  const client = new Sketchfab(iframe);
  const t = setTimeout(()=>reject(new Error('timeout')), 60000);
  client.init('04925f2cea0c4090a58d13d88e3f16d9', {
    autostart: 1, transparent: 1, ui_infos: 0, ui_controls: 0, ui_stop: 0, ui_watermark: 0, ui_annotations: 0, ui_hint: 0, ui_theme: 'dark',
    success(api) { clearTimeout(t); resolve({ src: iframe.src }); },
    error(e) { clearTimeout(t); reject(new Error(String(e))); },
  });
}));
console.log(r.src);
await page.close();
