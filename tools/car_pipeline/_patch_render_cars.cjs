const fs=require('fs');
const p='tools/car_pipeline/render_cars.mjs';
let s=fs.readFileSync(p,'utf8');
function replaceBetween(src,start,end,repl){const a=src.indexOf(start);const b=src.indexOf(end,a);if(a<0||b<0)throw new Error(`markers missing: ${start.slice(0,40)} / ${end.slice(0,40)}`);return src.slice(0,a)+repl+src.slice(b);}
const loadBlock=`async function waitNodeMap(page, timeoutMs = 300000) {
  const t0 = Date.now();
  while (Date.now() - t0 < timeoutMs) {
    const r = await page.evaluate(() => new Promise((resolve) => {
      let done = false;
      const timer = setTimeout(() => { if (!done) { done = true; resolve({ timeout: true }); } }, 5000);
      try {
        window.__api.getNodeMap((e, v) => {
          if (done) return;
          done = true; clearTimeout(timer);
          resolve({ count: Object.keys(v || {}).length, err: String(e || '') });
        });
      } catch (err) { done = true; clearTimeout(timer); resolve({ error: String(err) }); }
    }));
    if ((r.count || 0) > 1) return r.count;
    await sleep(2500);
  }
  throw new Error('node map timeout');
}

async function loadCar(page, uid) {
  await page.goto(HOST, { waitUntil: 'domcontentloaded' });
  await page.evaluate((uid) => new Promise((resolve, reject) => {
    const iframe = document.getElementById('viewer');
    const client = new Sketchfab(iframe);
    const timer = setTimeout(() => reject(new Error('viewer init timeout')), 120000);
    client.init(uid, {
      autostart: 1, transparent: 1, continuousRender: 1,
      ui_infos: 0, ui_controls: 0, ui_stop: 0, ui_watermark: 0, ui_annotations: 0,
      ui_hint: 0, ui_general_controls: 0, ui_help: 0, ui_settings: 0, ui_fullscreen: 0,
      ui_loading: 0, scrollwheel: 1, double_click: 0, shadow: 1,
      success(api) {
        window.__api = api;
        clearTimeout(timer);
        api.start();
        resolve();
      },
      error(e) { clearTimeout(timer); reject(new Error(String(e))); },
    });
  }), uid);
  const count = await waitNodeMap(page);
  await sleep(4000);
  return count;
}
`;
s=replaceBetween(s,'async function loadCar(page, uid) {','async function hideUi(page) {',loadBlock);

