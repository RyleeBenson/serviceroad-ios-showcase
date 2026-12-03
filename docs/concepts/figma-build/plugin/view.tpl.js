(async()=>{ const page=figma.root.children.find(p=>p.name==='__PAGE__'); await figma.setCurrentPageAsync(page);
const t=page.findOne(x=>x.name==='__NAME__'); if(t) figma.viewport.scrollAndZoomIntoView([t]); figma.currentPage.selection=[]; })().then(()=>figma.closePlugin()).catch(e=>figma.closePlugin('ERROR '+e.message));
