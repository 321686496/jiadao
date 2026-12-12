import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
const DIR='E:/Project/jiakaobaodian/tools/car_pipeline';
const ROOT='E:/Project/jiakaobaodian';
const HOST='file:///'+path.join(DIR,'viewer_host.html').replaceAll('\\','/');
const PROFILE='E:/Project/jiakaobaodian/.chrome-render-pw';
const CHROME='C:/Program Files/Google/Chrome/Application/chrome.exe';
const OUT=path.join(DIR,'_calib'); fs.mkdirSync(OUT,{recursive:true});
const all=JSON.parse(fs.readFileSync(path.join(DIR,'selection.json'),'utf8'));
const only=String(process.argv[2]||'').split(',').map(s=>s.trim()).filter(Boolean);
const cars=all.filter(c=>!only.length||only.includes(c.id));
const spoof=()=>{for(const C of [window.WebGLRenderingContext,window.WebGL2RenderingContext]){if(!C)continue;const o=C.prototype.getParameter;C.prototype.getParameter=function(p){if(p===37445)return 'NVIDIA Corporation';if(p===37446)return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';return o.call(this,p);};}};
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
const UP=[0,0,1], D2R=Math.PI/180;
const v3={add:(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]],sub:(a,b)=>[a[0]-b[0],a[1]-b[1],a[2]-b[2]],mul:(a,s)=>[a[0]*s,a[1]*s,a[2]*s],dot:(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cross:(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],len:a=>Math.hypot(...a),norm:a=>{const l=Math.hypot(...a)||1;return a.map(v=>v/l)}};
async function stats(buf,thr=6){const {data,info}=await sharp(buf).ensureAlpha().raw().toBuffer({resolveWithObject:true});let x0=info.width,y0=info.height,x1=-1,y1=-1,n=0,sx=0,sy=0,pts=[];for(let y=0;y<info.height;y++)for(let x=0;x<info.width;x++){if(data[(y*info.width+x)*4+3]>=thr){n++;sx+=x;sy+=y;if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y;if(y>y1)y1=y;if(thr>=200)pts.push(x,y)}}if(x1<0)return null;const cx=sx/n,cy=sy/n;let cxx=0,cyy=0,cxy=0;for(let i=0;i<pts.length;i+=2){const dx=pts[i]-cx,dy=pts[i+1]-cy;cxx+=dx*dx;cyy+=dy*dy;cxy+=dx*dy}return{x0,y0,x1,y1,w:x1-x0+1,h:y1-y0+1,W:info.width,H:info.height,n,cx,cy,cxx,cyy,cxy}}
function axisFromTop(st){const theta=.5*Math.atan2(2*st.cxy,st.cxx-st.cyy);return[Math.cos(theta),Math.sin(theta)]}
async function shot(page,w,h){await page.setViewportSize({width:w,height:h});await sleep(450);return page.screenshot({omitBackground:true})}
const getCam=p=>p.evaluate(()=>new Promise(r=>window.__api.getCameraLookAt((e,v)=>r(v))));
const setCam=(p,pos,t,d=0)=>p.evaluate(({pos,t,d})=>new Promise(r=>window.__api.setCameraLookAt(pos,t,d,()=>r())),{pos,t,d});
const setFov=(p,v)=>p.evaluate(v=>new Promise(r=>window.__api.setFov(v,()=>r())),v);
const getFov=p=>p.evaluate(()=>new Promise(r=>window.__api.getFov((e,v)=>r(v))));
async function load(page,uid){await page.goto(HOST,{waitUntil:'domcontentloaded'});await page.evaluate(uid=>new Promise((res,rej)=>{const c=new Sketchfab(document.getElementById('viewer'));const t=setTimeout(()=>rej(new Error('viewer timeout')),300000);c.init(uid,{autostart:1,transparent:1,continuousRender:1,ui_infos:0,ui_controls:0,ui_stop:0,ui_watermark:0,ui_annotations:0,ui_hint:0,ui_general_controls:0,ui_help:0,ui_settings:0,ui_fullscreen:0,ui_loading:0,scrollwheel:1,double_click:0,shadow:1,success(api){window.__api=api;api.addEventListener('viewerready',()=>{clearTimeout(t);api.removeAllAnnotations(()=>{});res();});api.start();},error(e){clearTimeout(t);rej(new Error(String(e)));}});}),uid);for(const f of page.frames())if(f.url().includes('/embed'))await f.addStyleTag({content:'.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view,.titlebar{display:none!important}'}).catch(()=>{});await sleep(2500)}
async function measure(page,car){
 await page.setViewportSize({width:1280,height:1280}); await load(page,car.uid);
 await page.evaluate(()=>new Promise(r=>{try{window.__api.focusOnVisibleGeometries(0,()=>r())}catch(e){r()}})); await sleep(1000);
 await page.evaluate(()=>new Promise(r=>{try{window.__api.setEnableCameraConstraints(false,()=>r())}catch(e){r()}}));
 const env=await page.evaluate(()=>new Promise(r=>window.__api.getEnvironment((e,v)=>r(v)))); await page.evaluate(env=>new Promise(r=>window.__api.setEnvironment({...env,shadowEnabled:false},()=>r())),env);
 const cam=await getCam(page); const C=cam.target.slice(); const R=v3.len(v3.sub(cam.position,C)); const a0=v3.norm([cam.position[0]-C[0],cam.position[1]-C[1],0]);
 await setFov(page,45); const dTop=1.55*R; await setCam(page,v3.add(C,v3.add(v3.mul(UP,dTop),v3.mul(a0,.10*R/3))),C); const top=await shot(page,1500,1500); const st=await stats(top,200); if(!st)throw new Error('empty top');
 const ct=await getCam(page);const vd=v3.norm(v3.sub(C,ct.position));const sr=v3.norm(v3.cross(vd,UP));const su=v3.norm(v3.cross(sr,vd));const vi=axisFromTop(st);let ax=v3.norm(v3.add(v3.mul(sr,vi[0]),v3.mul(su,-vi[1])));if(v3.dot(ax,a0)<0)ax=v3.mul(ax,-1);let front=v3.norm([ax[0],ax[1],0]); if(car.flip)front=v3.mul(front,-1); const right=[front[1],-front[0],0];
 const sideDist=2.1*R; await setCam(page,v3.add(C,v3.mul(right,sideDist)),C); let sb=await shot(page,1500,1000); let box=await stats(sb,200); for(let i=0;i<3&&box&&(box.x0<=3||box.x1>=1496);i++){await setCam(page,v3.add(C,v3.mul(right,sideDist*(1.35+i*.15))),C);sb=await shot(page,1500,1000);box=await stats(sb,200)} if(!box)throw new Error('empty side'); const fov=await getFov(page);const wpp=2*sideDist*Math.tan(fov*D2R/2)/1000;const lengthUnits=box.w*wpp;const scale=car.length/lengthUnits;const sc=await getCam(page);const sd=v3.norm(v3.sub(C,sc.position));const srr=v3.norm(v3.cross(sd,UP));const sup=v3.norm(v3.cross(srr,sd));const groundZ=C[2]+sup[2]*(-(box.y1-500)*wpp);
 return {C,R,front,right,scale,groundZ,lengthUnits,st};
}
const ctx=await chromium.launchPersistentContext(PROFILE,{headless:false,executablePath:CHROME,viewport:{width:1200,height:540},args:['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio']});
await ctx.addInitScript(spoof);
for(const car of cars){
 const page=await ctx.newPage(); try{
  const info=await measure(page,car); const {C,front,right,scale,groundZ}=info; const cp=car.cockpit||{}; const eyeY=cp.eyeY??1.12; const drv=cp.driverX??.36; const lons=[-.30,-.20,-.10,0]; const heights=[eyeY-.07,eyeY+.07]; const cand=[]; let idx=0;
  for(const h of heights)for(const lon of lons){idx++;const lonOff=lon*car.length/scale,latOff=-drv/scale;const eye=[C[0]+front[0]*lonOff+right[0]*latOff,C[1]+front[1]*lonOff+right[1]*latOff,groundZ+h/scale];const look=v3.add(eye,v3.add(v3.mul(front,6),v3.mul(UP,-.6)));await setFov(page,66);await setCam(page,eye,look,0);await sleep(350);const buf=await shot(page,800,360);const name=`${car.id}_${idx}_z${lon}_y${h.toFixed(2)}`;fs.writeFileSync(path.join(OUT,`${name}.png`),buf);const {data,info:im}=await sharp(buf).ensureAlpha().raw().toBuffer({resolveWithObject:true});let clear=0,n=0,solid=0,dn=0;for(let y=Math.round(im.height*.12);y<Math.round(im.height*.45);y++)for(let x=Math.round(im.width*.25);x<Math.round(im.width*.75);x++){n++;if(data[(y*im.width+x)*4+3]<8)clear++}for(let y=Math.round(im.height*.58);y<Math.round(im.height*.95);y++)for(let x=Math.round(im.width*.25);x<Math.round(im.width*.75);x++){dn++;if(data[(y*im.width+x)*4+3]>=8)solid++}cand.push({idx,lon,h,clear:clear/n,solid:solid/dn,name})}
  fs.writeFileSync(path.join(OUT,`${car.id}_calib.json`),JSON.stringify({info,cand},null,2));console.log('OK',car.id,cand.map(c=>`${c.idx}:${(c.clear*100).toFixed(0)}/${(c.solid*100).toFixed(0)}`).join(' '));
 }catch(e){console.error('FAIL',car.id,e.message)}finally{await page.close().catch(()=>{})}
}
await ctx.close();
