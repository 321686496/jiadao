import fs from 'node:fs';
const html = fs.readFileSync('embed_probe.html','utf8');
for (const kw of ['osgjs','file.binz','prefetched','__NEXT_DATA__','i/models','modelData','initialState']) {
  const i = html.indexOf(kw);
  console.log(kw, i);
  if (i>=0) console.log('   ', JSON.stringify(html.slice(Math.max(0,i-80), i+160)));
}
