const j = require('E:/Project/jiakaobaodian/tools/car_pipeline/_probe_mats.json');
for (const m of j) {
  console.log('=== ' + m.name);
  console.log(JSON.stringify({ id: m.id, cullFace: m.cullFace, reflection: m.reflection, shadeless: m.shadeless, channels: m.channels }, null, 1).slice(0, 1400));
}
