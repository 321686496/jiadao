import sharp from 'sharp';
import fs from 'node:fs';
const dir = 'E:/Project/jiakaobaodian/app/test/scenes';
const names = ['garage','side','slope','rightangle','curve','start','crossroad','parking'];
const CW = 422, CH = 195;
const cols = 2, rows = 4;
const parts = [];
for (let i = 0; i < names.length; i++) {
  const x = (i % cols) * CW, y = Math.floor(i / cols) * CH;
  const buf = await sharp(`${dir}/${names[i]}.png`).resize(CW, CH - 22, { fit: 'cover' }).toBuffer();
  parts.push({ input: buf, left: x, top: y });
  parts.push({ input: Buffer.from(`<svg width="${CW}" height="22"><rect width="${CW}" height="22" fill="#111"/><text x="8" y="16" font-family="Microsoft YaHei" font-size="13" fill="#fff">${names[i]}</text></svg>`), left: x, top: y + CH - 22 });
}
await sharp({ create: { width: CW * cols, height: CH * rows, channels: 3, background: '#000' } }).composite(parts).png().toFile('E:/Project/jiakaobaodian/app/test/scenes/_sheet.png');
console.log('ok');
