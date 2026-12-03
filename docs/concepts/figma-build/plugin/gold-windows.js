function createAutoLayout(dir,props){ if(typeof dir==='object'&&dir){props=dir;dir='HORIZONTAL';} const f=figma.createFrame(); f.layoutMode=dir||'HORIZONTAL'; f.primaryAxisSizingMode='AUTO'; f.counterAxisSizingMode='AUTO'; f.fills=[]; f.clipsContent=false; if(props) for(const k in props) f[k]=props[k]; return f; }
(async()=>{
// Shared helpers for use_figma (Figma Plugin API). Proven on the iOS section of "Service Road app concepts".
// Inter stands in for SF Pro / Segoe (Figma cannot render Apple or Microsoft system fonts), JetBrains Mono for SF Mono,
// Barlow Condensed for SF Compressed numerals, Roboto for Android. Translucent fills are unbound hex because Figma drops
// paint opacity on variable-bound paints. Starter plan: 1 variable mode, so Night/Paper are night/* and paper/* variables.
const V={}; for (const v of await figma.variables.getLocalVariablesAsync('COLOR')) V[v.name]=v;
let THEME='night';
const hex=h=>({r:parseInt(h.slice(1,3),16)/255,g:parseInt(h.slice(3,5),16)/255,b:parseInt(h.slice(5,7),16)/255});
const COLHEX={gold:{text:'#16140F',muted:'#6B655B',accent:'#8C6A35',canvas:'#F7F4EE',surface:'#FFFFFF',well:'#EFEAE0',border:'#1A1712',gold:'#C9A86A'},night:{text:'#F2EEE8',muted:'#A29D95',accent:'#C87533',canvas:'#0F131A',surface:'#181E29',well:'#0B0E14',border:'#FFFFFF'},paper:{text:'#111111',muted:'#52525B',accent:'#9E551E',canvas:'#F4F1EA',surface:'#FFFFFF',well:'#E8E3D9',border:'#18181B'}};
const SIG={gold:{active:'#2F8F63',scheduled:'#3A6EA5',urgent:'#B8452F',standby:'#B7791F'}}; const ch=c=>(COLHEX[THEME][c])||((SIG[THEME]||{active:'#10B981',scheduled:'#3B82F6',urgent:'#D93829',standby:'#D97706'})[c])||c;
const BO=()=>THEME==='night'?0.08:(THEME==='gold'?0.10:0.14);
const paint=(c,o)=>{ if(THEME==='gold'&&o==null) return {type:'SOLID',color:hex(ch(c))}; if(o!=null) return {type:'SOLID',color:hex(ch(c)),opacity:o}; const v=V[THEME+'/'+c]||V['signal/'+c]; if(v) return figma.variables.setBoundVariableForPaint({type:'SOLID',color:{r:0,g:0,b:0}},'color',v); return {type:'SOLID',color:hex(c)};};
const WM={'Regular':'Regular','Medium':'Medium','Semibold':'Semi Bold','Bold':'Bold','Heavy':'Extra Bold'};
const RM={'Regular':'Regular','Medium':'Medium','Semibold':'SemiBold','Bold':'Bold','Heavy':'ExtraBold'};
for (const s of Object.values(WM)) await figma.loadFontAsync({family:'Inter',style:s});
for (const s of ['SemiBold','Bold']) await figma.loadFontAsync({family:'Barlow Condensed',style:s});
for (const s of ['Regular','Medium','Bold']) await figma.loadFontAsync({family:'JetBrains Mono',style:s});
for (const s of Object.values(RM)) await figma.loadFontAsync({family:'Roboto',style:s});
const M='JetBrains Mono', D='Barlow Condensed'; let UI='Inter';
const T=(par,str,o={})=>{const t=figma.createText(); const fam=o.f||UI; const w=o.w||'Regular'; t.fontName={family:fam,style:fam==='Inter'?(WM[w]||w):fam==='Roboto'?(RM[w]||w):w}; t.characters=String(str); t.fontSize=o.s||15; t.fills=[paint(o.c||'text',o.o)]; if(o.ls!=null)t.letterSpacing={unit:'PERCENT',value:o.ls}; if(o.lh)t.lineHeight={unit:'PIXELS',value:o.lh}; if(o.align)t.textAlignHorizontal=o.align; if(par)par.appendChild(t); if(o.width){t.textAutoResize='HEIGHT'; t.resize(o.width,t.height);} if(o.fill){t.textAutoResize='HEIGHT'; t.layoutSizingHorizontal='FILL';} if(o.grow){t.layoutGrow=1; t.textAutoResize='HEIGHT';} if(o.trunc){t.textTruncation='ENDING'; t.maxLines=1;} if(o.name)t.name=o.name; if(o.x!=null){t.x=o.x;t.y=o.y;} return t;};
const AL=(par,dir,o={})=>{const f=createAutoLayout(dir||'HORIZONTAL'); f.fills=o.bg?[paint(o.bg,o.bgo)]:[]; if(o.stroke){f.strokes=[paint(o.stroke,o.stroke==='border'?BO():o.so)];f.strokeWeight=o.sw||1;f.strokeAlign='INSIDE';} if(o.r!=null)f.cornerRadius=o.r; const p=o.p==null?0:o.p; const [pt,pr,pb,pl]=Array.isArray(p)?(p.length===2?[p[0],p[1],p[0],p[1]]:p):[p,p,p,p]; f.paddingTop=pt;f.paddingRight=pr;f.paddingBottom=pb;f.paddingLeft=pl; f.itemSpacing=o.gap||0; if(o.align)f.counterAxisAlignItems=o.align; if(o.just)f.primaryAxisAlignItems=o.just; if(o.name)f.name=o.name; if(par)par.appendChild(f); if(typeof o.w==='number'){f.resize(o.w,Math.max(f.height,1)); f.layoutSizingHorizontal='FIXED'; if(o.h==null) f.layoutSizingVertical='HUG';} if(typeof o.h==='number'){f.resize(f.width,o.h); f.layoutSizingVertical='FIXED'; if(o.w==null) f.layoutSizingHorizontal='HUG';} if(o.w==='fill') f.layoutSizingHorizontal='FILL'; if(o.h==='fill') f.layoutSizingVertical='FILL'; if(o.grow) f.layoutGrow=1; if(o.clip)f.clipsContent=true; if(o.x!=null){f.x=o.x;f.y=o.y;} if(o.fx) f.effects=o.fx; return f;};
const side=(f,which,c='border',o)=>{f.strokes=[paint(c,o==null?BO():o)]; f.strokeAlign='INSIDE'; f.strokeTopWeight=which==='t'?1:0; f.strokeBottomWeight=which==='b'?1:0; f.strokeLeftWeight=which==='l'?1:0; f.strokeRightWeight=which==='r'?1:0; return f;};
const FR=(par,w,h,o={})=>{const f=figma.createFrame(); f.resize(w,h); f.fills=o.bg?[paint(o.bg,o.bgo)]:[]; if(o.r!=null)f.cornerRadius=o.r; f.clipsContent=o.clip!==false; if(o.name)f.name=o.name; if(par)par.appendChild(f); if(o.x!=null){f.x=o.x;f.y=o.y;} if(o.fill) f.layoutSizingHorizontal='FILL'; return f;};
const R=(par,w,h,o={})=>{const r=figma.createRectangle(); r.resize(w,h); r.fills=o.bg?[paint(o.bg,o.bgo)]:[]; if(o.r!=null)r.cornerRadius=o.r; if(o.name)r.name=o.name; if(par)par.appendChild(r); if(o.x!=null){r.x=o.x;r.y=o.y;} if(o.fill) r.layoutSizingHorizontal='FILL'; return r;};
const E=(par,d,c,o={})=>{const e=figma.createEllipse(); e.resize(d,d); e.fills=[paint(c,o.o)]; if(o.ring){e.strokes=[paint(o.ring)]; e.strokeWeight=2;} if(par)par.appendChild(e); if(o.x!=null){e.x=o.x;e.y=o.y;} return e;};
const IC={branch:'<circle cx="6" cy="5" r="2"/><circle cx="6" cy="19" r="2"/><circle cx="18" cy="8" r="2"/><path d="M6 7v10M18 10c0 4-6 3-12 7"/>',merge:'<circle cx="6" cy="5" r="2"/><circle cx="6" cy="19" r="2"/><circle cx="18" cy="15" r="2"/><path d="M6 7v10M6 9c0 4 6 6 10 6"/>',history:'<path d="M4 12a8 8 0 108-8 8 8 0 00-6.5 3.3M4 4v4h4"/><path d="M12 8v4l3 2"/>',arrowR:'<path d="M5 12h14M13 6l6 6-6 6"/>',check:'<path d="M5 12.5l4.5 4.5L19 7.5"/>',pencil:'<path d="M4 20h4L19 9l-4-4L4 16v4z"/>',truck:'<path d="M2.5 6.5h11v9.5h-11zM13.5 10h4l3.5 3.5V16h-7.5"/><circle cx="6.5" cy="17.5" r="1.7"/><circle cx="17" cy="17.5" r="1.7"/>',today:'<rect x="4" y="5" width="16" height="15" rx="2.5"/><path d="M4 10h16M9 3v4M15 3v4"/>',board:'<rect x="3" y="4.5" width="18" height="15" rx="2.5"/><path d="M3 9.5h18M8.5 9.5v10"/>',map:'<path d="M9 4.5L3.5 6.5v13l5.5-2 6 2 5.5-2v-13l-5.5 2-6-2zM9 4.5v13M15 6.5v13"/>',chat:'<path d="M4 5.5h16v10.5H9.5L5 19.5V5.5z"/>',more:'<circle cx="6" cy="12" r="1.3"/><circle cx="12" cy="12" r="1.3"/><circle cx="18" cy="12" r="1.3"/>',nav:'<path d="M12 3l7.5 18-7.5-4.5L4.5 21 12 3z"/>',copy:'<rect x="8.5" y="8.5" width="11.5" height="11.5" rx="2"/><path d="M15.5 8.5V5.5a1.5 1.5 0 00-1.5-1.5H5.5A1.5 1.5 0 004 5.5V14a1.5 1.5 0 001.5 1.5h3"/>',chevL:'<path d="M14.5 6l-6 6 6 6"/>',chevR:'<path d="M9.5 6l6 6-6 6"/>',plus:'<path d="M12 5v14M5 12h14"/>',filter:'<path d="M4 6h16M7 12h10M10 18h4"/>',search:'<circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/>',send:'<path d="M4 12l16-8-6 16-2.5-6.5L4 12z"/>',lock:'<rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8 10.5V8a4 4 0 018 0v2.5"/>',users:'<circle cx="9" cy="9" r="3.3"/><path d="M3 19.5c.7-3.4 3.2-5 6-5s5.3 1.6 6 5"/><circle cx="17" cy="9.5" r="2.6"/><path d="M16.5 14.6c2.4.2 4 1.7 4.5 4.4"/>',dollar:'<path d="M12 3.5v17M16 7.5c-.8-1.3-2.3-2-4-2-2.2 0-4 1.2-4 3s1.6 2.6 4 3.2 4 1.4 4 3.3-1.8 3-4 3c-1.9 0-3.5-.8-4.2-2.2"/>',trophy:'<path d="M8 4h8v5a4 4 0 01-8 0V4zM8 6H4.5a3 3 0 003.5 3.5M16 6h3.5a3 3 0 01-3.5 3.5M12 13v4M8.5 20h7"/>',jobs:'<rect x="4" y="4" width="16" height="16" rx="2.5"/><path d="M8 9h8M8 13h8M8 17h5"/>',sidebar:'<rect x="3.5" y="5" width="17" height="14" rx="2.5"/><path d="M9.5 5v14"/>',minus:'<path d="M5 12h14"/>',square:'<rect x="6" y="6" width="12" height="12" rx="1"/>',x:'<path d="M6 6l12 12M18 6L6 18"/>',sun:'<circle cx="12" cy="12" r="4"/><path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6L7 7M17 17l1.4 1.4M5.6 18.4L7 17M17 7l1.4-1.4"/>',moon:'<path d="M19 14.5A7.5 7.5 0 019.5 5a7.5 7.5 0 109.5 9.5z"/>',menu:'<path d="M4 7h16M4 12h16M4 17h16"/>',camera:'<path d="M4 8h3.5L9 5.5h6L16.5 8H20v11H4z"/><circle cx="12" cy="13.5" r="3.3"/>',hose:'<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="4"/>',box:'<path d="M3.5 7.5L12 3.5l8.5 4v9L12 20.5l-8.5-4v-9zM3.5 7.5L12 11.5l8.5-4M12 11.5v9"/>',wrench:'<path d="M14.5 4.5a4.5 4.5 0 00-4.2 6.1L4.5 16.4 7.6 19.5l5.8-5.8a4.5 4.5 0 006.1-4.2l-2.7 2.7-2.6-.6-.6-2.6 2.7-2.7a4.5 4.5 0 00-1.8-.5z"/>',person:'<circle cx="12" cy="8.5" r="3.8"/><path d="M4.5 20.5c1-4 4-6 7.5-6s6.5 2 7.5 6"/>',export:'<path d="M12 15V4M8 8l4-4 4 4M5 14v6h14v-6"/>'};
const I=(par,name,size,color,o={})=>{const n=figma.createNodeFromSvg(`<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="${ch(color)}" stroke-width="${o.sw||1.75}" stroke-linecap="round" stroke-linejoin="round" xmlns="http://www.w3.org/2000/svg">${IC[name]}</svg>`); n.resize(size,size); n.name='icon/'+name; n.fills=[]; if(par)par.appendChild(n); if(o.x!=null){n.x=o.x;n.y=o.y;} return n;};
const svgRaw=(par,svg,w,h,name)=>{const n=figma.createNodeFromSvg(svg); n.resize(w,h); n.name=name; n.fills=[]; if(par)par.appendChild(n); return n;};
const kicker=(par,txt,c)=>T(par,txt.toUpperCase(),{f:M,s:THEME==='gold'?12:11,w:'Medium',c:c||'muted',ls:8});
const onAccent=()=>THEME==='gold'?'#16140F':(THEME==='paper'?'#FFFFFF':'#0F131A');
const GOLDFILL=()=>({type:'GRADIENT_LINEAR',gradientTransform:[[0,1,0],[-1,0,1]],gradientStops:[{position:0,color:{r:0.87,g:0.76,b:0.54,a:1}},{position:1,color:{r:0.75,g:0.60,b:0.37,a:1}}]});
const btn=(par,label,o={})=>{const pt=onAccent(); const b=AL(par,'HORIZONTAL',{bg:o.primary?'accent':null,stroke:o.primary?null:'border',r:o.r||10,h:o.h||46,p:[0,o.px||16],gap:8,align:'CENTER',just:'CENTER',name:'button/'+label}); if(o.primary&&THEME==='gold'){ b.fills=[GOLDFILL()]; b.effects=[{type:'INNER_SHADOW',color:{r:1,g:1,b:1,a:0.45},offset:{x:0,y:1},radius:0,spread:0,visible:true,blendMode:'NORMAL'},{type:'DROP_SHADOW',color:{r:0.35,g:0.25,b:0.1,a:0.18},offset:{x:0,y:2},radius:6,spread:0,visible:true,blendMode:'NORMAL'}]; } if(o.w==='fill') b.layoutSizingHorizontal='FILL'; if(o.icon) I(b,o.icon,o.is||18,o.primary?pt:(o.ic||'text'),{sw:2}); T(b,label,{s:o.s||16,w:o.fw||'Semibold',c:o.primary?pt:(o.tc||'text'),f:o.f}); return b;};
const badge=(par,txt,c,dot=true)=>{const b=AL(par,'HORIZONTAL',{bg:c,bgo:0.14,r:5,p:[3,7],gap:5,align:'CENTER',name:'badge/'+txt}); if(dot)E(b,6,c); T(b,txt,{f:M,s:10,w:'Bold',c,ls:6}); return b;};
const avatar=(par,ini,d,status)=>{const a=FR(par,d,d,{clip:false,name:'avatar/'+ini}); E(a,d,'well',{x:0,y:0}).strokes=[paint('border',0.12)]; const t=T(a,ini,{s:d*0.36,w:'Semibold',c:'accent'}); t.x=(d-t.width)/2; t.y=(d-t.height)/2; if(status) E(a,d*0.3,status,{x:d*0.72,y:d*0.72,ring:'canvas'}); return a;};
async function section(name,x,y,w,h,title,sub,light){ const s=figma.createSection(); s.name=name; s.x=x; s.y=y; s.resizeWithoutConstraints(w,h); s.fills=[{type:'SOLID',color:hex(light?'#E8E3D8':'#08090C')}]; T(s,title,{f:'Inter',s:34,w:'Bold',c:light?'#16140F':'#F2EEE8',x:80,y:44,ls:-1}); T(s,sub,{f:M,s:13,c:light?'#6B655B':'#A29D95',x:80,y:94}); return s; }
// 4-column command center: Division Rail · Lineup · The Wire & Standby · Ops Chat & Audit.
// idiom 'mac' (Night Shift, unified toolbar, traffic lights) or 'win' (Paper, Mica title bar, caption buttons, Fluent nav).
function commandCenter(par, x, y, idiom){
 const mac=idiom==='mac'; const W=mac?1512:1440, H=mac?982:900, TH=mac?52:44;
 const RAIL=mac?236:248, WIRE=330, CHAT=300, LINE=W-RAIL-WIRE-CHAT;
 const win=FR(par,W,H,{bg:'canvas',r:mac?12:8,x,y,name:THEME==='gold'?(mac?'macOS / Command center · Light gold':'Windows 11 / Command center · Light gold'):(mac?'macOS / Command center · Night Shift':'Windows 11 / Command center · Paper')});
 win.strokes=[paint('border',mac?0.12:0.2)]; win.strokeWeight=1;
 win.effects=[{type:'DROP_SHADOW',color:{r:0,g:0,b:0,a:THEME==='gold'?0.16:0.5},offset:{x:0,y:30},radius:80,spread:0,visible:true,blendMode:'NORMAL'}];
 // ---------- title bar
 const tb=AL(win,'HORIZONTAL',{w:W,h:TH,p:mac?[0,16,0,18]:[0,0,0,14],gap:12,align:'CENTER',x:0,y:0,name:mac?'Toolbar · unified':'Title bar · Mica'}); side(tb,'b');
 if(mac){
  const tl=AL(tb,'HORIZONTAL',{gap:8,align:'CENTER',name:'traffic lights'}); for(const c of ['#FF5F57','#FEBC2E','#28C840']) E(tl,12,c);
  const sp=AL(tb,'HORIZONTAL',{w:RAIL-96}); I(tb,'sidebar',18,'muted');
  const tt=AL(tb,'VERTICAL',{gap:0}); T(tt,'Board',{s:13,w:'Semibold'}); T(tt,'Tuesday, December 1 · 09:47',{s:11,c:'muted'});
  AL(tb,'HORIZONTAL',{grow:true});
  const sf=AL(tb,'HORIZONTAL',{bg:'well',r:8,w:280,h:30,p:[0,10],gap:8,align:'CENTER',name:'Search'}); I(sf,'search',14,'muted'); T(sf,'Units, jobs, people',{s:12,c:'muted',grow:true}); T(sf,'⌘K',{f:M,s:11,c:'muted'});
  const mt=AL(tb,'HORIZONTAL',{bg:'well',r:8,p:2,gap:2,name:'Night / Paper'}); for(const [ic,on] of [['moon',1],['sun',0]]){ const o=AL(mt,'HORIZONTAL',{bg:on?'surface':null,r:6,w:30,h:26,just:'CENTER',align:'CENTER'}); I(o,ic,14,on?'accent':'muted'); }
  const nb=AL(tb,'HORIZONTAL',{bg:'accent',r:8,h:30,p:[0,12],gap:6,align:'CENTER',name:'New job'}); I(nb,'plus',14,onAccent(),{sw:2.2}); T(nb,'Job',{s:13,w:'Semibold',c:onAccent()});
 } else {
  const g=AL(tb,'HORIZONTAL',{bg:'accent',r:4,w:18,h:18,just:'CENTER',align:'CENTER'}); T(g,'S',{s:11,w:'Bold',c:'#FFFFFF'});
  T(tb,'Service Road Ops',{s:12,w:'Medium'}); T(tb,'Northbound Field Services',{s:12,c:'muted'});
  AL(tb,'HORIZONTAL',{grow:true});
  const sf=AL(tb,'HORIZONTAL',{bg:'surface',stroke:'border',r:6,w:380,h:30,p:[0,10],gap:8,align:'CENTER',name:'AutoSuggestBox'}); T(sf,'Search units, jobs, people',{s:12,c:'muted',grow:true}); I(sf,'search',14,'muted');
  AL(tb,'HORIZONTAL',{grow:true});
  for(const ic of ['minus','square','x']){ const cb=AL(tb,'HORIZONTAL',{w:46,h:TH,just:'CENTER',align:'CENTER',name:'caption/'+ic}); I(cb,ic,14,'text',{sw:1.3}); }
 }
 // ---------- body
 const body=AL(win,'HORIZONTAL',{w:W,h:H-TH,x:0,y:TH,name:'4-column body'});
 // Zone 1 · Division Rail
 const rail=AL(body,'VERTICAL',{w:RAIL,h:'fill',bg:'well',p:[14,12],gap:6,name:'Zone 1 · Division Rail'}); side(rail,'r');
 if(!mac){ const cmd=AL(rail,'HORIZONTAL',{w:'fill',h:36,p:[0,10],gap:10,align:'CENTER'}); I(cmd,'menu',16,'text'); }
 const kp=AL(rail,'HORIZONTAL',{w:'fill',p:[4,8,2,8]}); kicker(kp,'Divisions');
 const divs=[['Hydrovac','13/25',0.52,'$18.4k of $22.0k',1],['Vac trucks','9/12',0.75,'$14.1k of $16.0k',0],['Heavy haul','4/6',0.67,'$6.9k of $8.0k',0],['Rentals','31/40',0.78,'$1.9k of $2.0k',0]];
 for(const [n,u,pct,b,on] of divs){ const c=AL(rail,'VERTICAL',{w:'fill',p:[10,12],r:mac?8:6,gap:6,bg:on?'surface':null,name:'division/'+n});
  if(on){ c.strokes=[paint('accent')]; c.strokeAlign='INSIDE'; c.strokeTopWeight=0;c.strokeRightWeight=0;c.strokeBottomWeight=0;c.strokeLeftWeight=mac?2:3; }
  const r1=AL(c,'HORIZONTAL',{w:'fill',just:'SPACE_BETWEEN',align:'CENTER'}); T(r1,n,{s:13,w:'Semibold'}); T(r1,u,{f:M,s:11,c:'muted'});
  const tr=FR(c,RAIL-48,4,{bg:on?'canvas':'surface',r:2,fill:true}); R(tr,Math.round((RAIL-48)*pct),4,{bg:'accent',r:2,x:0,y:0});
  T(c,'Billed '+b,{f:M,s:10.5,c:'muted'}); }
 const kv=AL(rail,'HORIZONTAL',{w:'fill',p:[14,8,2,8]}); kicker(kv,'Views');
 for(const [ic,l,tag,on] of [['board','Board','',1],['jobs','Jobs','18',0],['truck','Fleet','',0],['users','People','',0],['map','Map','',0],['trophy','Leaders','',0],['dollar','Billing','$230k ready',0]]){
  const it=AL(rail,'HORIZONTAL',{w:'fill',h:mac?30:36,p:[0,10],r:mac?6:4,gap:10,align:'CENTER',bg:on?'surface':null,name:'nav/'+l});
  if(on&&!mac){ const pill=R(it,3,16,{bg:'accent',r:2}); }
  I(it,ic,16,on?'accent':'muted'); T(it,l,{s:13,w:on?'Semibold':'Medium',c:on?'text':'muted',grow:true}); if(tag) T(it,tag,{f:M,s:10.5,w:'Medium',c:l==='Billing'?'active':'muted'}); }
 AL(rail,'VERTICAL',{w:'fill',h:'fill'});
 const me=AL(rail,'HORIZONTAL',{w:'fill',p:[10,8],gap:10,align:'CENTER',name:'Signed in'}); side(me,'t'); avatar(me,'EL',30,'active'); const mi=AL(me,'VERTICAL',{gap:1}); T(mi,'Erin L.',{s:13,w:'Semibold'}); T(mi,'Dispatch · Drayton Valley',{s:11,c:'muted'});
 // Zone 2 · Lineup
 const ln=AL(body,'VERTICAL',{w:LINE,h:'fill',p:[18,20],gap:14,clip:true,name:'Zone 2 · Lineup'});
 const lh=AL(ln,'HORIZONTAL',{w:'fill',gap:10,align:'CENTER'}); T(lh,'Lineup',{s:mac?24:22,w:mac?'Bold':'Semibold',ls:mac?-1.5:-0.5});
 const pg=AL(lh,'HORIZONTAL',{stroke:'border',r:mac?8:4,h:28,p:[0,6],gap:6,align:'CENTER'}); I(pg,'chevL',14,'muted'); T(pg,'Tue, Dec 1 · Today',{s:12,w:'Medium'}); I(pg,'chevR',14,'muted');
 AL(lh,'HORIZONTAL',{grow:true});
 const sg=AL(lh,'HORIZONTAL',{bg:'well',r:mac?8:4,p:2,gap:2}); for(const [s,on] of [['Trucks',1],['Crews',0],['Map',0]]){ const o=AL(sg,'HORIZONTAL',{bg:on?'surface':null,r:mac?6:3,h:24,p:[0,12],align:'CENTER'}); T(o,s,{s:12,w:on?'Semibold':'Medium',c:on?'text':'muted'}); }
 const lg=AL(ln,'HORIZONTAL',{w:'fill',bg:'surface',stroke:'border',r:mac?10:8,name:'Shift ledger'});
 [['BILLED TODAY','$41,280','text'],['TARGET','$48,000','muted'],['UNITS','14/20','text'],['STANDBY','3','standby'],['DOWN','2','urgent']].forEach(([k,v,c],i,a)=>{ const cell=AL(lg,'VERTICAL',{grow:true,p:[10,12],gap:2}); if(i<a.length-1) side(cell,'r'); T(cell,k,{f:M,s:9.5,w:'Medium',c:'muted',ls:6}); T(cell,v,{f:D,w:'SemiBold',s:26,c,lh:28}); });
 const tk=AL(ln,'HORIZONTAL',{w:'fill',bg:'well',r:mac?8:6,p:[8,12],gap:12,align:'CENTER',clip:true,name:'LIVE ticker · 15 ms typewriter'}); badge(tk,'LIVE','active'); T(tk,'09:46:12  V-101 arrived 16-18-048-12W5 · Mike B.',{f:M,s:11,c:'text'}); R(tk,7,13,{bg:'accent'}); T(tk,'09:44:57  HV-201 rolling from Drayton Valley yard',{f:M,s:11,c:'muted'});
 const TW=LINE-40, LW=118, X0=LW, px=(TW-LW)/16, X=h=>X0+(h-5)*px;
 const rows=[['g','DEPLOYED · 6'],['V-101','Drayton Valley · Kenworth T880',[7,17,'J-24222 · Silverberry Resources','Mike B.','active']],['V-105','Whitecourt · Kenworth T880',[6.5,14.5,'J-24218 · Larch Hill Energy','Tyler M.','active']],['V-106','Whitecourt · Mack Granite',[6.5,14.5,'J-24220 · Coldwater Ridge Energy','Garrett C.','active']],['HV-201','Drayton Valley · Kenworth T880',[9,19,'J-24216 · Bluestem Petroleum','Travis N., Colton B.','active']],['V-102','Drayton Valley · Kenworth T880',[13,19,'J-24226 · Larch Hill Energy','Derek T.','scheduled']],['HV-204','Nisku · Kenworth T880',[13,21,'J-24223 · Fireweed Oil & Gas','Evan K., Brianna D.','scheduled']],['g','YARD READY · 3'],['V-103','Nisku · Western Star 49X',null],['V-107','Nisku · Western Star 49X',null],['P-302','Whitecourt · Pressure truck',null],['g','DOWN · 2'],['HV-202','Drayton Valley · Kenworth T880',[5,21,'Shop · boom cylinder reseal, hoses','','urgent']],['HV-203','Whitecourt · Peterbilt 567',[5,21,'Service: 12 engine hours over its 500 h service','','standby']]];
 const RH=44; let hgt=24; for(const r of rows) hgt+= r[0]==='g'?28:RH;
 const tl=FR(ln,TW,hgt,{name:'Timeline · 05–21',fill:true}); tl.layoutSizingHorizontal='FILL';
 for(let h=6;h<=20;h+=2){ T(tl,String(h).padStart(2,'0'),{f:M,s:10,c:'muted',x:X(h)-7,y:0}); R(tl,1,hgt-20,{bg:'border',bgo:BO(),x:X(h),y:18}); }
 let yy=22;
 for(const r of rows){ if(r[0]==='g'){ T(tl,r[1],{f:M,s:10,w:'Medium',c:'muted',x:0,y:yy+8,ls:8}); yy+=28; continue; }
  R(tl,TW,1,{bg:'border',bgo:BO(),x:0,y:yy}); T(tl,r[0],{f:M,s:13,w:'Bold',x:0,y:yy+7}); const sub=FR(tl,LW-8,14,{x:0,y:yy+25}); T(sub,r[1],{s:10,c:'muted',x:0,y:0});
  if(!r[2]){ const fr=FR(tl,X(21)-X(5)-2,30,{r:mac?6:4,x:X(5)+1,y:yy+7,name:'free'}); fr.strokes=[paint('border',BO()*2)]; fr.dashPattern=[4,4]; fr.strokeWeight=1; T(fr,'Free all day',{s:11,c:'muted',x:10,y:8}); yy+=RH; continue; }
  const [a,b,t1,t2,col]=r[2]; const bar=FR(tl,X(b)-X(a)-2,34,{r:mac?6:4,x:X(a)+1,y:yy+5,name:'bar '+t1});
  if(col==='urgent'||col==='standby'){ bar.fills=[paint(col,0.1)]; bar.strokes=[paint(col,0.45)]; bar.strokeWeight=1; bar.dashPattern=[4,3]; T(bar,t1,{s:11,w:'Semibold',c:col,x:10,y:4}); T(bar,col==='urgent'?'DOWN':'SERVICE DUE',{f:M,s:9,w:'Bold',c:col,x:10,y:19}); }
  else { bar.fills=[(mac&&THEME==='night')?paint('#253041'):paint('#FFFFFF')]; if(!(mac&&THEME==='night')){ bar.strokes=[paint('border',0.16)]; bar.strokeWeight=1; } R(bar,3,34,{bg:col,x:0,y:0}); T(bar,t1,{s:11,w:'Semibold',x:10,y:4}); if(t2) T(bar,t2,{f:M,s:9.5,c:'muted',x:10,y:19}); }
  yy+=RH; }
 R(tl,2,hgt-16,{bg:'accent',x:X(9.78),y:16,name:'now line'}); const nl=AL(tl,'HORIZONTAL',{bg:'accent',r:4,p:[2,5],x:X(9.78)-20,y:0}); T(nl,'09:47',{f:M,s:9.5,w:'Bold',c:onAccent()});
 // Zone 3 · The Wire & Standby
 const wr=AL(body,'VERTICAL',{w:WIRE,h:'fill',p:[18,16],gap:12,clip:true,name:'Zone 3 · The Wire & Standby'}); side(wr,'l');
 const wh=AL(wr,'HORIZONTAL',{w:'fill',just:'SPACE_BETWEEN',align:'CENTER'}); T(wh,'The Wire',{s:17,w:mac?'Bold':'Semibold'}); badge(wh,'6 NEED A TRUCK','urgent');
 for(const [j,tm,cu,sc,lsd,need,hot] of [['J-24228','06:00 · 10 h','Coldwater Ridge Energy','Line locate + hydrovac excavation','16-18-048-12W5','HYDROVAC 0/1',1],['J-24279','07:00 · 8 h','Coldwater Ridge Energy','Tank clean-out at the battery','03-22-048-12W5','VAC TRUCK 0/1',0],['J-24281','08:00 · 6 h','Bluestem Petroleum','Pressure test, flowline','02-19-048-12W5','PRESSURE TRUCK 0/1',0]]){
  const c=AL(wr,'VERTICAL',{w:'fill',bg:'surface',stroke:'border',r:mac?10:8,p:12,gap:5,name:'ticket/'+j}); if(hot){ c.strokes=[paint('urgent')]; c.strokeTopWeight=0;c.strokeRightWeight=0;c.strokeBottomWeight=0;c.strokeLeftWeight=3; }
  const a=AL(c,'HORIZONTAL',{w:'fill',just:'SPACE_BETWEEN'}); T(a,j,{f:M,s:12.5,w:'Bold',c:'accent'}); T(a,tm,{f:M,s:11,c:'muted'});
  T(c,cu,{s:14,w:'Semibold',fill:true}); T(c,sc,{s:12.5,c:'muted',fill:true}); T(c,lsd,{f:M,s:10.5,c:'muted'});
  const fb=AL(c,'HORIZONTAL',{w:'fill',gap:8,align:'CENTER',p:[4,0,0,0]}); badge(fb,need,'standby'); AL(fb,'HORIZONTAL',{grow:true}); btn(fb,'Suggest',{primary:true,h:28,s:12,r:mac?6:4,px:10}); btn(fb,'Place',{h:28,s:12,r:mac?6:4,px:10}); }
 const sk=AL(wr,'HORIZONTAL',{w:'fill',p:[6,0,0,0]}); kicker(sk,'Standby pool');
 const ss=AL(wr,'HORIZONTAL',{w:'fill',bg:'well',r:mac?8:4,h:30,p:[0,10],gap:8,align:'CENTER'}); I(ss,'search',14,'muted'); T(ss,'Find a unit or operator',{s:12,c:'muted',grow:true}); T(ss,mac?'⌘U':'Ctrl U',{f:M,s:10.5,c:'muted'});
 const pool=AL(wr,'VERTICAL',{w:'fill',bg:'surface',stroke:'border',r:mac?10:8});
 for(const [u,d,t,c] of [['V-103','Western Star 49X · Nisku','READY 06:00','active'],['V-107','Western Star 49X · Nisku','READY','active'],['P-302','Pressure truck · Whitecourt','READY','active'],['Brianna D.','Operator · Class 1, H2S','AFTER 13:00','scheduled']]){
  const r=AL(pool,'HORIZONTAL',{w:'fill',p:[9,12],gap:10,align:'CENTER'}); side(r,'b'); const tx=AL(r,'VERTICAL',{grow:true,gap:1}); T(tx,u,{f:u.startsWith('B')?UI:M,s:12.5,w:'Bold'}); T(tx,d,{s:11,c:'muted'}); T(r,t,{f:M,s:9.5,w:'Bold',c}); }
 // Zone 4 · Ops Chat & Audit
 const chz=AL(body,'VERTICAL',{w:CHAT,h:'fill',bg:'well',clip:true,name:'Zone 4 · Ops Chat & Audit'}); side(chz,'l');
 const chh=AL(chz,'HORIZONTAL',{w:'fill',p:[16,14],gap:8,align:'CENTER'}); side(chh,'b'); const cht=AL(chh,'VERTICAL',{grow:true,gap:1}); T(cht,'Ops chat',{s:15,w:mac?'Bold':'Semibold'}); T(cht,'# north-dispatch · 3 unread',{s:11,c:'muted'}); I(chh,'users',16,'muted');
 const ml=AL(chz,'VERTICAL',{w:'fill',p:[14,14],gap:14,name:'Messages'});
 const m=(ini,st,n,t,body,via)=>{ const r=AL(ml,'HORIZONTAL',{w:'fill',gap:9}); avatar(r,ini,26,st); const c=AL(r,'VERTICAL',{grow:true,gap:3}); const h=AL(c,'HORIZONTAL',{gap:6,align:'CENTER'}); T(h,n,{s:12.5,w:'Semibold'}); T(h,t,{f:M,s:10,c:'muted'}); if(via) T(h,via,{f:M,s:9.5,c:'scheduled'}); T(c,body,{s:12.5,lh:17,fill:true}); };
 const audit=(txt)=>{ const a=AL(ml,'HORIZONTAL',{w:'fill',bg:'canvas',r:mac?8:4,p:[8,10],gap:8,align:'CENTER',name:'audit'}); a.strokes=[paint('border',BO()*1.5)]; a.dashPattern=[3,3]; a.strokeWeight=1; I(a,'lock',12,'muted'); T(a,txt,{f:M,s:10,c:'muted',grow:true,lh:14}); };
 m('EL','active','Erin L.','09:31','@HV-204 you are on Fireweed at 13:00 with Evan and Brianna.');
 audit('Erin L. reassigned J-24228: +HV-204 / −HV-201 · 09:33');
 m('TN','scheduled','Travis N.','09:40','Rolling. There by 09:55.','VIA TEXT');
 audit('V-101 arrived 16-18-048-12W5 · 09:46 · location on tap');
 m('DK','active','Dale K.','09:47','Gate code changed. Lock is on the east post now.');
 AL(chz,'VERTICAL',{w:'fill',h:'fill'});
 const cpw=AL(chz,'VERTICAL',{w:'fill',p:[10,12,14,12],gap:6}); side(cpw,'t');
 const cp=AL(cpw,'HORIZONTAL',{w:'fill',bg:'surface',stroke:'border',r:mac?8:4,h:38,p:[0,6,0,12],gap:8,align:'CENTER',name:'Composer'}); T(cp,'Message # north-dispatch',{s:12.5,c:'muted',grow:true}); const sb=AL(cp,'HORIZONTAL',{bg:'accent',r:mac?6:4,w:28,h:28,just:'CENTER',align:'CENTER'}); I(sb,'send',14,onAccent(),{sw:2});
 T(cpw,'@unit pushes to the phone · !DISPATCH texts the crew',{f:M,s:9.5,c:'muted'});
 return win;
}

const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
THEME='gold';
const sec=page.children.find(n=>n.type==='SECTION'&&n.name==='Direction · Light gold');
const old=sec.findOne(x=>x.name==='Windows 11 / Command center · Light gold'); if(old) old.remove();
const w=commandCenter(sec,1700,1180,'win');
let n=0;
for (const t of w.findAll(x=>x.type==='FRAME'&&x.name.startsWith('ticket/'))){ const fb=t.children[t.children.length-1]; if(fb.type!=='FRAME'||fb.children.length<4) continue; const b=fb.children[0]; t.insertChild(t.children.length-1,b); fb.children[0].remove(); fb.primaryAxisAlignItems='MAX'; n++; }
const G={type:'SOLID',color:{r:0.79,g:0.66,b:0.42}};
const nl=w.findOne(x=>x.name==='now line'); if(nl) nl.fills=[G];
const nlab=nl&&nl.parent.children.find(x=>x.type==='FRAME'&&x.y===0&&x.layoutMode==='HORIZONTAL'); if(nlab) nlab.fills=[GOLDFILL()];
for (const d of w.findAll(x=>x.type==='FRAME'&&(x.name.startsWith('division/')||x.name.startsWith('nav/')))){ for(const r of d.findAll(y=>y.type==='RECTANGLE')) r.fills=[G]; if(d.strokeLeftWeight>0) d.strokes=[G]; }
const app=w.findOne(x=>x.name==='Title bar · Mica'); if(app){ const g=app.children[0]; if(g&&g.type==='FRAME') g.fills=[GOLDFILL()]; }
for (const s of w.findAll(x=>x.type==='FRAME'&&x.name.startsWith('button/Suggest'))) s.fills=[GOLDFILL()];
figma.viewport.scrollAndZoomIntoView([w]); figma.currentPage.selection=[];
return {win:w.id,tickets:n};

})().then(r=>figma.closePlugin('windows gold '+JSON.stringify(r))).catch(e=>figma.closePlugin('ERROR '+e.message));