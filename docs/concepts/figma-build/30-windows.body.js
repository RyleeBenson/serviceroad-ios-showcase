const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
THEME='paper';
const sec=await section('Windows · Command center',1800,1240,1600,1120,'Windows 11  ·  Command center','Paper mode for a bright field office  ·  Mica title bar, Fluent nav pill, 4 px radii  ·  Inter stands in for Segoe UI Variable');
const w=commandCenter(sec,80,160,'win');
await w.screenshot({scale:0.6});
return {section:sec.id, window:w.id};
