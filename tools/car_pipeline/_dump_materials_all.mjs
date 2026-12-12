import { chromium } from 'playwright-core'; import fs from 'node:fs'; import path from 'node:path';
const DIR='E:/Project/jiakaobaodian/tools/car_pipeline'; const HOST='file:///'+path.join(DIR,'viewer_host.html').replaceAll('\\','/');
const cars=JSON.parse(fs.readFileSync(path.join(DIR,'selection.json'),'utf8')); const out=[];
const spoof=()=>{for(const C of [window.WebGLRenderingContext,window.WebGL2RenderingContext]){if(!C)continue;const o=C.prototype.getParameter;C.prototype.getParameter=function(p){if(p===37445)return 'NVIDIA Corporation';if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';return o.call(this,p);};}};
const ctx=await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw',{headless:false,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',viewport:{width:800,height:600},args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--use-angle=d3d11','--window-position=-2400,-1400','--mute-audio']}); await ctx.addInitScript(spoof);
for(const car of cars){ const page=await ctx.newPage(); try{
 await page.goto(HOST,{waitUntil:'domcontentloaded'});
 await page.evaluate((uid)=>new Promise((res,rej)=>{const c=new Sketchfab(document.getElementById('viewer'));const t=setTimeout(()=>rej(new Error('timeout')),300000);c.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_watermark:0,success(api){window.__api=api;api.addEventListener('viewerready',()=>{clearTimeout(t);res();});api.start();},error(e){clearTimeout(t);rej(new Error(String(e)));}});}),car.uid);
 await new Promise(r=>setTimeout(r,1500));
 const mats=await page.evaluate(()=>new Promise(r=>window.__api.getMaterialList((e,v)=>r(v))));
 const nodes=await page.evaluate(()=>new Promise(r=>window.__api.getNodeMap((e,v)=>r(v))));
 const by=new Map(),seen=new Set(); (function walk(n){if(!n||typeof n!=='object'||seen.has(n))return;seen.add(n);if(n.materialID&&n.instanceID!==undefined){if(!by.has(n.materialID))by.set(n.materialID,[]);by.get(n.materialID).push(n.instanceID);}for(const k of Object.keys(n)){const v=n[k];if(v&&typeof v==='object')walk(v);}})(nodes);
 const m=mats.map(x=>({name:x.name,id:x.id,opacity:x.channels?.Opacity?.factor,type:x.channels?.Opacity?.type,nodes:by.get(x.id)||[]})); out.push({id:car.id,mats:m}); console.log(car.id,m.map(x=>x.name+'('+x.nodes.length+')').join(' | '));
 }catch(e){console.log('FAIL',car.id,e.message);out.push({id:car.id,error:String(e.message)});} finally{await page.close();} }
fs.writeFileSync(path.join(DIR,'_materials_all.json'),JSON.stringify(out,null,2)); await ctx.close();
