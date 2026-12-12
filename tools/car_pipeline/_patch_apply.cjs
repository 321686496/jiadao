const fs=require('fs');
const p='tools/car_pipeline/render_cars.mjs';
let s=fs.readFileSync(p,'utf8');
const read=(f)=>fs.readFileSync('tools/car_pipeline/'+f,'utf8').replace(/\r\n/g,'\n');
const loadBlock=read('_patch_load.txt');
const cockpitBlock=read('_patch_cockpit.txt');
const renderBlock=read('_patch_render.txt');
const loopBlock=read('_patch_loop.txt');
function replaceRange(src,start,end,repl){const a=src.indexOf(start);const b=src.indexOf(end,a);if(a<0||b<0)throw new Error('markers missing '+start.slice(0,35)+' / '+end.slice(0,35)+' a='+a+' b='+b);return src.slice(0,a)+repl+src.slice(b);}
s=replaceRange(s,'async function loadCar(page, uid) {','\n\nasync function hideUi(page) {',loadBlock);
s=replaceRange(s,'/**\n * 座舱视角必须让挡风玻璃透明','\n\nasync function setup(page) {',cockpitBlock);
s=replaceRange(s,'  // ---------- 5. 驾驶位视角 ----------','\n\nconst ctx = await chromium.launchPersistentContext',renderBlock);
s=replaceRange(s,'const report = [];',"fs.writeFileSync(path.join(TMP, 'render_report.json')",loopBlock);
const marker="  const { C, R, a0, setShadow } = await setup(page);\n  log(`center=${C.map((v) => v.toFixed(2)).join(',')} R=${R.toFixed(2)}`);\n";
if(!s.includes(marker))throw new Error('setup marker missing');
s=s.replace(marker,marker+"  await hideNamed(page, car.hideMaterials, log, 'hideMaterials');\n");
fs.writeFileSync(p,s);
console.log('patched',s.length);
