const get = async (u) => { const r = await fetch(u, {headers:{Accept:'application/json'}}); if(!r.ok) throw new Error(r.status); return r.json(); };
for (const q of ['Audi A8', 'Audi A8L', 'Audi A8 D5']) {
  const res = await get(`https://api.sketchfab.com/v3/search?type=models&downloadable=true&licenses=by&count=24&q=${encodeURIComponent(q)}`);
  console.log('== ' + q);
  for (const m of res.results) {
    if (!/audi/i.test(m.name) || !/a8/i.test(m.name)) continue;
    console.log([m.name, m.user?.username, m.faceCount, m.uid, m.license?.label].join(' | '));
  }
}
