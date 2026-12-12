#!/usr/bin/env node
/**
 * 匿名扫描 Sketchfab 上明确可商用（CC BY 4.0 / CC0）且可下载的车模，
 * 生成候选名单 roster.json + 可读表格，供 fetch_all.mjs 批量下载。
 *
 *   node scan_sketchfab.mjs
 *   node scan_sketchfab.mjs --max 3
 */
import fs from 'node:fs';
import path from 'node:path';
import process from 'node:process';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const args = process.argv.slice(2);
const arg = (n, d = null) => {
  const i = args.indexOf(`--${n}`);
  return i >= 0 && args[i + 1] ? args[i + 1] : d;
};
const MAX_PER_SLOT = Number(arg('max', '4'));

const SLOTS = [
  { slot: 'bmw_m4',        brand: '宝马',   q: 'BMW M4',              must: /bmw/i, also: /m4/i },
  { slot: 'bmw_5',         brand: '宝马',   q: 'BMW 5 series G30',    must: /bmw/i, also: /5[\s-]?series|g30|530|540/i },
  { slot: 'audi_a8',       brand: '奥迪',   q: 'Audi A8',             must: /audi/i, also: /a8/i },
  { slot: 'audi_a6',       brand: '奥迪',   q: 'Audi A6',             must: /audi/i, also: /a6/i },
  { slot: 'vw_passat',     brand: '大众',   q: 'Volkswagen Passat B8', must: /volkswagen|vw|passat|magotan/i, also: /passat|magotan|b8/i },
  { slot: 'vw_tiguan',     brand: '大众',   q: 'Volkswagen Tiguan',   must: /volkswagen|vw|tiguan/i, also: /tiguan/i },
  { slot: 'cadillac_ct5',  brand: '凯迪拉克', q: 'Cadillac CT5',      must: /cadillac/i, also: /ct5/i },
  { slot: 'cadillac_xt5',  brand: '凯迪拉克', q: 'Cadillac XT5',      must: /cadillac/i, also: /xt5/i },
  { slot: 'merc_c',        brand: '奔驰',   q: 'Mercedes C class W205', must: /mercedes|benz/i, also: /c[\s-]?class|w205|c200|c300/i },
  { slot: 'merc_e',        brand: '奔驰',   q: 'Mercedes E class W213', must: /mercedes|benz/i, also: /e[\s-]?class|w213|e200|e300/i },
  { slot: 'porsche_911',   brand: '保时捷', q: 'Porsche 911',         must: /porsche/i, also: /911|carrera/i },
  { slot: 'porsche_macan', brand: '保时捷', q: 'Porsche Macan',       must: /porsche/i, also: /macan|cayenne/i },
  { slot: 'volvo_xc60',    brand: '沃尔沃', q: 'Volvo XC60',          must: /volvo/i, also: /xc60|xc90|s90|s60/i },
  { slot: 'toyota_camry',  brand: '丰田',   q: 'Toyota Camry',        must: /toyota/i, also: /camry|corolla|avalon/i },
  { slot: 'honda_accord',  brand: '本田',   q: 'Honda Accord',        must: /honda/i, also: /accord|civic/i },
  { slot: 'byd_han',       brand: '比亚迪', q: 'BYD Han',             must: /byd/i, also: /han|tang|song|seal/i },
  { slot: 'lexus_es',      brand: '雷克萨斯', q: 'Lexus ES',          must: /lexus/i, also: /es\b|is\b|rx\b|ls\b/i },
];

const BAD_NAME = /(wheel|rim\b|tyre|tire|logo|badge|steering wheel|engine|seat\b|mirror|door|concept|prototype|low[\s-]?poly|cartoon|stylized|lego|minecraft)/i;
const ALLOWED = new Set(['CC Attribution', 'CC0 Public Domain']);

async function getJson(url) {
  const res = await fetch(url, { headers: { Accept: 'application/json' } });
  if (!res.ok) throw new Error(`${res.status} ${url}`);
  return res.json();
}

const seen = new Set();
const out = [];

for (const s of SLOTS) {
  const url = `https://api.sketchfab.com/v3/search?type=models&downloadable=true&licenses=by&count=24&q=${encodeURIComponent(s.q)}`;
  let res;
  try {
    res = await getJson(url);
  } catch (e) {
    console.error(`[skip] ${s.slot}: ${e.message}`);
    continue;
  }
  const picked = [];
  for (const m of res.results) {
    if (seen.has(m.uid)) continue;
    const name = m.name || '';
    if (!m.isDownloadable) continue;
    if (!ALLOWED.has(m.license?.label)) continue;
    if (!s.must.test(name) || !s.also.test(name)) continue;
    if (BAD_NAME.test(name)) continue;
    const faces = m.faceCount || 0;
    if (faces < 25000 || faces > 1600000) continue;
    seen.add(m.uid);
    picked.push({
      slot: s.slot,
      brand: s.brand,
      name,
      uid: m.uid,
      author: m.user?.username ?? '',
      faces,
      license: m.license.label,
      url: `https://sketchfab.com/3d-models/${m.slug}-${m.uid}`,
      thumb: m.thumbnails?.images?.find((i) => i.width >= 720)?.url ?? m.thumbnails?.images?.at(-1)?.url ?? '',
    });
    if (picked.length >= MAX_PER_SLOT) break;
  }
  picked.sort((a, b) => b.faces - a.faces);
  out.push(...picked);
  console.log(`\n== ${s.brand} · ${s.slot} (${picked.length})`);
  for (const p of picked) console.log(`   ${p.name} | ${p.author} | ${p.faces} faces | ${p.uid}`);
}

fs.writeFileSync(path.join(__dirname, 'roster.json'), JSON.stringify(out, null, 2));
console.log(`\n共 ${out.length} 个候选，已写入 roster.json`);
