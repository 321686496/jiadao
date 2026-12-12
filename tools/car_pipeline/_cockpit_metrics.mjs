import sharp from 'sharp'; import fs from 'node:fs'; import path from 'node:path';
const ROOT='E:/Project/jiakaobaodian/app/assets/models/car';
const ids=fs.readdirSync(ROOT,{withFileTypes:true}).filter(d=>d.isDirectory()).map(d=>d.name).sort();
for(const id of ids){
 const f=path.join(ROOT,id,'cockpit.png'); if(!fs.existsSync(f))continue;
 const {data,info}=await sharp(f).ensureAlpha().raw().toBuffer({resolveWithObject:true});
 const region=(x0,y0,x1,y1)=>{let n=0,t=0,op=0,lum=0;for(let y=Math.round(info.height*y0);y<Math.round(info.height*y1);y++)for(let x=Math.round(info.width*x0);x<Math.round(info.width*x1);x++){const i=(y*info.width+x)*4,a=data[i+3];n++;if(a<8)t++;else {op++;lum+=(data[i]+data[i+1]+data[i+2])/3;}}return {clear:t/n,solid:op/n,lum:op?lum/op:0};};
 const wind=region(.28,.10,.72,.46), dash=region(.16,.58,.84,.96), left=region(0,0,.18,.9), c=region(.38,.05,.62,.50);
 console.log(id.padEnd(20),'windClear',(wind.clear*100).toFixed(1).padStart(5),'dashSolid',(dash.solid*100).toFixed(1).padStart(5),'dashLum',dash.lum.toFixed(0).padStart(3),'centerClear',(c.clear*100).toFixed(1).padStart(5),'leftSolid',(left.solid*100).toFixed(1).padStart(5));
}
