// Moves the Gemini renders from Cover to Renders, deletes rejected takes, crops Android, lays out with captions.
// Generated nodes (Nov 30): 8:2 Mac v1 (Dell logo, reject), 8:3 iOS cab, 8:4 Windows office, 8:5 Android v1 ("JOB #1488", reject), 8:6 Android v2, 8:7 Mac v2. 1:3 = first cab test (already on Renders).
const rp=figma.root.children.find(p=>p.name==='Renders');
for (const id of ['8:2','8:5']){ const n=await figma.getNodeByIdAsync(id); if(n) n.remove(); }
await figma.setCurrentPageAsync(rp);
THEME='night';
const takes=[['8:3','iOS · gloved hand in the cab at 4 am',848,1264],['8:7','macOS · dispatcher desk, 4:30 am',1264,848],['8:4','Windows · field office trailer, midday',1264,848],['8:6','Android · lease road at dusk (cropped below the hood badge)',848,1020],['1:3','First test · cab at 4 am',1264,848]];
const sec=await section('Gemini concept renders',0,0,3000,2200,'Concept renders  ·  Gemini 3.1 Flash Image','Mood references, not specs: screens are generated, so the real UI lives on the Concepts page  ·  saved to serviceroad-ios/docs/concepts/renders');
let x=80,y=160,rowH=0; const out=[];
for (const [id,cap,w,h] of takes){ const n=await figma.getNodeByIdAsync(id); if(!n) { out.push(id+' missing'); continue; }
 const s=h>w?0.62:0.62; const box=FR(sec,Math.round(w*s),Math.round(h*s),{r:12,x,y,name:'render/'+cap}); sec.appendChild(box); box.x=x; box.y=y;
 box.appendChild(n); n.x=0; n.y=0; n.rescale(s);
 T(sec,cap,{f:'Inter',s:16,w:'Semibold',c:'#F2EEE8',x,y:y+box.height+14});
 rowH=Math.max(rowH,box.height+60); x+=box.width+48; if(x>2400){ x=80; y+=rowH+40; rowH=0; } out.push(id); }
await sec.screenshot({scale:0.3});
return {sec:sec.id,out};
