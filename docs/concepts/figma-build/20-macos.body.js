const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
THEME='night';
const sec=await section('macOS · Command center',0,1240,1672,1200,'macOS 26  ·  Command center','Night Shift  ·  4 columns: Division Rail, Lineup, The Wire & Standby, Ops Chat & Audit  ·  Inter for SF Pro, JetBrains Mono for SF Mono');
const w=commandCenter(sec,80,160,'mac');
await w.screenshot({scale:0.6});
return {section:sec.id, window:w.id};
