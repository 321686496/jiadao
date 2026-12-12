import { chromium } from 'playwright-core';

const browser = await chromium.connectOverCDP('http://127.0.0.1:9224');
const context = browser.contexts()[0];
const page = await context.newPage();

await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');

const result = await page.evaluate(() => new Promise((resolve, reject) => {
  const iframe = document.getElementById('viewer');
  const client = new Sketchfab(iframe);
  const timer = setTimeout(() => reject(new Error('viewer timeout')), 90000);
  client.init('04925f2cea0c4090a58d13d88e3f16d9', {
    autostart: 1,
    transparent: 1,
    ui_infos: 0,
    ui_controls: 0,
    ui_stop: 0,
    success(api) {
      api.addEventListener('viewerready', () => {
        clearTimeout(timer);
        resolve({ ok: true });
      });
      api.start();
    },
    error(error) {
      clearTimeout(timer);
      reject(new Error(String(error)));
    },
  });
}));

console.log(result);
await page.screenshot({ path: 'tmp_api.png', omitBackground: true });
await browser.close();
