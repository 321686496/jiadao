import sharp from 'sharp';
import path from 'node:path';
const ROOT='E:/Project/jiakaobaodian/app/assets/models/car';
const ids=['bmw_m4_competition','bmw_m4_f82','audi_rs7','audi_r8','vw_golf_mk2','tesla_model3','audi_a8_d4','audi_a6_c8','cadillac_ct5','vw_magotan_b8','porsche_911','volvo_xc60','toyota_camry','honda_accord','byd_han'];
for(const [file,cw,ch] of [['card.png',320,240],['chase.png',260,260],['top.png',180,300]]){
 const cols=5,pad=10,label=28,rows=Math.ceil(ids.length/cols);
 const W=cols*(cw+pad)+pad,H=rows*(ch+label+pad)+pad; const layers=[];
 for(let i=0;i<ids.length;i++){const id=ids[i],x=pad+(i%cols)*(cw+pad),y=pad+Math.floor(i/cols)*(ch+label+pad);
  const bg=await sharp({create:{width:cw,height:ch,channels:4,background:'#d8d3ca'}}).png().toBuffer();
  let car; try{car=await sharp(path.join(ROOT,id,file)).resize(cw,ch,{fit:'contain',background:{r:0,g:0,b:0,alpha:0}}).png().toBuffer();}catch{car=null;}
  layers.push({input:bg,left:x,top:y}); if(car)layers.push({input:car,left:x,top:y});
  layers.push({input:Buffer.from(`<svg width="${cw}" height="${label}"><rect width="100%" height="100%" fill="#10171d"/><text x="10" y="19" font-family="Arial" font-size="13" fill="#fff">${id}</text></svg>`),left:x,top:y+ch});
 }
 await sharp({create:{width:W,height:H,channels:4,background:'#071016'}}).composite(layers).png().toFile(`E:/Project/jiakaobaodian/tools/car_pipeline/_${file.replace('.png','')}_sheet.png`);
}
