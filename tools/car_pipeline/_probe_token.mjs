import { chromium } from 'playwright-core';
const profile = 'E:/Project/jiakaobaodian/tools/car_pipeline/.chrome-profile';
const ctx = await chromium.launchPersistentContext(profile, {
  executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  headless: false,
  args: ['--no-sandbox','--no-first-run','--disable-blink-features=AutomationControlled','--start-maximized'],
  viewport: null,
});
const cookies = await ctx.cookies('https://sketchfab.com');
console.log('COOKIES', cookies.map(c => c.name).join(','));
const page = ctx.pages()[0] ?? await ctx.newPage();
const r = await ctx.request.get('https://api.sketchfab.com/v3/me');
console.log('ME', r.status());
await page.goto('https://sketchfab.com/settings/password', { waitUntil: 'domcontentloaded', timeout: 60000 }).catch(e => console.log('nav err', e.message));
await page.waitForTimeout(6000);
const text = await page.evaluate(() => document.body.innerText).catch(() => '');
console.log('URL', page.url());
console.log('TEXT_HEAD', text.slice(0, 900).replace(/\n+/g, ' | '));
const toks = [...new Set((text.match(/\b[A-Za-z0-9]{40}\b/g) || []))];
console.log('TOKENS', JSON.stringify(toks));
await page.screenshot({ path: 'E:/Project/jiakaobaodian/tools/car_pipeline/_settings.png', fullPage: true }).catch(()=>{});
await ctx.close();
