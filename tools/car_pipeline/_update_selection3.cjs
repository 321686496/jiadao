const fs=require('fs');const p='tools/car_pipeline/selection.json';let cars=JSON.parse(fs.readFileSync(p,'utf8'));
for(const c of cars){
 if(c.id==='merc_e300'){c.uid='136ecd58732b4f88b0bcd3cb74a71e54';c.name='E 300 L';c.length=5.07;c.height=1.47;c.cockpit={driverX:.36,eyeY:1.10,eyeZ:-.08};delete c.glassMaterials;delete c.hideMaterials;}
 if(c.id==='honda_accord'){c.glassMaterials=['material_0'];c.cockpit={driverX:.35,eyeY:1.48,eyeZ:-.12};}
}
fs.writeFileSync(p,JSON.stringify(cars,null,2)+'\n');
