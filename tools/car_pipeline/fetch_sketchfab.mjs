#!/usr/bin/env node
/**
 * 从 Sketchfab 下载明确可商用的车模（CC BY / CC0）。
 *
 * 用法（PowerShell）：
 *   $env:SKETCHFAB_API_TOKEN = "你的 token"
 *   node tools/car_pipeline/fetch_sketchfab.mjs --uid a69e... --id cadillac_ct5
 *   node tools/car_pipeline/fetch_sketchfab.mjs --uids a69e...,44f9...,41af... # 批量
 *
 * Token 获取：Sketchfab → Settings → Password & API → API token。
 * 该脚本只接受 CC BY 4.0 / CC0 许可，遇到 NC/ND 会直接拒绝，避免误用。
 */
import fs from 'node:fs';
import path from 'node:path';
import process from 'node:process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(__dirname, '..', '..');
const modelsDir = path.join(repoRoot, 'app', 'assets', 'models', 'source', 'sketchfab');
const token = process.env.SKETCHFAB_API_TOKEN?.trim();

const args = process.argv.slice(2);
function arg(name, fallback = null) {
  const i = args.indexOf(`--${name}`);
  return i >= 0 && args[i + 1] ? args[i + 1] : fallback;
}

if (!token) {
  console.error('缺少 SKETCHFAB_API_TOKEN。请先在 Sketchfab 设置里生成 API token。');
  process.exit(1);
}

const ALLOWED = new Set(['CC Attribution', 'CC0 Public Domain']);
const queue = [];
const single = arg('uid');
if (single) queue.push({ uid: single, id: arg('id', single.slice(0, 8)) });
const batch = arg('uids');
if (batch) {
  for (const [index, uid] of batch.split(',').map((s) => s.trim()).filter(Boolean).entries()) {
    queue.push({ uid, id: arg(`id${index + 1}`, uid.slice(0, 8)) });
  }
}
if (queue.length === 0) {
  console.error('用法: node fetch_sketchfab.mjs --uid <uid> --id <carId>');
  process.exit(1);
}

async function api(url) {
  const res = await fetch(url, {
    headers: { Authorization: `Token ${token}`, Accept: 'application/json' },
  });
  if (!res.ok) throw new Error(`${res.status} ${res.statusText} ${url}`);
  return res.json();
}

async function download(url, dest) {
  const res = await fetch(url, { headers: { Authorization: `Token ${token}` } });
  if (!res.ok) throw new Error(`download ${res.status} ${res.statusText}`);
  const total = Number(res.headers.get('content-length') || 0);
  const file = fs.createWriteStream(dest);
  let received = 0;
  for await (const chunk of res.body) {
    received += chunk.length;
    file.write(chunk);
  }
  await new Promise((resolve, reject) => file.end((err) => (err ? reject(err) : resolve())));
  return { bytes: received, total };
}

fs.mkdirSync(modelsDir, { recursive: true });
const manifest = [];

for (const { uid, id } of queue) {
  const meta = await api(`https://api.sketchfab.com/v3/models/${uid}`);
  const license = meta.license?.label ?? '';
  console.log(`[${id}] ${meta.name} — ${meta.user.displayName} — ${license}`);
  if (!ALLOWED.has(license)) {
    throw new Error(`拒绝下载：${id} 的许可为 "${license}"，不可商用。`);
  }
  if (!meta.isDownloadable) throw new Error(`拒绝下载：${id} 未开放下载。`);

  const info = await api(`https://api.sketchfab.com/v3/models/${uid}/download`);
  const glb = info.glb ?? info.gltf;
  if (!glb?.url) throw new Error(`Sketchfab 未返回 GLB 链接：${id}`);
  const dest = path.join(modelsDir, `${id}.glb`);
  const { bytes } = await download(glb.url, dest);
  console.log(`  已保存 ${path.relative(repoRoot, dest)} (${(bytes / 1048576).toFixed(1)} MB)`);

  manifest.push({
    id,
    uid,
    name: meta.name,
    author: meta.user.displayName,
    license,
    licenseUrl: meta.license?.uri ?? 'https://creativecommons.org/licenses/by/4.0/',
    source: meta.viewerUrl,
    faces: meta.faceCount,
    vertices: meta.vertexCount,
    file: path.relative(repoRoot, dest).replaceAll('\\', '/'),
  });
}

const out = path.join(modelsDir, 'manifest.json');
const existing = fs.existsSync(out) ? JSON.parse(fs.readFileSync(out, 'utf8')) : [];
const merged = [...existing.filter((e) => !manifest.some((m) => m.id === e.id)), ...manifest];
fs.writeFileSync(out, JSON.stringify(merged, null, 2));
console.log(`\n清单已更新: ${path.relative(repoRoot, out)}`);
console.log('下一步: 把 GLB 用 renderAssets.mjs 渲染为 chase/top/cockpit/card，并登记到 car_catalog.dart。');