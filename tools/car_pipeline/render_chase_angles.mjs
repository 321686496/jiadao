#!/usr/bin/env node
import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..', '..');
const ASSETS = path.join(ROOT, 'app', 'assets', 'models', 'car');
const HOST = 'file:///' + path.join(__dirname, 'viewer_host.html').replaceAll('\\', '/');
const PROFILE = 'E:/Project/jiakaobaodian/.chrome-render-pw';
const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const args = process.argv.slice(2);
const opt = (n, d = null) => { const i = args.indexOf(`--${n}`); return i >= 0 ? (args[i + 1] ?? true) : d; };
const only = String(opt('only', '') || '').split(',').map(s => s.trim()).filter(Boolean);
const force = args.includes('--force');
const cars = JSON.parse(fs.readFileSync(path.join(__dirname, 'angles_selection.json'), 'utf8')).filter(c => !only.length || only.includes(c.id));
const sleep = ms => new Promise(r => setTimeout(r, ms));
const spoofGpu = () => { for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) { if (!C) continue; const o = C.prototype.getParameter; C.prototype.getParameter = function (p) { if (p === 37445) return 'NVIDIA Corporation'; if (p === 37446) return 'NVIDIA GeForce RTX 4090/PCIe/SSE2'; return o.call(this, p); }; } };
const v3 = { add:(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]], sub:(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]], mul:(a,s)=>[a[0]*s,a[1]*s,a[2]*s], dot:(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2], cross:(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]], len:a=>Math.hypot(...a), norm:a=>{const l=Math.hypot(...a)||1;return a.map(v=>v/l);} };
const UP=[0,0,1], D2R=Math.PI/180;
async function alphaStats(buf,thr=6){const{data,info}=await sharp(buf).ensureAlpha().raw().toBuffer({resolveWithObject:true});let x0=info.width,y0=info.height,x1=-1,y1=-1,n=0;const pts=[];for(let y=0;y<info.height;y++)for(let x=0;x<info.width;x++){if(data[(y*info.width+x)*4+3]>=thr){n++;if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y;if(y>y1)y1=y;if(thr>=200)pts.push(x,y);}}if(x1<0)return null;return{x0,y0,x1,y1,w:x1-x0+1,h:y1-y0+1,W:info.width,H:info.height,n,pts};}
async function crop(buf,padRatio=.04){const b=await alphaStats(buf,6);if(!b)throw new Error('empty render');const pad=Math.round(Math.max(b.w,b.h)*padRatio);const left=Math.max(0,b.x0-pad),top=Math.max(0,b.y0-pad);const width=Math.min(b.W-left,b.w+pad*2),height=Math.min(b.H-top,b.h+pad*2);return sharp(buf).extract({left,top,width,height}).png().toBuffer();}
async function loadCar(page,uid){await page.goto(HOST,{waitUntil:'domcontentloaded'});await page.evaluate(uid=>new Promise((res,rej)=>{const c=new Sketchfab(document.getElementById('viewer'));const t=setTimeout(()=>rej(new Error('viewer init timeout')),120000);c.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,ui_general_controls:0,ui_help:0,ui_settings:0,ui_fullscreen:0,ui_loading:0,scrollwheel:1,double_click:0,shadow:1,success(a){window.__api=a;a.start();clearTimeout(t);res();},error(e){clearTimeout(t);rej(new Error(String(e)));}});}),uid);for(let i=0;i<120;i++){await sleep(2500);const n=await page.evaluate(()=>new Promise(r=>window.__api.getNodeMap((e,v)=>r(Object.keys(v||{}).length))));if(n>1)return;}throw new Error('node map timeout');}
async function hideUi(page){for(const f of page.frames())if(f.url().includes('/embed'))await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view,.titlebar{display:none!important}'}).catch(()=>{});}
const ev=(p,fn,arg)=>p.evaluate(fn,arg);const getCam=p=>ev(p,()=>new Promise(r=>window.__api.getCameraLookAt((e,c)=>r(c))));const getFov=p=>ev(p,()=>new Promise(r=>window.__api.getFov((e,f)=>r(f))));const setFov=(p,f)=>ev(p,f=>new Promise(r=>window.__api.setFov(f,()=>r())),f);
async function setCam(page,pos,target,wait=500){await page.evaluate(({pos,target})=>new Promise(r=>window.__api.setCameraLookAt(pos,target,0,()=>r())),{pos,target});await sleep(wait);}
async function shot(page,w,h,wait=600){await page.setViewportSize({width:w,height:h});await sleep(wait);return page.screenshot({omitBackground:true});}
function axisFromTop(st){const theta=.5*Math.atan2(2*st.cxy,st.cxx-st.cyy);return[Math.cos(theta),Math.sin(theta)];}
async function setup(page){await ev(page,()=>new Promise(r=>{try{window.__api.focusOnVisibleGeometries(0,()=>r());}catch(e){r();}}));await sleep(1000);const cam=await getCam(page);const C=cam.target.slice();const R=v3.len(v3.sub(cam.position,C));await ev(page,()=>new Promise(r=>{try{window.__api.setEnableCameraConstraints(false,()=>r());}catch(e){r();}}));const env=await ev(page,()=>new Promise(r=>window.__api.getEnvironment((e,v)=>r(v))));await ev(page,({env})=>new Promise(r=>window.__api.setEnvironment({...env,shadowEnabled:false},()=>r())),{env});await sleep(400);const a0=v3.norm([cam.position[0]-C[0],cam.position[1]-C[1],0]);return{C,R,a0};}
async function materialIndex(page){const mats=await ev(page,()=>new Promise(r=>window.__api.getMaterialList((e,v)=>r(v))));const nodes=await ev(page,()=>new Promise(r=>window.__api.getNodeMap((e,v)=>r(v))));const by=new Map(),seen=new Set();(function walk(n){if(!n||typeof n!=='object'||seen.has(n))return;seen.add(n);if(n.materialID&&n.instanceID!==undefined){if(!by.has(n.materialID))by.set(n.materialID,new Set());by.get(n.materialID).add(n.instanceID);}for(const k of Object.keys(n)){const v=n[k];if(v&&typeof v==='object')walk(v);}})(nodes);return{mats,by};}
async function hideNamed(page,names,log){if(!names?.length)return;const{mats,by}=await materialIndex(page);const chosen=mats.filter(m=>names.includes(m.name));for(const m of chosen)for(const id of by.get(m.id)||[])await page.evaluate(id=>new Promise(r=>window.__api.hide(id,()=>r())),id);if(chosen.length)await sleep(400);log(`hide=${chosen.map(m=>m.name).join(',')||'none'}`);}
async function renderOne(page,car){
  const log=m=>console.log(`  ${car.id} ${m}`);
  await page.setViewportSize({width:1280,height:1280});
  await loadCar(page,car.uid);
  await hideUi(page);
  await sleep(2000);
  const base=await setup(page);
  let C,front,right,scale,lengthUnits;
  const infoFile=path.join(__dirname,'_shots',car.id+'_info.json');
  if(fs.existsSync(infoFile)){
    const info=JSON.parse(fs.readFileSync(infoFile,'utf8'));
    C=info.C;front=info.front;right=info.right;scale=info.scale;lengthUnits=info.lengthUnits;
    log(`info scale=${scale.toFixed(4)}`);
  } else {
    const {R,a0}=base;
    const CCC=base.C;
    await setFov(page,45);
    const TW=1200,TH=1200,dTopR=1.55*R;
    await setCam(page,v3.add(CCC,v3.add(v3.mul(UP,dTopR),v3.mul(a0,.10*R/3))),CCC);
    const topRough=await shot(page,TW,TH);
    const st=await alphaStats(topRough,200);
    if(!st)throw new Error('top render failed');
    const camTop=await getCam(page);
    const viewDir=v3.norm(v3.sub(CCC,camTop.position));
    const screenRight=v3.norm(v3.cross(viewDir,UP));
    const screenUp=v3.norm(v3.cross(screenRight,viewDir));
    const vImg=axisFromTop(st);
    let axisW=v3.norm(v3.add(v3.mul(screenRight,vImg[0]),v3.mul(screenUp,-vImg[1])));
    if(v3.dot(axisW,a0)<0)axisW=v3.mul(axisW,-1);
    front=v3.norm([axisW[0],axisW[1],0]);
    if(car.flip)front=v3.mul(front,-1);
    right=[front[1],-front[0],0];
    const SW=1200,SH=800,sideDist=2.1*R;
    let sideBuf=null,sideBox=null;
    for(let i=0;i<5;i++){
      await setCam(page,v3.add(CCC,v3.mul(right,sideDist*(1.35+i*.18))),CCC);
      sideBuf=await shot(page,SW,SH);
      sideBox=await alphaStats(sideBuf,200);
      if(sideBox&&sideBox.x0>3&&sideBox.x1<SW-4)break;
    }
    if(!sideBox)throw new Error('side render failed');
    const fov=await getFov(page);
    const wpp=(2*sideDist*Math.tan(fov*D2R/2))/SH;
    lengthUnits=sideBox.w*wpp;
    scale=car.length/lengthUnits;
    C=CCC;
    log(`computed scale=${scale.toFixed(4)} len=${lengthUnits.toFixed(1)}`);
  }
  await hideNamed(page,car.hideMaterials,log);
  await setFov(page,22);
  const elev=14*D2R;
  const d=7.6*Math.max(1,car.length/4.9)/scale;
  for(const [name,angle] of [['chase_l',-0.52],['chase_r',0.52]]){
    const rear=[-front[0],-front[1]];
    const rx=rear[0]*Math.cos(angle)-rear[1]*Math.sin(angle);
    const ry=rear[0]*Math.sin(angle)+rear[1]*Math.cos(angle);
    const pos=[C[0]+rx*d*Math.cos(elev),C[1]+ry*d*Math.cos(elev),C[2]+d*Math.sin(elev)];
    const target=[C[0],C[1],C[2]-.05/scale];
    await setCam(page,pos,target,800);
    const buf=await shot(page,2400,1800,1000);
    const out=path.join(ASSETS,car.id,name+'.png');
    await sharp(await crop(buf,.04)).resize({height:900}).png().toFile(out);
    log(`${name} ok`);
  }
  return {id:car.id,scale,lengthUnits,ok:true};
}

const ctx=await chromium.launchPersistentContext(PROFILE,{headless:false,executablePath:CHROME,viewport:{width:1280,height:1280},args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio']});await ctx.addInitScript(spoofGpu);const report=[];for(const car of cars){if(!force&&fs.existsSync(path.join(ASSETS,car.id,'chase_l.png'))&&fs.existsSync(path.join(ASSETS,car.id,'chase_r.png'))){console.log('SKIP',car.id);continue;}let done=null,last='';for(let a=1;a<=2&&!done;a++){const page=await ctx.newPage();try{const t=Date.now();const r=await renderOne(page,car);done=r;console.log(`OK ${car.id} ${Math.round((Date.now()-t)/1000)}s`);}catch(e){last=e.message;console.error(`FAIL ${car.id} ${a}: ${last}`);}finally{await page.close().catch(()=>{});}}report.push(done||{id:car.id,ok:false,error:last});}fs.writeFileSync(path.join(__dirname,'angles_report.json'),JSON.stringify(report,null,2));console.log('DONE',report.filter(r=>r.ok).length+'/'+cars.length);await ctx.close();
