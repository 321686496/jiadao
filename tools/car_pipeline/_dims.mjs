import sharp from 'sharp'; import fs from 'node:fs'; import path from 'node:path';
const ROOT='E:/Project/jiakaobaodian/app/assets/models/car';
for(const id of fs.readdirSync(ROOT)){const f=path.join(ROOT,id,'top.png');if(!fs.existsSync(f))continue;const m=await sharp(f).metadata();const c=await sharp(path.join(ROOT,id,'card.png')).metadata();const h=await sharp(path.join(ROOT,id,'chase.png')).metadata();console.log(id.padEnd(20),`top ${m.width}x${m.height}`,`card ${c.width}x${c.height}`,`chase ${h.width}x${h.height}`);}