const cockpitBlock=`/** 统计座舱图各关键区域的透明率与亮度，用于自动挑选驾驶员眼位。 */
async function cockpitStats(buf) {
  const { data, info } = await sharp(buf).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const region = (x0, y0, x1, y1) => {
    let n = 0, clear = 0, solid = 0, lum = 0;
    const xa = Math.round(info.width * x0), xb = Math.round(info.width * x1);
    const ya = Math.round(info.height * y0), yb = Math.round(info.height * y1);
    for (let y = ya; y < yb; y++) {
      for (let x = xa; x < xb; x++) {
        const i = (y * info.width + x) * 4;
        const a = data[i + 3];
        n++;
        if (a < 8) clear++;
        else { solid++; lum += (data[i] + data[i + 1] + data[i + 2]) / 3; }
      }
    }
    return { clear: n ? clear / n : 0, solid: n ? solid / n : 0, lum: solid ? lum / solid : 0 };
  };
  return {
    wind: region(0.24, 0.10, 0.76, 0.46),
    dash: region(0.12, 0.60, 0.88, 0.96),
    roof: region(0.20, 0.00, 0.80, 0.08),
    sideL: region(0.00, 0.10, 0.12, 0.86),
    sideR: region(0.88, 0.10, 1.00, 0.86),
    all: region(0, 0, 1, 1),
  };
}

async function materialIndex(page) {
  const mats = await page.evaluate(() => new Promise((r) => window.__api.getMaterialList((e, v) => r(v))));
  const nodes = await page.evaluate(() => new Promise((r) => window.__api.getNodeMap((e, v) => r(v))));
  const byMat = new Map();
  const seen = new Set();
  (function walk(n) {
    if (!n || typeof n !== 'object' || seen.has(n)) return;
    seen.add(n);
    if (n.materialID && n.instanceID !== undefined) {
      if (!byMat.has(n.materialID)) byMat.set(n.materialID, new Set());
      byMat.get(n.materialID).add(n.instanceID);
    }
    for (const k of Object.keys(n)) {
      const v = n[k];
      if (v && typeof v === 'object') walk(v);
    }
  })(nodes);
  return { mats, byMat };
}

const hideOne = (page, id) => page.evaluate((id) => new Promise((r) => window.__api.hide(id, () => r())), id);
const showOne = (page, id) => page.evaluate((id) => new Promise((r) => window.__api.show(id, () => r())), id);

async function hideNamed(page, names, log, label = 'hidden') {
  if (!names || !names.length) return [];
  const { mats, byMat } = await materialIndex(page);
  const exact = mats.filter((m) => names.includes(m.name));
  const fuzzy = mats.filter((m) => !names.includes(m.name) && names.some((n) => m.name.toLowerCase().includes(String(n).toLowerCase())));
  const chosen = [...exact, ...fuzzy];
  for (const m of chosen) for (const id of byMat.get(m.id) || []) await hideOne(page, id);
  if (chosen.length) await sleep(500);
  log(`${label}=${chosen.map((m) => m.name).join(',') || 'none'}`);
  return chosen.map((m) => m.name);
}

/**
 * 优先使用模型里明确的玻璃材质名。没有名称时，按“挡风玻璃变透明、
 * 但仪表台不能被一起删掉”的增量规则自动识别。A6 这类原生玻璃已透明的模型直接跳过。
 */
async function hideGlass(page, car, log) {
  if (car.glassMaterials && car.glassMaterials.length) return hideNamed(page, car.glassMaterials, log, 'glass');
  const baseBuf = await shot(page, 800, 360, 600);
  const base = await cockpitStats(baseBuf);
  if (base.wind.clear > 0.20) {
    log(`glass=native-transparent ${(base.wind.clear * 100).toFixed(1)}%`);
    return [];
  }
  const { mats, byMat } = await materialIndex(page);
  const results = [];
  for (const m of mats) {
    const ids = byMat.get(m.id);
    if (!ids || !ids.size) continue;
    for (const id of ids) await hideOne(page, id);
    await sleep(280);
    const st = await cockpitStats(await shot(page, 800, 360, 420));
    results.push({ m, ids: [...ids], jump: st.wind.clear - base.wind.clear, dashDrop: base.dash.solid - st.dash.solid, clear: st.wind.clear });
    for (const id of ids) await showOne(page, id);
    await sleep(140);
  }
  results.sort((a, b) => b.jump - a.jump);
  const top = results.length ? results[0].jump : 0;
  const viable = results.filter((r) => r.jump > Math.max(0.035, top * 0.35) && r.dashDrop < 0.12);
  const chosen = viable.sort((a, b) => b.jump - a.jump).slice(0, 2);
  for (const r of chosen) for (const id of r.ids) await hideOne(page, id);
  await sleep(450);
  log(`glass=${chosen.map((r) => r.m.name).join(',') || 'none'} base=${(base.wind.clear * 100).toFixed(1)}% jump=${chosen.map((r) => (r.jump * 100).toFixed(1)).join('/') || '0'}`);
  return chosen.map((r) => r.m.name);
}

function cockpitEye(C, front, right, scale, groundZ, car, lonF, eyeH, driverX) {
  const lonOff = lonF * car.length / scale;
  const latOff = -driverX / scale;
  return [
    C[0] + front[0] * lonOff + right[0] * latOff,
    C[1] + front[1] * lonOff + right[1] * latOff,
    groundZ + eyeH / scale,
  ];
}

/** 多机位评分：要求挡风玻璃有透视、仪表台保留、两侧 A 柱不过度缺失。 */
async function pickCockpit(page, car, C, front, right, scale, groundZ, log) {
  const cp = car.cockpit || {};
  const driverX = cp.driverX ?? 0.36;
  const h = car.height || 1.5;
  const lonSet = new Set([-0.30, -0.22, -0.14, -0.06, 0.02]);
  if (Number.isFinite(cp.eyeZ)) lonSet.add(cp.eyeZ);
  const heightSet = new Set([h * 0.66, h * 0.75, h * 0.84]);
  if (Number.isFinite(cp.eyeY)) heightSet.add(cp.eyeY);
  const candidates = [];
  await setShadow(false);
  await setFov(page, 66);
  for (const lonF of [...lonSet].sort((a, b) => a - b)) {
    for (const eyeH of [...heightSet].sort((a, b) => a - b)) {
      const eye = cockpitEye(C, front, right, scale, groundZ, car, lonF, eyeH, driverX);
      const look = v3.add(eye, v3.add(v3.mul(front, 6), v3.mul(UP, -0.6)));
      await setCam(page, eye, look, 320);
      const st = await cockpitStats(await shot(page, 800, 360, 430));
      const wind = st.wind.clear, dash = st.dash.solid, overall = st.all.solid;
      const sides = Math.min(1, st.sideL.solid + st.sideR.solid);
      let score = 2.6 * wind + 2.0 * dash + 0.45 * sides + 0.25 * st.roof.solid;
      score -= 1.7 * Math.max(0, 0.55 - dash);
      score -= 1.1 * Math.max(0, 0.10 - wind);
      if (overall > 0.985) score -= 0.8;
      if (overall < 0.04) score -= 1.2;
      score -= 0.10 * Math.abs(lonF - (cp.eyeZ ?? -0.08)) / 0.2;
      candidates.push({ lonF, eyeH, eye, look, score, st });
    }
  }
  candidates.sort((a, b) => b.score - a.score);
  const best = candidates[0];
  log(`cockpit lon=${best.lonF.toFixed(2)} eye=${best.eyeH.toFixed(2)} score=${best.score.toFixed(2)} wind=${(best.st.wind.clear * 100).toFixed(0)}% dash=${(best.st.dash.solid * 100).toFixed(0)}%`);
  log(`  runner-up lon=${candidates[1].lonF.toFixed(2)} eye=${candidates[1].eyeH.toFixed(2)} score=${candidates[1].score.toFixed(2)} wind=${(candidates[1].st.wind.clear * 100).toFixed(0)}% dash=${(candidates[1].st.dash.solid * 100).toFixed(0)}%`);
  return { best, candidates, driverX };
}
`;
s=replaceBetween(s,'/**\n * 座舱视角必须让挡风玻璃透明','async function setup(page) {',cockpitBlock);

