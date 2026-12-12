const j = require('E:/Project/jiakaobaodian/tools/car_pipeline/_probe_nodes.json');
console.log('top keys', Object.keys(j).slice(0, 20));
const s = JSON.stringify(j);
console.log('sample', s.slice(0, 1800));
// 收集所有 name / material name
const names = new Set();
const mats = new Set();
function walk(n, d) {
  if (!n || typeof n !== 'object' || d > 8) return;
  if (n.name) names.add(n.name);
  if (n.material && n.material.name) mats.add(n.material.name);
  if (n.materialName) mats.add(n.materialName);
  for (const k of Object.keys(n)) {
    const v = n[k];
    if (v && typeof v === 'object') walk(v, d + 1);
  }
}
walk(j, 0);
console.log('names', [...names].slice(0, 80));
console.log('mats', [...mats].slice(0, 80));
