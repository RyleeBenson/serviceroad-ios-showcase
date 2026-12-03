(async()=>{ const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
const sec=page.children.find(n=>n.type==='SECTION'&&n.name==='Direction · Light gold');
const a=sec.findOne(x=>x.name==='iOS / Crew day · Light gold'), b=sec.findOne(x=>x.name==='iOS / Job · History and branches');
figma.viewport.scrollAndZoomIntoView([a,b]); figma.currentPage.selection=[]; })().then(()=>figma.closePlugin()).catch(e=>figma.closePlugin('ERROR '+e.message));