const cockpitRender=`  // ---------- 5. 驾驶位视角 ----------
  // 先把明确的玻璃材质处理掉，再自动搜索最像驾驶员眼位的机位。
  const cp0 = car.cockpit || {};
  await setShadow(false);
  await setFov(page, 66);
  const probeEye = cockpitEye(C, front, right, scale, groundZ, car, cp0.eyeZ ?? -0.08, (car.height || 1.5) * 0.75, cp0.driverX ?? 0.36);
  const probeLook = v3.add(probeEye, v3.add(v3.mul(front, 6), v3.mul(UP, -0.6)));
  await setCam(page, probeEye, probeLook, 700);
  await hideGlass(page, car, log);
  let picked = await pickCockpit(page, car, C, front, right, scale, groundZ, log);
  if (picked.best.st.wind.clear < 0.12) {
    log(`cockpit glass retry at selected view`);
    await hideGlass(page, car, log);
    picked = await pickCockpit(page, car, C, front, right, scale, groundZ, log);
  }
  await setFov(page, 66);
  await setCam(page, picked.best.eye, picked.best.look, 900);
  const cockpitBuf = await shot(page, 1600, 720, 1100);
  const cockpitStatsFinal = await cockpitStats(cockpitBuf);
  log(`cockpit final wind=${(cockpitStatsFinal.wind.clear * 100).toFixed(0)}% dash=${(cockpitStatsFinal.dash.solid * 100).toFixed(0)}%`);

  // 另一侧座舱候选，便于逐车确认驾驶员在左舵还是右舵
  const altEye = cockpitEye(C, front, right, scale, groundZ, car, picked.best.lonF, picked.best.eyeH, -picked.driverX);
  const altLook = v3.add(altEye, v3.add(v3.mul(front, 6), v3.mul(UP, -0.6)));
  await setCam(page, altEye, altLook, 500);
  const cockpitAlt = await shot(page, 800, 360, 700);
  fs.writeFileSync(path.join(TMP, `${car.id}_ck_alt.png`), cockpitAlt);

  // ---------- 6. 输出 ----------
  const dir = path.join(ASSETS, car.id);
  fs.mkdirSync(dir, { recursive: true });
  if (!cockpitOnly) {
    await sharp(await crop(cardBuf, 0.05)).resize({ width: 560 }).png().toFile(path.join(dir, 'card.png'));
    await sharp(await crop(chaseBuf, 0.04)).resize({ height: 900 }).png().toFile(path.join(dir, 'chase.png'));
    await sharp(top).resize({ height: 1000 }).png().toFile(path.join(dir, 'top.png'));
  }
  let ck = cockpitBuf;
  if (car.mirrorCockpit) ck = await sharp(ck).flop().png().toBuffer();
  await sharp(ck).resize({ width: 1600, height: 720, fit: 'fill' }).png().toFile(path.join(dir, 'cockpit.png'));

  fs.writeFileSync(path.join(TMP, `${car.id}_info.json`), JSON.stringify({ C, R, front, right, scale, lengthUnits, groundZ, sideBox, st, fov, cockpit: { lonF: picked.best.lonF, eyeH: picked.best.eyeH, driverX: picked.driverX, score: picked.best.score, windClear: cockpitStatsFinal.wind.clear, dashSolid: cockpitStatsFinal.dash.solid } }, null, 2));
  if (debug) {
    fs.writeFileSync(path.join(TMP, `${car.id}_topraw.png`), topBuf);
    fs.writeFileSync(path.join(TMP, `${car.id}_side.png`), sideBuf);
    fs.writeFileSync(path.join(TMP, `${car.id}_cardraw.png`), cardBuf);
    fs.writeFileSync(path.join(TMP, `${car.id}_chaseraw.png`), chaseBuf);
    fs.writeFileSync(path.join(TMP, `${car.id}_cockpitraw.png`), cockpitBuf);
  }
  return { id: car.id, lengthUnits, scale, groundZ, cockpit: { lonF: picked.best.lonF, eyeH: picked.best.eyeH, windClear: cockpitStatsFinal.wind.clear, dashSolid: cockpitStatsFinal.dash.solid }, ok: true };
}
`;
s=replaceBetween(s,'  // ---------- 5. 驾驶位视角 ----------','async function renderOne',''); // placeholder no-op
// Find start of section and end at return before renderOne closing; replace through old return.
const a=s.indexOf('  // ---------- 5. 驾驶位视角 ----------');
const b=s.indexOf('\n}\n\nconst ctx = await chromium.launchPersistentContext',a);
if(a<0||b<0) throw new Error('cockpit render markers missing');
s=s.slice(0,a)+cockpitRender+s.slice(b+2);

