import { chromium } from 'playwright-core'; import fs from 'node:fs'; import path from 'node:path';
const DIR='E:/Project/jiakaobaodian/tools/car_pipeline'; const HOST='file:///'+path.join(DIR,'viewer_host.html').replaceAll('\\','/');
const UID=process.argv[2]; const ID=process.argv[3]||'probe';
const spoof=()=>{for(const C of [window.WebGLRenderingContext,window.WebGL2RenderingContext]){if(!C)continue;const o=C.prototype.getParameter;C.prototype.getParameter=function(p){if(p===37445)return 'NVIDIA Corporation';if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';return o.call(this,p);};}};
const ctx=await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw',{headless:false,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',viewport:{width:1200,height:800},args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio']}); await ctx.addInitScript(spoof);
const page=await ctx.newPage(); page.on('console',m=>console.log('console:',m.text().slice(0,240))); page.on('pageerror',e=>console.log('pageerror:',e.message.slice(0,240)));
await page.goto(HOST,{waitUntil:'domcontentloaded'});
const start=Date.now();
const r=await page.evaluate((uid)=>new Promise((resolve,reject)=>{const c=new Sketchfab(document.getElementById('viewer'));let api=null;const t=setTimeout(()=>reject(new Error('init timeout')),60000);c.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,ui_general_controls:0,ui_help:0,ui_settings:0,ui_fullscreen:0,ui_loading:0,scrollwheel:1,double_click:0,shadow:1,success(a){api=a;window.__api=a;clearTimeout(t);a.start();resolve('success');},error(e){clearTimeout(t);reject(new Error(String(e)));}});}),UID);
console.log('init',r,Math.round((Date.now()-start)/1000)+'s');
for(let i=0;i<12;i++){await new Promise(r=>setTimeout(r,5000)); const s=await page.evaluate(()=>new Promise((res)=>{let done=false;const t=setTimeout(()=>{if(!done){done=true;res({timeout:true});}},4000);try{window.__api.getNodeMap((e,v)=>{if(done)return;done=true;clearTimeout(t);res({count:Object.keys(v||{}).length,err:String(e||'')});});}catch(err){done=true;clearTimeout(t);res({throw:String(err)});}})); console.log('poll',i,JSON.stringify(s),Math.round((Date.now()-start)/1000)+'s'); if(s.count>1)break; }
for(const f of page.frames()) if(f.url().includes('/embed')) await f.addStyleTag({content:'.gui,.overlays,.loading-container,.viewer-hint,.titlebar{display:none!important}'}).catch(()=>{});
await new Promise(r=>setTimeout(r,10000));
const buf=await page.screenshot({omitBackground:true}); fs.writeFileSync(path.join(DIR,`_heavy_${ID}.png`),buf); console.log('shot',buf.length,Math.round((Date.now()-start)/1000)+'s');
await ctx.close();
