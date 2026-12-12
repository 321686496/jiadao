const terms=['driving school','driving test course','driving training ground','test track','driving simulator environment','parking lot','car park','parking garage','city road environment','suburban street','modular road','industrial parking','training ground'];
const seen=new Map();
for(const term of terms){
  const u=`https://sketchfab.com/i/search?type=models&q=${encodeURIComponent(term)}&downloadable=true&max_face_count=900000&sort_by=-likeCount&count=24`;
  try{const j=await (await fetch(u,{headers:{accept:'application/json',referer:'https://sketchfab.com/search'}})).json();for(const r of j.results||[])if(!seen.has(r.uid))seen.set(r.uid,{...r,term});}catch(e){console.log('fail',term,e.message);}
}
console.log('candidates',seen.size);
const arr=[...seen.values()];const out=[];let idx=0;
async function worker(){while(idx<arr.length){const r=arr[idx++];try{const m=await (await fetch(`https://sketchfab.com/i/models/${r.uid}`,{headers:{accept:'application/json',referer:`https://sketchfab.com/models/${r.uid}`}})).json();if(['CC Attribution','CC0 Public Domain'].includes(m.license?.label)&&m.downloadType==='free'){out.push({term:r.term,name:m.name,uid:m.uid,faces:m.faceCount,author:m.user?.displayName,license:m.license?.label,url:m.viewerUrl,thumb:m.thumbnails?.images?.at(-1)?.url});}}catch(e){}}}
await Promise.all(Array.from({length:6},worker));out.sort((a,b)=>a.faces-b.faces);
for(const x of out)console.log(`${x.faces.toString().padStart(7)} | ${x.license.padEnd(18)} | ${x.uid} | ${x.name} | ${x.author} | ${x.term}`);
const fs=await import('node:fs');fs.writeFileSync('tools/car_pipeline/_scene_candidates.json',JSON.stringify(out,null,2));
