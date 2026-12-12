import { chromium } from 'playwright-core'; import path from 'node:path';
const DIR='E:/Project/jiakaobaodian/tools/car_pipeline'; const HOST='file:///'+path.join(DIR,'viewer_host.html').replaceAll('\\','/');
const UID=process.argv[2];
const spoof=()=>{for(const C of [window.WebGLRenderingContext,window.WebGL2RenderingContext]){if(!C)continue;const o=C.prototype.getParameter;C.prototype.getParameter=function(p){if(p===37445)return 'NVIDIA Corporation';if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';return o.call(this,p);};}};
const ctx=await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw',{headless:false,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',viewport:{width:1000,height:700},args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--use-angle=d3d11','--window-position=-2400,-1400','--mute-audio']}); await ctx.addInitScript(spoof); const page=await ctx.newPage();
page.on('response',r=>{const u=r.url(); if(/\.(binz|glb|gltf|json|ktx2|jpg|png)/.test(u)) console.log('resp',r.status(),u.slice(0,180));});
await page.goto(HOST,{waitUntil:'domcontentloaded'});
await page.evaluate((uid)=>new Promise((res,rej)=>{const c=new Sketchfab(document.getElementById('viewer'));const t=setTimeout(()=>rej(new Error('init timeout')),60000);c.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_watermark:0,success(a){window.__api=a;a.start();clearTimeout(t);res();},error(e){clearTimeout(t);rej(new Error(String(e)));}});}),UID);
for(let i=0;i<5;i++){await new Promise(r=>setTimeout(r,7000)); console.log('---',i*7+7,'s'); for(const f of page.frames()){let txt='';try{txt=await f.evaluate(()=>document.body?.innerText||'');}catch{} if(txt.trim())console.log('frame',f.url().slice(0,100),'text',txt.replace(/\s+/g,' ').slice(0,500));}}
await ctx.close();
