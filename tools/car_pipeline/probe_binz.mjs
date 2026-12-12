import fs from 'node:fs';
const u='https://media.sketchfab.com/models/04925f2cea0c4090a58d13d88e3f16d9/70759cd15fda444196d88da5ba4209eb/files/466d88679c9f45eaa698b940df3e7ce9/file.binz';
const r = await fetch(u);
const b = Buffer.from(await r.arrayBuffer());
fs.writeFileSync('tools/car_pipeline/a6.binz', b);
console.log('status', r.status, 'bytes', b.length, 'head', b.subarray(0,32).toString('hex'));
for (const [name, fn] of [['gunzip', ()=>import('node:zlib').then(z=>z.gunzipSync(b))], ['inflate', ()=>import('node:zlib').then(z=>z.inflateSync(b))], ['brotli', ()=>import('node:zlib').then(z=>z.brotliDecompressSync(b))]]) {
  try { const out = await fn(); console.log(name, 'OK', out.length, out.subarray(0,60).toString('utf8').replace(/[^\x20-\x7e]/g,'.')); } catch(e) { console.log(name, 'fail', e.message); }
}
