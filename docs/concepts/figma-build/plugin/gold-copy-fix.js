(async()=>{ const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
const sub={ 'iOS · Crew app':'Light gold  ·  Inter for SF Pro, JetBrains Mono for SF Mono, Barlow Condensed for SF Compressed numerals  ·  Northbound Field Services sample data',
 'macOS · Command center':'Light gold  ·  4 columns: Division Rail, Lineup, The Wire & Standby, Ops Chat & Audit  ·  Inter for SF Pro, JetBrains Mono for SF Mono',
 'Windows · Command center':'Light gold for a bright field office  ·  Mica title bar, Fluent nav, 4 px radii  ·  Inter stands in for Segoe UI Variable',
 'Android · Material 3':'Light gold  ·  Roboto, pill buttons, tonal containers, navigation bar with pill indicator' };
let n=0;
for(const [sec,txt] of Object.entries(sub)){ const s=page.findOne(x=>x.type==='SECTION'&&x.name===sec); if(!s) continue; const t=s.children.find(x=>x.type==='TEXT'&&x.fontName&&x.fontName.family==='JetBrains Mono'); if(t){ await figma.loadFontAsync(t.fontName); t.characters=txt; n++; } }
for(const t of page.findAll(x=>x.type==='TEXT'&&/Copper is the clock/.test(x.characters))){ await figma.loadFontAsync(t.fontName); t.characters=t.characters.replace('Copper is the clock','Gold is the clock'); n++; }
for(const f of page.findAll(x=>x.type==='FRAME'&&/· Night Shift$|· Paper$|· Night$/.test(x.name))){ f.name=f.name.replace(/· (Night Shift|Paper|Night)$/,'· Light gold'); n++; }
const t=page.findOne(x=>x.name==='macOS · Command center'); figma.viewport.scrollAndZoomIntoView([t]); figma.currentPage.selection=[]; return n; })().then(n=>figma.closePlugin('updated '+n)).catch(e=>figma.closePlugin('ERROR '+e.message));
