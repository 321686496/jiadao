const get = async (u) => { const r = await fetch(u, {headers:{Accept:'application/json'}}); if(!r.ok) throw new Error(r.status); return r.json(); };
for (const q of ['Porsche 911', 'Porsche 911 Carrera', 'Porsche 992']) {
  const res = await get(`https://api.sketchfab.com/v3/search?type=models&downloadable=true&licenses=by&count=24&q=${encodeURIComponent(q)}`);
  console.log('== ' + q);
  for (const m of res.results) {
    if (!/porsche/i.test(m.name) || !/911|carrera|992/i.test(m.name)) continue;
    console.log([m.name, m.user?.username, m.faceCount, m.uid].join(' | '));
  }
}
