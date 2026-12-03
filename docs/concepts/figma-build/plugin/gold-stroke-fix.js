(async()=>{ const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
const sec=page.children.find(n=>n.type==='SECTION'&&n.name==='Direction · Light gold'); let n=0;
for (const w of sec.findAll(x=>x.type==='FRAME'&&/Command center · Light gold/.test(x.name))){
 for (const d of w.findAll(x=>x.type==='FRAME'&&(x.name.startsWith('division/')||x.name.startsWith('nav/')))){ if(!d.fills.length){ d.strokes=[]; n++; } } }
figma.currentPage.selection=[]; return n; })().then(n=>figma.closePlugin('cleared '+n)).catch(e=>figma.closePlugin('ERROR '+e.message));
