import fs from 'node:fs';
import path from 'node:path';
import sharp from 'sharp';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const selection = JSON.parse(fs.readFileSync(path.join(__dirname, 'selection.json'), 'utf8'));
const outDir = path.join(__dirname, 'thumbs');
fs.mkdirSync(outDir, { recursive: true });

const items = [];
for (const car of selection) {
  const res = await fetch(`https://api.sketchfab.com/v3/models/${car.uid}`, { headers: { Accept: 'application/json' } });
  if (!res.ok) { console.log('skip', car.id, res.status); continue; }
  const j = await res.json();
  const url = j.thumbnails?.images?.find((i) => i.width >= 1024)?.url ?? j.thumbnails?.images?.at(-1)?.url;
  if (!url) { console.log('no thumb', car.id); continue; }
  const buf = Buffer.from(await (await fetch(url)).arrayBuffer());
  const file = path.join(outDir, `${car.id}.jpg`);
  fs.writeFileSync(file, buf);
  items.push({ ...car, name2: j.name, author: j.user?.displayName ?? '', license: j.license?.label, faces: j.faceCount, file });
  console.log('ok', car.id, j.name, j.faceCount);
}

const CELL_W = 440, CELL_H = 330, COLS = 4;
const rows = Math.ceil(items.length / COLS);
const W = CELL_W * COLS, H = CELL_H * rows;
const parts = [];
for (let i = 0; i < items.length; i++) {
  const it = items[i];
  const x = (i % COLS) * CELL_W, y = Math.floor(i / COLS) * CELL_H;
  const img = await sharp(it.file).resize(CELL_W - 16, CELL_H - 60, { fit: 'contain', background: { r: 255, g: 255, b: 255, alpha: 1 } }).png().toBuffer();
  parts.push({ input: img, left: x + 8, top: y + 8 });
  const label = `${it.brand} ${it.name}`;
  const sub = `${it.author} · ${Math.round(it.faces / 1000)}k 面`;
  parts.push({
    input: Buffer.from(`<svg width="${CELL_W - 16}" height="52"><text x="0" y="22" font-family="Segoe UI, Microsoft YaHei" font-size="22" fill="#111">${label.replace(/&/g, '&amp;')}</text><text x="0" y="44" font-family="Segoe UI, Microsoft YaHei" font-size="15" fill="#666">${sub.replace(/&/g, '&amp;')}</text></svg>`),
    left: x + 8, top: y + CELL_H - 52,
  });
}
await sharp({ create: { width: W, height: H, channels: 3, background: '#fff' } }).composite(parts).jpeg({ quality: 88 }).toFile(path.join(__dirname, 'roster_sheet.jpg'));
console.log('sheet ->', path.join(__dirname, 'roster_sheet.jpg'));
