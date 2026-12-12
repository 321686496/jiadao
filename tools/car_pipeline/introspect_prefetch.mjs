import { chromium } from 'playwright-core';

const browser = await chromium.connectOverCDP('http://127.0.0.1:9224');
const context = browser.contexts()[0];
const page = context.pages().find((p) => p.url().includes('sketchfab'));
if (!page) throw new Error('No sketchfab page');

const result = await page.evaluate(() => {
  const data = window.prefetchedData;
  const keys = Object.keys(data);
  const modelKey = keys.find((k) => /^\/i\/models\/[^/]+$/.test(k));
  const model = modelKey ? data[modelKey] : null;
  return {
    modelKey,
    files: model ? model.files : null,
    optionKeys: model && model.options ? Object.keys(model.options) : null,
    optionValues: model && model.options ? Object.fromEntries(Object.entries(model.options).map(([k, v]) => [k, typeof v === 'object' ? Object.keys(v) : v])) : null,
    camera: model ? model.options.camera : null,
    orientation: model ? model.options.orientation : null,
    ground: model ? model.options.ground : null,
    background: model ? model.options.background : null,
    environment: model ? model.options.environment : null,
    lighting: model ? model.options.lighting : null,
    fallback: modelKey ? data[`${modelKey}/fallback`] : null,
  };
});

console.log(JSON.stringify(result, null, 2).slice(0, 30000));
await browser.close();
