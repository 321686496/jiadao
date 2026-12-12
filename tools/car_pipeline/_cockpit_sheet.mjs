import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
const ROOT='E:/Project/jiakaobaodian/app/assets/models/car';
const ids=['bmw_m4_competition','bmw_m4_f82','audi_rs7','audi_r8','vw_golf_mk2','tesla_model3','audi_a8_d4','audi_a6_c8','cadillac_ct5','vw_magotan_b8','porsche_911','volvo_xc60','toyota_camry','honda_accord','byd_han'];
const cw=640,ch=288,pad=12,cols=3,rows=Math.ceil(ids.length/cols),label=44;
const W=cols*(cw+pad)+pad,H=rows*(ch+label+pad)+pad;
const tile=Buffer.from(`<svg width="64" height="64"><rect width="64" height="64" fill="#e9e2d8"/><path d="M0 0h32v32H0zM32 32h32v32H32z" fill="#b9c7cc"/></svg>`);
const layers=[];
for(let i=0;i<ids.length;i++){
  const id=ids[i]; const x=pad+(i%cols)*(cw+pad), y=pad+Math.floor(i/cols)*(ch+label+pad);
  const bg=await sharp(tile).resize(cw,ch,{fit:'cover'}).png().toBuffer();
  const car=await sharp(path.join(ROOT,id,'cockpit.png')).resize(cw,ch,{fit:'contain',background:{r:0,g:0,b:0,alpha:0}}).png().toBuffer();
  layers.push({input:bg,left:x,top:y});
  layers.push({input:car,left:x,top:y});
  const svg=Buffer.from(`<svg width="${cw}" height="${label}"><rect width="100%" height="100%" fill="#10171d"/><text x="16" y="29" font-family="Arial,Microsoft YaHei" font-size="19" fill="#ffffff">${id}</text></svg>`);
  layers.push({input:svg,left:x,top:y+ch});
}
await sharp({create:{width:W,height:H,channels:4,background:'#071016'}}).composite(layers).png().toFile('E:/Project/jiakaobaodian/tools/car_pipeline/_cockpit_sheet.png');
console.log('sheet',W,H);