const loopBlock=`const report = [];
for (const car of cars) {
  const dir = path.join(ASSETS, car.id);
  if (!force && ['chase.png', 'top.png', 'cockpit.png', 'card.png'].every((f) => fs.existsSync(path.join(dir, f)))) {
    console.log(`SKIP ${car.id}`); continue;
  }
  let done = null;
  let lastError = '';
  for (let attempt = 1; attempt <= 2 && !done; attempt++) {
    const page = await ctx.newPage();
    try {
      const t0 = Date.now();
      const r = await renderOne(page, car);
      done = r;
      console.log(`OK ${car.id} ${Math.round((Date.now() - t0) / 1000)}s len=${r.lengthUnits.toFixed(1)}u scale=${r.scale.toFixed(4)} cockW=${(r.cockpit.windClear * 100).toFixed(0)}% cockD=${(r.cockpit.dashSolid * 100).toFixed(0)}%`);
    } catch (e) {
      lastError = String(e.message || e);
      console.error(`FAIL ${car.id} attempt ${attempt}: ${lastError}`);
    } finally {
      await page.close().catch(() => {});
    }
  }
  if (done) report.push(done);
  else report.push({ id: car.id, ok: false, error: lastError });
}
`;
const la=s.indexOf('const report = [];');
const lb=s.indexOf("fs.writeFileSync(path.join(TMP, 'render_report.json')",la);
if(la<0||lb<0) throw new Error('loop markers missing');
s=s.slice(0,la)+loopBlock+s.slice(lb);
// Insert hideMaterials right after setup and log in renderOne.
const marker="  const { C, R, a0, setShadow } = await setup(page);\n  log(`center=${C.map((v) => v.toFixed(2)).join(',')} R=${R.toFixed(2)}`);\n";
if(!s.includes(marker)) throw new Error('setup marker missing');
s=s.replace(marker, marker+"  await hideNamed(page, car.hideMaterials, log, 'hideMaterials');\n");
fs.writeFileSync(p,s);
console.log('patched',p,'bytes',s.length);
