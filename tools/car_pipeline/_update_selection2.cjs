const fs=require('fs');
const p='tools/car_pipeline/selection.json';
const cars=JSON.parse(fs.readFileSync(p,'utf8'));
const heights={audi_a8_d4:1.49,audi_a6_c8:1.46,cadillac_ct5:1.45,vw_magotan_b8:1.46,vw_tiguan_l:1.67,bmw_530li:1.50,merc_e300:1.47,porsche_911:1.30,volvo_xc60:1.66,toyota_camry:1.45,honda_accord:1.45,byd_han:1.50};
const hides={
  cadillac_ct5:['edge_color000255']
};
const glass={
  audi_a8_d4:['windowglass.073','clearglass.078'],
  cadillac_ct5:['_2020_Cadillac_CT5_r_glass','_2020_Cadillac_CT5_glass','_2020_Cadillac_CT5_d_glass','_2020_Cadillac_CT5_o_glass','_2020_Cadillac_CT5_vd_glass'],
  vw_magotan_b8:['VWMI_Glass1','VWMI_Glass_Light1'],
  vw_tiguan_l:['glass'],
  porsche_911:['glass'],
  volvo_xc60:['Carro_Vidros2','Carro_Vidros2_1'],
  toyota_camry:['EGLASS1.001','GLASS.001','GLASS1.001','RVGLASS.001','RGLASS2.001']
};
for(const c of cars){
  c.height=heights[c.id]||1.5;
  if(hides[c.id])c.hideMaterials=hides[c.id];
  if(glass[c.id])c.glassMaterials=glass[c.id];
  if(c.id==='porsche_911')c.name='911 Turbo S';
}
fs.writeFileSync(p,JSON.stringify(cars,null,2)+'\n');
console.log(cars.map(c=>`${c.id} h=${c.height} hide=${(c.hideMaterials||[]).length} glass=${(c.glassMaterials||[]).length}`).join('\n'));
