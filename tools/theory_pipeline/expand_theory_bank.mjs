import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { km1Extra } from './content_km1.mjs';
import { km4Extra } from './content_km4.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const dataDir = path.resolve(here, '../../app/assets/data');
const chapterFiles = {
  'km1-c1': 'chapters_km1_c1.json',
  'km1-c2': 'chapters_km1_c2.json',
  'km1-c3': 'chapters_km1_c3.json',
  'km1-c4': 'chapters_km1_c4.json',
  'km1-c5': 'chapters_km1_c5.json',
  'km4-c1': 'chapters_km4_c1.json',
  'km4-c2': 'chapters_km4_c2.json',
  'km4-c3': 'chapters_km4_c3.json',
  'km4-c4': 'chapters_km4_c4.json',
};

function materialize(desc, chapter, serial, ordinal) {
  let type;
  let options;
  let answer;
  if (desc.kind === 'judge') {
    type = 'judge';
    options = ['正确', '错误'];
    answer = [desc.truth ? 0 : 1];
  } else if (desc.kind === 'multiple') {
    type = 'multiple';
    options = [...desc.correct, ...desc.wrong];
    answer = desc.correct.map((_, i) => i);
  } else {
    type = 'single';
    options = [...desc.wrong];
    const pivot = ordinal % options.length;
    options.splice(pivot, 0, desc.correct);
    answer = [pivot];
  }

  let kp = chapter.knowledgePoints.find((item) => item.title === desc.kp);
  if (!kp) {
    const index = chapter.knowledgePoints.length + 1;
    kp = {
      id: `${chapter.id}-kp${String(index).padStart(2, '0')}`,
      title: desc.kp,
    };
    chapter.knowledgePoints.push(kp);
  }

  const subject = chapter.id.startsWith('km4') ? 4 : 1;
  return {
    id: `km${subject}-${String(serial).padStart(4, '0')}`,
    type,
    stem: desc.stem,
    options,
    answer,
    explain: desc.explain,
    citation: desc.citation,
    tags: [desc.kp],
    knowledgePointId: kp.id,
    knowledgePoint: desc.kp,
    difficulty: desc.difficulty,
    sourceType: 'original',
    reviewStatus: 'published',
    media: null,
  };
}

const docs = new Map();
function load(chapterId) {
  if (docs.has(chapterId)) return docs.get(chapterId);
  const file = chapterFiles[chapterId];
  const full = path.join(dataDir, file);
  const doc = JSON.parse(fs.readFileSync(full, 'utf8'));
  docs.set(chapterId, doc);
  return doc;
}

let km1Serial = 321;
let km4Serial = 221;
for (const [chapterId, items] of Object.entries(km1Extra)) {
  if (items.length !== 36) throw new Error(`${chapterId} 应有 36 道新增题，实际 ${items.length}`);
}
for (const [chapterId, items] of Object.entries(km4Extra)) {
  if (items.length !== 45) throw new Error(`${chapterId} 应有 45 道新增题，实际 ${items.length}`);
}
for (const [chapterId, items] of Object.entries(km1Extra)) {
  const doc = load(chapterId);
  items.forEach((item, index) => {
    doc.chapter.questions.push(materialize(item, doc.chapter, km1Serial++, index));
  });
}
for (const [chapterId, items] of Object.entries(km4Extra)) {
  const doc = load(chapterId);
  items.forEach((item, index) => {
    doc.chapter.questions.push(materialize(item, doc.chapter, km4Serial++, index));
  });
}

const ids = new Set();
const stems = new Set();
for (const [chapterId, doc] of docs) {
  for (const q of doc.chapter.questions) {
    if (ids.has(q.id)) throw new Error(`重复 ID ${q.id}`);
    if (stems.has(q.stem)) throw new Error(`重复题干 ${q.stem}`);
    ids.add(q.id);
    stems.add(q.stem);
  }
  fs.writeFileSync(
    path.join(dataDir, chapterFiles[chapterId]),
    `${JSON.stringify(doc, null, 2)}\n`,
    'utf8',
  );
}

console.log(`expanded theory bank to ${ids.size} unique questions`);
