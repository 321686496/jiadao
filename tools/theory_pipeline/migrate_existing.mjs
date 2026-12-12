import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const dataDir = path.resolve(here, '../../app/assets/data');
const files = [
  'chapters_km1_c1.json',
  'chapters_km1_c2.json',
  'chapters_km1_c3.json',
  'chapters_km1_c4.json',
  'chapters_km1_c5.json',
  'chapters_km4_c1.json',
  'chapters_km4_c2.json',
  'chapters_km4_c3.json',
  'chapters_km4_c4.json',
];

const safetyOperation = 'GA/T 1773.1—2021《机动车驾驶人安全文明操作规范 第1部分：通用要求》';

function citationFor(chapterId, q) {
  const text = `${q.stem} ${(q.tags || []).join(' ')}`;
  if (/记分|分值|周期|满分学习/.test(text)) {
    return '《道路交通安全违法行为记分管理办法》（公安部令第163号）';
  }
  if (/驾驶证|准驾|实习期|换证|审验|申请|注销/.test(text)) {
    return '《机动车驾驶证申领和使用规定》（公安部令第162号）';
  }
  if (/高速/.test(text)) {
    return '《中华人民共和国道路交通安全法实施条例》第七十八条、第八十条';
  }
  if (/事故|碰撞|逃逸|保险|责任/.test(text)) {
    return '《中华人民共和国道路交通安全法》第七十条、第七十六条';
  }
  if (/故障|抛锚|警告标志|危险报警闪光灯/.test(text)) {
    return '《中华人民共和国道路交通安全法》第五十二条';
  }
  if (/雨天|冰雪|雾|风|湿滑|积水|恶劣/.test(text)) {
    return '《中华人民共和国道路交通安全法实施条例》第四十六条';
  }
  if (/灯光|远光|近光|示廓|雾灯|转向灯/.test(text)) {
    return '《中华人民共和国道路交通安全法实施条例》第四十八条、第五十八条';
  }
  if (/标志|标线|信号灯|交通信号/.test(text)) {
    return 'GB 5768—2022《道路交通标志和标线》';
  }
  if (/轮胎|制动|转向|仪表|灯光装置|车辆安全/.test(text)) {
    return 'GB 7258—2017《机动车运行安全技术条件》';
  }
  if (chapterId.startsWith('km1-c1')) {
    return '《中华人民共和国道路交通安全法》及其实施条例';
  }
  if (chapterId.startsWith('km1-c3') || chapterId.startsWith('km4-c1')) {
    return '《中华人民共和国道路交通安全法》第二十二条';
  }
  if (chapterId.startsWith('km4-c2')) {
    return '《中华人民共和国道路交通安全法实施条例》第四十六条';
  }
  if (chapterId.startsWith('km4-c3')) {
    return safetyOperation;
  }
  if (chapterId.startsWith('km4-c4')) {
    return '《中华人民共和国道路交通安全法》第七十条';
  }
  if (chapterId.startsWith('km1-c5')) {
    return 'GB 7258—2017《机动车运行安全技术条件》';
  }
  return safetyOperation;
}

function difficultyFor(q) {
  if (q.type === 'multiple') return 3;
  if ((q.explain || '').length > 70 || q.stem.length > 45) return 3;
  if (q.type === 'judge' || q.stem.length < 22) return 1;
  return 2;
}

const seenIds = new Set();
let migrated = 0;

for (const file of files) {
  const fullPath = path.join(dataDir, file);
  const doc = JSON.parse(fs.readFileSync(fullPath, 'utf8'));
  const chapter = doc.chapter;
  const tagIds = new Map();
  for (const q of chapter.questions) {
    const tag = q.tags?.[0] || '综合知识';
    if (!tagIds.has(tag)) tagIds.set(tag, tagIds.size + 1);
  }
  chapter.knowledgePoints = [...tagIds.entries()].map(([title, index]) => ({
    id: `${chapter.id}-kp${String(index).padStart(2, '0')}`,
    title,
  }));

  for (const q of chapter.questions) {
    if (seenIds.has(q.id)) throw new Error(`重复题目 ID: ${q.id}`);
    seenIds.add(q.id);
    const tag = q.tags?.[0] || '综合知识';
    const kpIndex = tagIds.get(tag);
    q.citation = q.citation || q.law || citationFor(chapter.id, q);
    q.knowledgePointId = q.knowledgePointId || `${chapter.id}-kp${String(kpIndex).padStart(2, '0')}`;
    q.knowledgePoint = q.knowledgePoint || tag;
    q.difficulty = q.difficulty || difficultyFor(q);
    q.sourceType = q.sourceType || 'original';
    q.reviewStatus = q.reviewStatus || 'published';
    q.media = q.media ?? null;
    delete q.law;
    migrated += 1;
  }
  fs.writeFileSync(fullPath, `${JSON.stringify(doc, null, 2)}\n`, 'utf8');
}

console.log(`migrated ${migrated} questions across ${files.length} chapter files`);
