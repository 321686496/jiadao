import { chromium } from 'playwright-core';

const browser = await chromium.connectOverCDP('http://127.0.0.1:9224');
const context = browser.contexts()[0];
const page = context.pages()[0] ?? (await context.newPage());

const url = 'https://sketchfab.com/models/04925f2cea0c4090a58d13d88e3f16d9/embed?autostart=1&transparent=1&ui_infos=0&ui_controls=0&ui_stop=0';
await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 90000 });
await page.waitForTimeout(12000);

const viewport = await page.evaluate(() => ({ width: innerWidth, height: innerHeight }));
const center = [viewport.width / 2, viewport.height / 2];

await page.screenshot({ path: 'probe_0.png', omitBackground: true });

await page.mouse.move(...center);
await page.mouse.down();
await page.mouse.move(center[0] + 350, center[1], { steps: 30 });
await page.mouse.up();
await page.waitForTimeout(2500);
await page.screenshot({ path: 'probe_yaw.png', omitBackground: true });

await page.mouse.move(...center);
await page.mouse.down();
await page.mouse.move(center[0], center[1] - 260, { steps: 30 });
await page.mouse.up();
await page.waitForTimeout(2500);
await page.screenshot({ path: 'probe_pitch.png', omitBackground: true });

await page.mouse.wheel(0, 900);
await page.waitForTimeout(2500);
await page.screenshot({ path: 'probe_zoomout.png', omitBackground: true });

await browser.close();
