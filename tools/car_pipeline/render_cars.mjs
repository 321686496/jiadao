#!/usr/bin/env node
/**
 * Sketchfab Viewer API 批量渲染真实车模四视角（可商用 CC BY 4.0 模型）。
 *
 * 关键点：
 *  - 模型原点/真实中心用 focusOnVisibleGeometries 求，默认 camera target 并不可靠。
 *  - 关闭 camera constraints，才能把眼位放进驾驶室。
 *  - 顶视用 environment.shadowEnabled=false 去掉地面阴影，再用相机方位保证车头朝上。
 *  - 全部机位按“米”计算，避免 fit() 反馈环。
 */
import { chromium } from 'playwright-core';
import sharp from 'sharp';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..', '..');
const ASSETS = path.join(ROOT, 'app', 'assets', 'models', 'car');
const TMP = path.join(__dirname, '_shots');
const HOST = 'file:///' + path.join(__dirname, 'viewer_host.html').replaceAll('\\', '/');
const PROFILE = 'E:/Project/jiakaobaodian/.chrome-render-pw';
const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe';

const args = process.argv.slice(2);
const opt = (n, d = null) => { const i = args.indexOf(`--${n}`); return i >= 0 ? (args[i + 1] ?? true) : d; };
const flag = (n) => args.includes(`--${n}`);
const only = String(opt('only', '') || '').split(',').map((s) => s.trim()).filter(Boolean);
const force = flag('force');
const debug = flag('debug');
const cockpitOnly = flag('cockpit-only');
const cars = JSON.parse(fs.readFileSync(path.join(__dirname, 'selection.json'), 'utf8'))
  .filter((c) => !only.length || only.includes(c.id));
fs.mkdirSync(TMP, { recursive: true });

const spoofGpu = () => {
  for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) {
    if (!C) continue;
    const orig = C.prototype.getParameter;
    C.prototype.getParameter = function (p) {
      if (p === 37445) return 'NVIDIA Corporation';
      if (p === 37446) return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';
      return orig.call(this, p);
    };
  }
};

const v3 = {
  add: (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]],
  sub: (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]],
  mul: (a, s) => [a[0] * s, a[1] * s, a[2] * s],
  dot: (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2],
  cross: (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]],
  len: (a) => Math.hypot(a[0], a[1], a[2]),
  norm: (a) => { const l = Math.hypot(a[0], a[1], a[2]) || 1; return [a[0] / l, a[1] / l, a[2] / l]; },
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const UP = [0, 0, 1];
const D2R = Math.PI / 180;

async function alphaStats(buf, thr = 6) {
  const { data, info } = await sharp(buf).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  let x0 = info.width, y0 = info.height, x1 = -1, y1 = -1, n = 0, sx = 0, sy = 0;
  const pts = [];
  for (let y = 0; y < info.height; y++) {
    for (let x = 0; x < info.width; x++) {
      if (data[(y * info.width + x) * 4 + 3] >= thr) {
        n++; sx += x; sy += y;
        if (x < x0) x0 = x; if (x > x1) x1 = x;
        if (y < y0) y0 = y; if (y > y1) y1 = y;
        if (thr >= 200) pts.push(x, y);
      }
    }
  }
  if (x1 < 0) return null;
  const cx = sx / n, cy = sy / n;
  let cxx = 0, cyy = 0, cxy = 0;
  for (let i = 0; i < pts.length; i += 2) {
    const dx = pts[i] - cx, dy = pts[i + 1] - cy;
    cxx += dx * dx; cyy += dy * dy; cxy += dx * dy;
  }
  return { x0, y0, x1, y1, w: x1 - x0 + 1, h: y1 - y0 + 1, W: info.width, H: info.height, n, cx, cy, cxx, cyy, cxy };
}

async function crop(buf, padRatio = 0.035) {
  const b = await alphaStats(buf, 6);
  if (!b) throw new Error('empty render');
  const pad = Math.round(Math.max(b.w, b.h) * padRatio);
  const left = Math.max(0, b.x0 - pad), top = Math.max(0, b.y0 - pad);
  const width = Math.min(b.W - left, b.w + pad * 2), height = Math.min(b.H - top, b.h + pad * 2);
  return sharp(buf).extract({ left, top, width, height }).png().toBuffer();
}

