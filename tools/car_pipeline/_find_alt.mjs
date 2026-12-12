const terms=['BMW 5 series G30','BMW 530Li','BMW 530','Mercedes E class W213','Mercedes E300','Mercedes Benz E class','Volkswagen Tiguan L','VW Tiguan 2022'];
const seen=new Map();
for(const term of terms){
  for(let page=0;page<2;page++){
    const u=`https://sketchfab.com/i/search?type=models&q=${encodeURIComponent(term)}&downloadable=true&max_face_count=900000&sort_by=-likeCount&count=24${page?'&cursor='+encodeURIComponent('bz01'):''}`;
    let j; try{j=await (await fetch(u,{headers:{accept:'application/json',referer:'https://sketchfab.com/search'}})).json();}catch(e){console.log('search fail',term,e.message);break;}
    for(const r of j.results||[]){ if(!seen.has(r.uid)) seen.set(r.uid,{...r,term}); }
    if(!j.cursors?.next) break;
  }
}
console.log('candidates',seen.size);
const arr=[...seen.values()];
const out=[];
let idx=0;
async function worker(){
  while(idx<arr.length){ const r=arr[idx++]; try{
    const m=await (await fetch(`https://sketchfab.com/i/models/${r.uid}`,{headers:{accept:'application/json',referer:`https://sketchfab.com/models/${r.uid}`}})).json();
    if(m.faceCount<=900000 && m.license?.label==='CC Attribution' && m.downloadType==='free') out.push({term:r.term,name:m.name,uid:m.uid,faces:m.faceCount,author:m.user?.displayName,url:m.viewerUrl,thumb:m.thumbnails?.images?.at(-1)?.url});
  }catch(e){} }
}
await Promise.all(Array.from({length:6},worker));
out.sort((a,b)=>a.faces-b.faces);
for(const x of out) console.log(`${x.faces.toString().padStart(7)} | ${x.uid} | ${x.name} | ${x.author} | ${x.term}`);
const fs=await import('node:fs'); fs.writeFileSync('tools/car_pipeline/_alt_candidates.json',JSON.stringify(out,null,2));
