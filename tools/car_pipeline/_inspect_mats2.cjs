const j = require('E:/Project/jiakaobaodian/tools/car_pipeline/_probe_mats.json');
for (const m of j) {
  const s = JSON.stringify(m);
  const tex = [];
  const re = /"name":"([^"]+)"/g; let mm;
  while ((mm = re.exec(s))) tex.push(mm[1]);
  const uris = [];
  const re2 = /"(?:uri|url)":"([^"]+)"/g;
  while ((mm = re2.exec(s))) uris.push(mm[1]);
  console.log('==', m.name, '| names:', [...new Set(tex)].slice(0,6).join(','), '| uri:', [...new Set(uris)].slice(0,4).map(u=>u.split('/').pop()).join(','));
  for (const k of ['BaseColor','Opacity','Diffuse','Matcap']) {
    const c = m.channels?.[k];
    if (c && c.texture) console.log('   ', k, 'tex uid', c.texture.uid, 'name', c.texture.name, 'factor', c.factor);
  }
}