async function waitNodeMap(page, timeoutMs = 300000) {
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


async function hideUi(page) {
  for (const f of page.frames()) {
    if (!f.url().includes('/embed')) continue;
    await f.addStyleTag({
      content: '.gui,.overlays,.hotspots,.loading-container,.viewer-hint,.model-inspector__empty-2d-view,.titlebar{display:none!important}',
    }).catch(() => {});
  }
}

const ev = (page, fn, arg) => page.evaluate(fn, arg);
const getCam = (page) => ev(page, () => new Promise((r) => window.__api.getCameraLookAt((e, c) => r(c))));
const getFov = (page) => ev(page, () => new Promise((r) => window.__api.getFov((e, f) => r(f))));
const setFov = (page, f) => ev(page, (f) => new Promise((r) => window.__api.setFov(f, () => r())), f);
const setCam = async (page, pos, target, wait = 800) => {
  await page.evaluate(({ pos, target }) => new Promise((r) => window.__api.setCameraLookAt(pos, target, 0, () => r())), { pos, target });
  await sleep(wait);
};
async function shot(page, w, h, wait = 1200) {
  await page.setViewportSize({ width: w, height: h });
  await sleep(wait);
  return page.screenshot({ omitBackground: true });
}

/** 统计某一横向条带内完全透明的比例，用于识别玻璃材质 */
async function bandAlpha(page, y0, y1) {
  const buf = await page.screenshot({ omitBackground: true });
  const { data, info } = await sharp(buf).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const ya = Math.round(info.height * y0), yb = Math.round(info.height * y1);
  let t = 0, n = 0;
  for (let y = ya; y < yb; y++) {
    for (let x = 0; x < info.width; x++) {
      n++;
      if (data[(y * info.width + x) * 4 + 3] < 8) t++;
    }
  }
  return n ? t / n : 0;
}

/** 统计座舱图各关键区域的透明率与亮度，用于自动挑选驾驶员眼位。 */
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


async function setup(page) {
  await ev(page, () => new Promise((r) => { try { window.__api.focusOnVisibleGeometries(0, () => r()); } catch (e) { r(); } }));
  await sleep(1200);
  const cam = await getCam(page);
  const C = cam.target.slice();
  const R = v3.len(v3.sub(cam.position, C));
  await ev(page, () => new Promise((r) => { try { window.__api.setEnableCameraConstraints(false, () => r()); } catch (e) { r(); } }));
  const env = await ev(page, () => new Promise((r) => window.__api.getEnvironment((e, v) => r(v))));
  const setShadow = async (on) => {
    await ev(page, ({ env, on }) => new Promise((r) => window.__api.setEnvironment({ ...env, shadowEnabled: on }, () => r())), { env, on });
    await sleep(500);
  };
  const a0 = v3.norm([cam.position[0] - C[0], cam.position[1] - C[1], 0]);
  const fov0 = await getFov(page);
  return { C, R, a0, fov0, setShadow };
}

function axisFromTop(st) {
  const theta = 0.5 * Math.atan2(2 * st.cxy, st.cxx - st.cyy);
  return [Math.cos(theta), Math.sin(theta)];
}

async function renderOne(page, car) {
  const log = (m) => console.log(`  ${car.id} ${m}`);
  await page.setViewportSize({ width: 1280, height: 1280 });
  await loadCar(page, car.uid);
  await hideUi(page);
  await sleep(3000);

  const { C, R, a0, setShadow } = await setup(page);
  log(`center=${C.map((v) => v.toFixed(2)).join(',')} R=${R.toFixed(2)}`);
  await hideNamed(page, car.hideMaterials, log, 'hideMaterials');

  await setShadow(false);
  await setFov(page, 45);

  // ---------- 1. 粗俯视求车轴 ----------
  const TW = 1500, TH = 1500;
  const dTopRough = 1.55 * R;
  await setCam(page, v3.add(C, v3.add(v3.mul(UP, dTopRough), v3.mul(a0, 0.10 * R / 3))), C);
  let topRough = await shot(page, TW, TH);
  let st = await alphaStats(topRough, 200);
  if (!st) throw new Error('top render failed');

  const camTop = await getCam(page);
  const viewDir = v3.norm(v3.sub(C, camTop.position));
  const screenRight = v3.norm(v3.cross(viewDir, UP));
  const screenUp = v3.norm(v3.cross(screenRight, viewDir));
  let vImg = axisFromTop(st);
  let axisW = v3.norm(v3.add(v3.mul(screenRight, vImg[0]), v3.mul(screenUp, -vImg[1])));
  if (v3.dot(axisW, a0) < 0) axisW = v3.mul(axisW, -1);
  let front = v3.norm([axisW[0], axisW[1], 0]);
  if (car.flip) front = v3.mul(front, -1);
  const right = [front[1], -front[0], 0];
  log(`front=${front.map((v) => v.toFixed(3)).join(',')}`);

  // ---------- 2. 侧视测车长与地面 ----------
  const SW = 1500, SH = 1000;
  const sideDist = 2.1 * R;
  await setCam(page, v3.add(C, v3.mul(right, sideDist)), C);
  let sideBuf = await shot(page, SW, SH);
  let sideBox = await alphaStats(sideBuf, 200);
  for (let i = 0; i < 3 && sideBox && (sideBox.x0 <= 3 || sideBox.x1 >= SW - 4); i++) {
    await setCam(page, v3.add(C, v3.mul(right, sideDist * (1.35 + i * .15))), C);
    sideBuf = await shot(page, SW, SH);
    sideBox = await alphaStats(sideBuf, 200);
  }
  if (!sideBox) throw new Error('side render failed');
  const fov = await getFov(page);
  const wpp = (2 * sideDist * Math.tan((fov * D2R) / 2)) / SH;
  const lengthUnits = sideBox.w * wpp;
  const scale = car.length / lengthUnits;
  const sideCam = await getCam(page);
  const sDir = v3.norm(v3.sub(C, sideCam.position));
  const sRight = v3.norm(v3.cross(sDir, UP));
  const sUp = v3.norm(v3.cross(sRight, sDir));
  const groundZ = C[2] + sUp[2] * (-(sideBox.y1 - SH / 2) * wpp);
  log(`len=${lengthUnits.toFixed(2)}u scale=${scale.toFixed(4)}m/u groundZ=${groundZ.toFixed(2)}`);

  // ---------- 3. 正式俯视（车头朝上、无阴影） ----------
  const dTop = Math.max(1.55 * R, 1.35 * car.length / scale);
  await setFov(page, 32);
  await setCam(page, v3.add(C, v3.add(v3.mul(UP, dTop), v3.mul(front, -0.035 * dTop))), C);
  const topBuf = await shot(page, TW, TH);
  const top = await crop(topBuf, 0.03);
  const topStats = await alphaStats(top, 6);
  log(`top ${topStats ? `${topStats.w}x${topStats.h}` : 'empty'}`);

  // ---------- 4. 卡片 / 尾随 ----------
  await setShadow(true);
  const card = (() => {
    const az = 24 * D2R, d = 2.15 * car.length / scale;
    const camZ = C[2] + 0.62 / scale;
    const dir = v3.add(v3.mul(front, Math.cos(az)), v3.mul(right, -Math.sin(az)));
    return {
      pos: [C[0] + dir[0] * d, C[1] + dir[1] * d, camZ],
      t: [C[0], C[1], C[2] - 0.10 / scale],
    };
  })();
  await setFov(page, 30);
  await setCam(page, card.pos, card.t, 1000);
  let cardBuf = await shot(page, 1600, 1200);
  const cardBox = await alphaStats(cardBuf, 200);
  log(`card box=${cardBox ? `${cardBox.w}x${cardBox.h}` : 'empty'}`);

  await setShadow(false);
  const chase = (() => {
    const elev = 14 * D2R, d = 7.6 * Math.max(1, car.length / 4.9) / scale;
    const camZ = C[2] + d * Math.sin(elev);
    return {
      pos: [C[0] - front[0] * d * Math.cos(elev), C[1] - front[1] * d * Math.cos(elev), camZ],
      t: [C[0], C[1], C[2] - 0.05 / scale],
    };
  })();
  let chaseBuf = null;
  if (!cockpitOnly) {
    await setFov(page, 22);
    await setCam(page, chase.pos, chase.t, 1000);
    chaseBuf = await shot(page, 2400, 1800);
    const chaseBox = await alphaStats(chaseBuf, 200);
    log(`chase box=${chaseBox ? `${chaseBox.w}x${chaseBox.h}` : 'empty'}`);
  }

  // ---------- 5. 驾驶位视角 ----------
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

  const info = { C, R, front, right, scale, lengthUnits, groundZ, sideBox, st, fov, cockpit: { lonF: picked.best.lonF, eyeH: picked.best.eyeH, driverX: picked.driverX, score: picked.best.score, windClear: cockpitStatsFinal.wind.clear, dashSolid: cockpitStatsFinal.dash.solid } };
  fs.writeFileSync(path.join(TMP, `${car.id}_info.json`), JSON.stringify(info, null, 2));
  if (debug) {
    fs.writeFileSync(path.join(TMP, `${car.id}_topraw.png`), topBuf);
    fs.writeFileSync(path.join(TMP, `${car.id}_side.png`), sideBuf);
    fs.writeFileSync(path.join(TMP, `${car.id}_cardraw.png`), cardBuf);
    fs.writeFileSync(path.join(TMP, `${car.id}_chaseraw.png`), chaseBuf);
    fs.writeFileSync(path.join(TMP, `${car.id}_cockpitraw.png`), cockpitBuf);
  }
  return { id: car.id, lengthUnits, scale, groundZ, cockpit: { lonF: picked.best.lonF, eyeH: picked.best.eyeH, windClear: cockpitStatsFinal.wind.clear, dashSolid: cockpitStatsFinal.dash.solid }, ok: true };
}


const ctx = await chromium.launchPersistentContext(PROFILE, {
  headless: false,
  executablePath: CHROME,
  viewport: { width: 1280, height: 1280 },
  args: ['--no-first-run', '--no-default-browser-check', '--ignore-gpu-blocklist', '--enable-gpu-rasterization',
    '--use-angle=d3d11', '--force-gpu-mem-available-mb=8192', '--disable-backgrounding-occluded-windows',
    '--disable-renderer-backgrounding', '--window-position=-2400,-1400', '--mute-audio'],
});
await ctx.addInitScript(spoofGpu);
const report = [];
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
fs.writeFileSync(path.join(TMP, 'render_report.json'), JSON.stringify(report, null, 2));
console.log(`DONE ${report.filter((r) => r.ok).length}/${cars.length}`);
await ctx.close();





