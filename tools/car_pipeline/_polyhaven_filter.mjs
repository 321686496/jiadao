const j=await (await fetch('https://api.polyhaven.com/assets?t=hdris')).json();
const rows=Object.entries(j).map(([id,a])=>({id,name:a.name,tags:a.tags||[],categories:a.categories||[],authors:a.authors,download_count:a.download_count}));
const terms=['parking','garage','road','street','driving','city','lot','asphalt','highway','industrial','courtyard'];
const hits=rows.filter(r=>terms.some(t=>((r.name+' '+r.tags.join(' ')+' '+r.categories.join(' ')).toLowerCase().includes(t))));
hits.sort((a,b)=>(b.download_count||0)-(a.download_count||0));
for(const r of hits.slice(0,60))console.log(r.id,'|',r.name,'| downloads',r.download_count,'| tags',r.tags.slice(0,8).join(','));
