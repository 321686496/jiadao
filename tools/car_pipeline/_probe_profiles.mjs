import { chromium } from 'playwright-core';
const profiles = [
  'C:/Users/黄sir/AppData/Local/Temp/skprobe/chrome-profile',
  'E:/Project/jiakaobaodian/tools/car_pipeline/.chrome-profile',
  'C:/Users/黄sir/AppData/Local/Google/Chrome/User Data/Default',
];
for (const profile of profiles) {
  let ctx;
  try {
    ctx = await chromium.launchPersistentContext(profile, {
      executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
      headless: true,
      args: ['--no-sandbox','--no-first-run'],
    });
    const page = ctx.pages()[0] ?? await ctx.newPage();
    await page.goto('https://sketchfab.com/settings/password', { waitUntil: 'domcontentloaded', timeout: 45000 });
    await page.waitForTimeout(4000);
    const url = page.url();
    const text = await page.evaluate(() => document.body.innerText).catch(()=> '');
    const toks = [...new Set(text.match(/\b[A-Za-z0-9]{40}\b/g) || [])];
    console.log(JSON.stringify({ profile, url, loggedIn: !url.includes('/login'), toks, head: text.slice(0,200).replace(/\n+/g,' | ') }));
    await ctx.close();
  } catch (e) {
    console.log(JSON.stringify({ profile, err: e.message.slice(0, 100) }));
    try { await ctx?.close(); } catch {}
  }
}
