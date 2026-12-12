const sharp = require('./node_modules/sharp');
const fs = require('fs');
const files = [
  'E:/Project/jiakaobaodian/app/assets/models/car/bmw_m4_competition/cockpit.png',
  'E:/Project/jiakaobaodian/app/assets/models/car/audi_a6_c8/cockpit.png',
  'E:/Project/jiakaobaodian/app/assets/models/car/vw_magotan_b8/cockpit.png',
  'E:/Project/jiakaobaodian/app/assets/models/car/cadillac_ct5/cockpit.png',
];
(async () => {
  for (const f of files) {
    if (!fs.existsSync(f)) { console.log(f, 'missing'); continue; }
    const img = sharp(f);
    const m = await img.metadata();
    const { data, info } = await img.ensureAlpha().raw().toBuffer({ resolveWithObject: true });
    let transp = 0;
    for (let i = 3; i < data.length; i += 4) if (data[i] < 8) transp++;
    const total = info.width * info.height;
    // 采样上部中央（挡风玻璃区域）
    const samples = [];
    for (const [fx, fy] of [[0.5,0.18],[0.5,0.28],[0.25,0.22],[0.75,0.22],[0.5,0.42]]) {
      const x = Math.round(fx*(info.width-1)), y = Math.round(fy*(info.height-1));
      const o = (y*info.width+x)*4;
      samples.push(`(${fx},${fy})=rgba(${data[o]},${data[o+1]},${data[o+2]},${data[o+3]})`);
    }
    console.log(f, `${info.width}x${info.height}`, 'transparent%', (transp/total*100).toFixed(1), samples.join(' '));
  }
})();


