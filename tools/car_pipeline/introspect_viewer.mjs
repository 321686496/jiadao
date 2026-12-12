import { chromium } from 'playwright-core';

const browser = await chromium.connectOverCDP('http://127.0.0.1:9224');
const context = browser.contexts()[0];
const page = context.pages().find((p) => p.url().includes('sketchfab'));
if (!page) throw new Error('No sketchfab page');

const result = await page.evaluate(() => {
  const skip = /^(webkit|chrome|on|document|window|location|history|navigator|screen|performance|console|crypto|customElements|indexedDB|localStorage|sessionStorage|caches|visualViewport|top|parent|self|frames|frameElement|opener|closed|length|name|status|origin|external|event|clientInformation|innerWidth|innerHeight|outerWidth|outerHeight|scrollX|scrollY|pageXOffset|pageYOffset|screenX|screenY|screenLeft|screenTop|devicePixelRatio|toolbar|menubar|scrollbars|personalbar|statusbar|locationbar|directories|speechSynthesis|styleMedia|isSecureContext|crossOriginIsolated|trustedTypes|launchQueue|documentPictureInPicture)$/i;
  const out = [];
  for (const key of Object.getOwnPropertyNames(window)) {
    if (skip.test(key)) continue;
    let value;
    try { value = window[key]; } catch { continue; }
    if (!value || typeof value !== 'object') continue;
    let keys = [];
    try { keys = Object.keys(value).slice(0, 30); } catch {}
    out.push({ key, ctor: value.constructor?.name, keys });
  }
  return out.slice(0, 250);
});

console.log(JSON.stringify(result, null, 2));
await browser.close();
