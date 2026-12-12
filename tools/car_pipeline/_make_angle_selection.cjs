const fs=require('fs');const sel=JSON.parse(fs.readFileSync('tools/car_pipeline/selection.json','utf8'));const old=[
{id:'bmw_m4_competition',uid:'5c0a2dafb1ad408d9fc9eeef9aee531b',length:4.547,height:1.381},
{id:'bmw_m4_f82',uid:'8e87379f40fd40dcac0a751e22c1a188',length:4.549,height:1.418},
{id:'audi_rs7',uid:'384931e3cff9451db310bc74e45b99b6',length:4.761,height:1.438},
{id:'audi_r8',uid:'0e5c6feed3ff489093e33e686dd8f796',length:4.236,height:1.221},
{id:'vw_golf_mk2',uid:'740500f10bc94e7a91c2290e445fcb39',length:3.814,height:1.354},
{id:'tesla_model3',uid:'5ef9b845aaf44203b6d04e2c677e444f',length:4.576,height:1.416}];
const map=new Map(sel.map(c=>[c.id,c]));for(const o of old)if(!map.has(o.id))map.set(o.id,o);const all=[...map.values()].map(c=>({id:c.id,uid:c.uid,length:c.length,height:c.height,hideMaterials:c.hideMaterials||[]}));fs.writeFileSync('tools/car_pipeline/angles_selection.json',JSON.stringify(all,null,2));console.log('cars',all.length);
