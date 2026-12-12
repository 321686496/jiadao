import { chromium } from 'playwright-core';
const browser = await chromium.connectOverCDP('http://127.0.0.1:9225');
const ctx = browser.contexts()[0];
const page = await ctx.newPage();
await page.setViewportSize({width:1280,height:800});
await page.goto('file:///E:/Project/jiakaobaodian/tools/car_pipeline/viewer_host.html');
await page.evaluate(() => new Promise((resolve, reject) => {
  const iframe=document.getElementById('viewer');
  const c=new Sketchfab(iframe); const t=setTimeout(()=>reject(new Error('to')),90000);
  c.init('04925f2cea0c4090a58d13d88e3f16d9',{autostart:1,transparent:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,success(api){clearTimeout(t);api.addEventListener('viewerready',()=>resolve());api.start();},error(e){clearTimeout(t);reject(new Error(String(e)));}});
}));
await page.waitForTimeout(6000);
const frames = page.frames();
console.log('frames', frames.length, frames.map(f=>f.url().slice(0,80)));
const vf = frames.find(f=>f.url().includes('/embed'));
const info = await vf.evaluate(() => {
  const out = [];
  for (const el of document.body.querySelectorAll('*')) {
    const cs = getComputedStyle(el);
    if (cs.position === 'fixed' || cs.position === 'absolute') {
      const r = el.getBoundingClientRect();
      if (r.width > 30 && r.height > 20) out.push({tag: el.tagName, cls: el.className && String(el.className).slice(0,80), id: el.id, rect:[Math.round(r.x),Math.round(r.y),Math.round(r.width),Math.round(r.height)], z: cs.zIndex, op: cs.opacity});
    }
  }
  return out.slice(0, 40);
});
console.log(JSON.stringify(info, null, 1).slice(0, 6000));
await page.screenshot({path:'tools/car_pipeline/ui_after6s.png'});
await page.close();
