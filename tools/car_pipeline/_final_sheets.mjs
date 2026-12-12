import sharp from 'sharp'; import fs from 'node:fs'; import path from 'node:path';
const ROOT='E:/Project/jiakaobaodian'; const CAR=path.join(ROOT,'app/assets/models/car'); const OUT=path.join(ROOT,'tools/car_pipeline');
const ids=['bmw_m4_competition','bmw_m4_f82','bmw_530li','audi_rs7','audi_r8','audi_a6_c8','audi_a8_d4','vw_golf_mk2','vw_magotan_b8','vw_tiguan_l','merc_e300','cadillac_ct5','porsche_911','volvo_xc60','toyota_camry','honda_accord','byd_han','tesla_model3'];
const names={bmw_m4_competition:'BMW M4 Competition',bmw_m4_f82:'BMW M4 F82',bmw_530li:'BMW 530Li',audi_rs7:'Audi RS7',audi_r8:'Audi R8',audi_a6_c8:'Audi A6L',audi_a8_d4:'Audi A8L',vw_golf_mk2:'VW Golf Mk2',vw_magotan_b8:'VW Magotan B8',vw_tiguan_l:'VW Tiguan L',merc_e300:'Mercedes E300L',cadillac_ct5:'Cadillac CT5',porsche_911:'Porsche 911 Turbo S',volvo_xc60:'Volvo XC60',toyota_camry:'Toyota Camry',honda_accord:'Honda Accord',byd_han:'BYD Han EV',tesla_model3:'Tesla Model 3'};
const checker=async(w,h)=>sharp(Buffer.from(`<svg width="80" height="80"><rect width="80" height="80" fill="#e8e0d4"/><path d="M0 0h40v40H0zM40 40h40v40H40z" fill="#b8c7cb"/></svg>`)).resize(w,h,{fit:'cover'}).png().toBuffer();
async function sheet(fileName,source,kind,cols,w,h){
  const rows=Math.ceil(ids.length/cols),pad=14,label=36,W=cols*(w+pad)+pad,H=rows*(h+label+pad)+pad,layers=[];
  for(let i=0;i<ids.length;i++){const id=ids[i],x=pad+(i%cols)*(w+pad),y=pad+Math.floor(i/cols)*(h+label+pad);
    let bg;
    if(kind==='cockpit')bg=await checker(w,h);else bg=await sharp({create:{width:w,height:h,channels:4,background:kind==='card'?'#0b1116':'#1a2026'}}).png().toBuffer();
    layers.push({input:bg,left:x,top:y});
    const f=path.join(source(id),kind==='card'?'card.png':kind==='cockpit'?'cockpit.png':'chase.png');
    const img=await sharp(f).resize(w,h,{fit:'contain',background:{r:0,g:0,b:0,alpha:0}}).png().toBuffer();
    layers.push({input:img,left:x,top:y});
    layers.push({input:Buffer.from(`<svg width="${w}" height="${label}"><rect width="100%" height="100%" fill="#10171d"/><text x="12" y="23" font-family="Arial,Microsoft YaHei" font-size="14" fill="#ffffff">${names[id]}</text><text x="${w-12}" y="23" text-anchor="end" font-family="Arial" font-size="11" fill="#82939f">${id}</text></svg>`),left:x,top:y+h});
  }
  await sharp({create:{width:W,height:H,channels:4,background:'#081016'}}).composite(layers).png().toFile(path.join(OUT,fileName)); console.log(fileName,W,H);
}
await sheet('_final_cars_sheet.png',id=>path.join(CAR,id),'card',3,500,334);
await sheet('_final_cockpits_sheet.png',id=>path.join(CAR,id),'cockpit',2,760,342);
// scene sheet
const scenes=['garage','side','slope','rightangle','curve','start','crossroad','parking','drive_chase','drive_top','drive_orbit_door'];const scDir=path.join(ROOT,'app/test/scenes');const sw=520,sh=240,pad=14,label=36,cols=2,rows=6,W=cols*(sw+pad)+pad,H=rows*(sh+label+pad)+pad,layers=[];
for(let i=0;i<scenes.length;i++){const name=scenes[i],x=pad+(i%cols)*(sw+pad),y=pad+Math.floor(i/cols)*(sh+label+pad);const img=await sharp(path.join(scDir,name+'.png')).resize(sw,sh,{fit:'cover'}).png().toBuffer();layers.push({input:img,left:x,top:y});layers.push({input:Buffer.from(`<svg width="${sw}" height="${label}"><rect width="100%" height="100%" fill="#10171d"/><text x="12" y="23" font-family="Arial,Microsoft YaHei" font-size="14" fill="#ffffff">${name}</text></svg>`),left:x,top:y+sh});}
await sharp({create:{width:W,height:H,channels:4,background:'#081016'}}).composite(layers).png().toFile(path.join(OUT,'_final_scenes_sheet.png'));console.log('_final_scenes_sheet.png',W,H);
// refresh in-app scene sheet
await sharp(path.join(OUT,'_final_scenes_sheet.png')).toFile(path.join(scDir,'_sheet.png'));

