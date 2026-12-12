import fs from 'node:fs';
const cars = JSON.parse(fs.readFileSync('tools/car_pipeline/selection.json','utf8'));
const out = [];
for (const c of cars) {
  try {
    const r = await fetch(`https://sketchfab.com/i/models/${c.uid}`, { headers: { accept: 'application/json', referer: `https://sketchfab.com/models/${c.uid}` } });
    const j = await r.json();
    out.push({ id: c.id, name: j.name, author: j.user?.displayName, username: j.user?.username, license: j.license?.label, licenseUrl: j.license?.url, faces: j.faceCount, url: j.viewerUrl, thumb: j.thumbnails?.images?.slice(-1)[0]?.url });
    console.log('OK', c.id, '|', j.name, '|', j.user?.displayName, '|', j.license?.label);
  } catch (e) { console.log('FAIL', c.id, e.message); }
}
fs.writeFileSync('tools/car_pipeline/meta.json', JSON.stringify(out,null,2));
