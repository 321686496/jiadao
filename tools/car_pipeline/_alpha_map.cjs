const sharp = require('E:/Project/jiakaobaodian/tools/car_pipeline/node_modules/sharp');
(async () => {
  const f = 'E:/Project/jiakaobaodian/tools/car_pipeline/_shots/audi_a6_c8_cockpitraw.png';
  const { data, info } = await sharp(f).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const W = info.width, H = info.height;
  console.log('size', W, H);
  // 20x10 ascii map: T=alpha<8, .=alpha<200, #=opaque
  const cols = 40, rows = 18;
  const lines = [];
  for (let r = 0; r < rows; r++) {
    let line = '';
    for (let c = 0; c < cols; c++) {
      let t = 0, n = 0;
      const x0 = Math.floor(c*W/cols), x1 = Math.floor((c+1)*W/cols);
      const y0 = Math.floor(r*H/rows), y1 = Math.floor((r+1)*H/rows);
      for (let y = y0; y < y1; y += 3) for (let x = x0; x < x1; x += 3) { n++; if (data[(y*W+x)*4+3] < 8) t++; }
      const f2 = t/n;
      line += f2 > 0.8 ? ' ' : f2 > 0.35 ? '.' : '#';
    }
    lines.push(line);
  }
  console.log(lines.join('\n'));
  // 采样颜色
  for (const [fx,fy] of [[0.5,0.30],[0.5,0.36],[0.5,0.40],[0.35,0.35],[0.65,0.35],[0.5,0.25]]) {
    const x=Math.round(fx*(W-1)), y=Math.round(fy*(H-1)), o=(y*W+x)*4;
    console.log(fx,fy,'rgba',data[o],data[o+1],data[o+2],data[o+3]);
  }
})();
