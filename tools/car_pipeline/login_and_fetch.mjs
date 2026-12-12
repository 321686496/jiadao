#!/usr/bin/env node
/**
 * 一键登录 + 批量下载可商用车模。
 *   node login_and_fetch.mjs [--only id1,id2]
 *
 * 登录检测不依赖 api/v3/me（该接口不接受会话 cookie），
 * 而是打开 /settings/password 判断是否被重定向到 /login。
 */
import { chromium } from 'playwright-core';
import fs from 'node:fs';
import path from 'node:path';
import process from 'node:process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '..', '..');
const modelsDir = path.join(repoRoot, 'app', 'assets', 'models', 'source', 'sketchfab');
const profileDir = path.join(__dirname, '.chrome-profile');
const reportFile = path.join(__dirname, 'download_report.json');

const args = process.argv.slice(2);
const arg = (n, d = null) => { const i = args.indexOf(`--${n}`); return i >= 0 && args[i + 1] ? args[i + 1] : d; };
const only = (arg('only') || '').split(',').map((s) => s.trim()).filter(Boolean);
const cars = JSON.parse(fs.readFileSync(path.join(__dirname, 'selection.json'), 'utf8')).filter((c) => !only.length || only.includes(c.id));

const ALLOWED = new Set(['CC Attribution', 'CC0 Public Domain']);
const chromePath = process.env.CHROME_PATH ?? ['C:/Program Files/Google/Chrome/Application/chrome.exe', 'C:/Program Files (x86)/Google/Chrome/Application/chrome.exe'].find((p) => fs.existsSync(p));
if (!chromePath) throw new Error('找不到 Chrome');

const report = { status: 'launching', startedAt: new Date().toISOString(), items: [] };
const save = () => fs.writeFileSync(reportFile, JSON.stringify(report, null, 2));
fs.mkdirSync(modelsDir, { recursive: true });
fs.mkdirSync(profileDir, { recursive: true });
save();

const ctx = await chromium.launchPersistentContext(profileDir, {
  executablePath: chromePath,
  headless: false,
  args: ['--no-sandbox', '--no-first-run', '--disable-blink-features=AutomationControlled', '--start-maximized'],
  viewport: null,
});
const page = ctx.pages()[0] ?? (await ctx.newPage());
await page.goto('https://sketchfab.com/login', { waitUntil: 'domcontentloaded', timeout: 60000 }).catch(() => {});
report.status = 'waiting_login';
save();
console.log('WAITING_FOR_LOGIN');

async function checkLoggedIn() {
  try {
    await page.goto('https://sketchfab.com/settings/password', { waitUntil: 'domcontentloaded', timeout: 45000 });
    await page.waitForTimeout(2500);
    return !page.url().includes('/login');
  } catch {
    return false;
  }
}

let logged = false;
const deadline = Date.now() + 40 * 60 * 1000;
while (Date.now() < deadline) {
  if (await checkLoggedIn()) { logged = true; break; }
  await page.waitForTimeout(4000);
}
if (!logged) {
  report.status = 'login_timeout';
  save();
  await ctx.close();
  console.error('LOGIN_TIMEOUT');
  process.exit(1);
}
console.log('LOGGED_IN');
report.status = 'logged_in';
save();

async function readToken() {
  try {
    await page.goto('https://sketchfab.com/settings/password', { waitUntil: 'domcontentloaded', timeout: 45000 });
    await page.waitForTimeout(4000);
    const vals = await page.evaluate(() =>
      Array.from(document.querySelectorAll('input,textarea,code,pre'))
        .map((e) => (e.value ?? e.textContent) || '')
        .concat([document.body.innerText]),
    );
    for (const v of vals) {
      const m = String(v).match(/\b[A-Za-z0-9]{40}\b/);
      if (m) return m[0];
    }
  } catch {}
  return null;
}
const token = await readToken();
console.log('TOKEN', token ? 'found' : 'not-found');

async function apiJson(pathname) {
  if (token) {
    const r = await ctx.request.get(`https://api.sketchfab.com${pathname}`, { timeout: 120000, headers: { Authorization: `Token ${token}` } });
    if (r.ok()) return r.json();
    throw new Error(`api ${r.status()}`);
  }
  const res = await page.evaluate(async (p) => {
    const csrf = (document.cookie.match(/sb_csrftoken=([^;]+)/) || [])[1] || '';
    const r = await fetch(`https://api.sketchfab.com${p}`, { credentials: 'include', headers: { 'X-CSRFToken': csrf, Accept: 'application/json' } });
    return { status: r.status, text: await r.text() };
  }, pathname);
  if (res.status !== 200) throw new Error(`api ${res.status}`);
  return JSON.parse(res.text);
}

for (const car of cars) {
  const item = { id: car.id, uid: car.uid, status: 'pending' };
  report.items.push(item);
  try {
    const meta = await apiJson(`/v3/models/${car.uid}`);
    Object.assign(item, { name: meta.name, author: meta.user?.displayName ?? '', license: meta.license?.label, faces: meta.faceCount, source: meta.viewerUrl });
    if (!ALLOWED.has(item.license)) throw new Error(`许可不可商用：${item.license}`);
    if (!meta.isDownloadable) throw new Error('未开放下载');
    const info = await apiJson(`/v3/models/${car.uid}/download`);
    const glb = info.glb ?? info.gltf;
    if (!glb?.url) throw new Error('无 GLB 链接');
    const dest = path.join(modelsDir, `${car.id}.glb`);
    const dl = await ctx.request.get(glb.url, { timeout: 900000 });
    if (!dl.ok()) throw new Error(`下载失败 ${dl.status()}`);
    fs.writeFileSync(dest, await dl.body());
    Object.assign(item, { status: 'ok', file: path.relative(repoRoot, dest).replaceAll('\\', '/'), bytes: fs.statSync(dest).size });
    console.log(`OK ${car.id} ${item.name} ${(item.bytes / 1048576).toFixed(1)}MB`);
  } catch (e) {
    item.status = 'failed';
    item.error = String(e.message ?? e);
    console.error(`FAIL ${car.id}: ${item.error}`);
  }
  save();
}
report.status = 'done';
report.finishedAt = new Date().toISOString();
save();
console.log(`DOWNLOAD_DONE ${report.items.filter((i) => i.status === 'ok').length}/${cars.length}`);
await ctx.close();
