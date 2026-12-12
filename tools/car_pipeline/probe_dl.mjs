const uid='04925f2cea0c4090a58d13d88e3f16d9';
for (const u of [
  `https://api.sketchfab.com/v3/models/${uid}/download`,
  `https://sketchfab.com/i/models/${uid}/download`,
]) {
  try {
    const r = await fetch(u, { headers: { accept:'application/json', referer:`https://sketchfab.com/models/${uid}`, 'user-agent':'Mozilla/5.0 Chrome/131' }});
    console.log(u, r.status, (await r.text()).slice(0,300));
  } catch(e) { console.log(u, 'ERR', e.message); }
}
