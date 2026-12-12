import { chromium } from 'playwright-core';
import fs from 'node:fs/promises';

const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const context = browser.contexts()[0];
const page = context.pages().find((p) => p.url().includes('sketchfab'));
const scripts = await page.evaluate(() => [...document.scripts].map((s) => s.src).filter(Boolean));
await browser.close();

await fs.mkdir('viewer_scripts', { recursive: true });
for (let i = 0; i < scripts.length; i++) {
  const url = scripts[i];
  const res = await fetch(url);
  if (!res.ok) continue;
  const text = await res.text();
  if (/api\.initialize|api\.request|No Hardware Support|api_version/i.test(text)) {
    const file = `viewer_scripts/${i}.js`;
    await fs.writeFile(file, text);
    console.log(file, url, text.length);
  }
}
