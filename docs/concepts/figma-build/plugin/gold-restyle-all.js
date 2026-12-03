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

const L=[];
const hexOf=c=>'#'+[c.r,c.g,c.b].map(v=>Math.round(v*255).toString(16).padStart(2,'0')).join('').toUpperCase();
const rgb=h=>({r:parseInt(h.slice(1,3),16)/255,g:parseInt(h.slice(3,5),16)/255,b:parseInt(h.slice(5,7),16)/255});
// 1. gold variables
const col=(await figma.variables.getLocalVariableCollectionsAsync()).find(c=>c.name==='SR Tokens'); const mode=col.modes[0].modeId;
const all=await figma.variables.getLocalVariablesAsync('COLOR'); const byName=n=>all.find(v=>v.name===n);
const GV={canvas:'#F7F4EE',surface:'#FFFFFF',well:'#EFEAE0',text:'#16140F',muted:'#6B655B',accent:'#8C6A35',gold:'#C9A86A'};
const gold={};
for(const [k,v] of Object.entries(GV)){ let x=byName('gold/'+k)||figma.variables.createVariable('gold/'+k,col,'COLOR'); x.setValueForMode(mode,{...rgb(v),a:1}); x.scopes=k==='text'||k==='muted'?['TEXT_FILL','SHAPE_FILL','STROKE_COLOR']:['ALL_FILLS','STROKE_COLOR']; gold[k]=x; }
let gb=byName('gold/border')||figma.variables.createVariable('gold/border',col,'COLOR'); gb.setValueForMode(mode,{r:0.086,g:0.078,b:0.059,a:0.10}); gb.scopes=['STROKE_COLOR','SHAPE_FILL','FRAME_FILL']; gold.border=gb;
for(const [k,v] of [['active','#2F8F63'],['scheduled','#3A6EA5'],['urgent','#B8452F'],['standby','#B7791F']]){ const s=byName('signal/'+k); if(s) s.setValueForMode(mode,{...rgb(v),a:1}); }
const rebind={}; for(const v of all){ const m=v.name.match(/^(night|paper)\/(.+)$/); if(m&&gold[m[2]]) rebind[v.id]=gold[m[2]]; }
const remap={'#C87533':'#C9A86A','#9E551E':'#8C6A35','#0F131A':'#FFFFFF','#181E29':'#FFFFFF','#253041':'#FFFFFF','#2A2F38':'#FFFFFF','#0B0E14':'#EFEAE0','#05070A':'#E8E1D4','#07080A':'#E8E1D4','#08090C':'#E8E3D8','#A29D95':'#6B655B','#10B981':'#2F8F63','#3B82F6':'#3A6EA5','#D93829':'#B8452F','#D97706':'#B7791F','#F2EEE8':'#16140F','#FFFFFF':'#FFFFFF'};
const inBlack=n=>{ let p=n.parent; while(p&&p.type!=='PAGE'&&p.type!=='SECTION'){ if('fills' in p&&Array.isArray(p.fills)&&p.fills.some(f=>f.type==='SOLID'&&hexOf(f.color)==='#000000'&&f.visible!==false)) return true; p=p.parent; } return false; };
function fixPaints(n,key){ const ps=n[key]; if(!Array.isArray(ps)||!ps.length) return null; let changed=false; const out=ps.map(p=>{
  if(p.type!=='SOLID') return p;
  const id=p.boundVariables&&p.boundVariables.color&&p.boundVariables.color.id;
  if(id&&rebind[id]){ changed=true; return figma.variables.setBoundVariableForPaint({type:'SOLID',color:p.color,opacity:p.opacity==null?1:p.opacity,visible:p.visible!==false},'color',rebind[id]); }
  if(id) return p;
  const hx=hexOf(p.color); const op=p.opacity==null?1:p.opacity;
  if(inBlack(n)){ if(hx==='#C87533'){changed=true; return {...p,color:rgb('#C9A86A')};} return p; }
  if(hx==='#FFFFFF'&&op<0.35&&n.type!=='TEXT'){ changed=true; return {...p,color:rgb('#16140F'),opacity:Math.min(0.12,op*1.3)}; }
  if(hx==='#0F131A'&&(n.type==='TEXT'||n.type==='VECTOR')){ changed=true; return {...p,color:rgb('#16140F')}; }
  if(n.type==='VECTOR'&&hx==='#C87533'){ changed=true; return {...p,color:rgb('#9C7A40')}; }
  if(remap[hx]&&remap[hx]!==hx){ changed=true; let o=op; if(['#0F131A','#2A2F38','#181E29'].includes(hx)&&op<1) o=Math.max(op,0.8); return {...p,color:rgb(remap[hx]),opacity:o}; }
  return p; });
 if(changed) n[key]=out; return changed; }
const isAccentFill=n=>{ const f=n.fills&&n.fills[0]; const id=f&&f.boundVariables&&f.boundVariables.color&&f.boundVariables.color.id; const v=id&&all.find(x=>x.id===id); return v&&/(night|paper)\/accent$/.test(v.name); };
async function restyle(root){
 const nodes=[root,...root.findAll(()=>true)]; let c=0;
 for(const n of nodes){ if(n.type==='TEXT'){ if(typeof n.fontName==='symbol'){ for(const fn of n.getRangeAllFontNames(0,n.characters.length)) await figma.loadFontAsync(fn); } else await figma.loadFontAsync(n.fontName); }
  if((n.type==='FRAME'||n.type==='RECTANGLE'||n.type==='ELLIPSE')&&isAccentFill(n)&&!(n.type==='RECTANGLE'&&Math.min(n.width,n.height)<=4)){
    n.fills=[GOLDFILL()]; if(n.type==='FRAME'){ n.effects=[{type:'INNER_SHADOW',color:{r:1,g:1,b:1,a:0.45},offset:{x:0,y:1},radius:0,spread:0,visible:true,blendMode:'NORMAL'},{type:'DROP_SHADOW',color:{r:0.35,g:0.25,b:0.1,a:0.16},offset:{x:0,y:2},radius:6,spread:0,visible:true,blendMode:'NORMAL'}]; for(const t of n.findAll(x=>x.type==='TEXT'||x.type==='VECTOR')){ if(t.type==='TEXT'){ if(typeof t.fontName==='symbol'){ for(const fn of t.getRangeAllFontNames(0,t.characters.length)) await figma.loadFontAsync(fn);} else await figma.loadFontAsync(t.fontName); } const k=t.type==='TEXT'?'fills':'strokes'; if(t[k]&&t[k].length&&t[k][0].type==='SOLID') t[k]=[{type:'SOLID',color:rgb('#16140F')}]; } } c++; continue; }
  if('fills' in n&&fixPaints(n,'fills')) c++;
  if('strokes' in n&&fixPaints(n,'strokes')) c++;
  if('effects' in n&&Array.isArray(n.effects)&&n.effects.length){ n.effects=n.effects.map(e=>e.type==='DROP_SHADOW'&&e.color&&e.color.a>0.2?{...e,color:{r:0.24,g:0.18,b:0.08,a:0.12}}:e); }
 }
 return c; }
const lift=n=>{ if(!n.effects||!n.effects.length) n.effects=[{type:'DROP_SHADOW',color:{r:0.24,g:0.18,b:0.08,a:0.05},offset:{x:0,y:1},radius:2,spread:0,visible:true,blendMode:'NORMAL'},{type:'DROP_SHADOW',color:{r:0.24,g:0.18,b:0.08,a:0.06},offset:{x:0,y:10},radius:28,spread:-6,visible:true,blendMode:'NORMAL'}]; };
// 2. Concepts page
const cp=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(cp);
for(const s of cp.children.filter(x=>x.type==='SECTION'&&x.name!=='Direction · Light gold')){
 s.fills=[{type:'SOLID',color:rgb('#E8E3D8')}];
 const n=await restyle(s); L.push(s.name+':'+n);
 for(const f of s.findAll(x=>x.type==='FRAME'&&typeof x.cornerRadius==='number'&&x.cornerRadius>=10&&x.fills.length&&x.fills[0].boundVariables&&x.fills[0].boundVariables.color&&x.fills[0].boundVariables.color.id===gold.surface.id)) lift(f);
}
// lock screen specifics
const lk=cp.findOne(x=>x.name==='iOS / 02 Lock Screen · Live Activity');
if(lk){ lk.fills=[{type:'GRADIENT_LINEAR',gradientTransform:[[0,1,0],[-1,0,1]],gradientStops:[{position:0,color:{...rgb('#F4EEE3'),a:1}},{position:0.6,color:{...rgb('#E9DFCD'),a:1}},{position:1,color:{...rgb('#DCCDB3'),a:1}}]}];
 for(const nm of ['Notification','Live Activity · ShiftLiveActivity']){ const x=lk.findOne(y=>y.name===nm); if(x){ x.fills=[{type:'SOLID',color:rgb('#FFFFFF'),opacity:0.82}]; x.strokes=[{type:'SOLID',color:rgb('#16140F'),opacity:0.08}]; lift(x);} } }
const dsr=cp.findOne(x=>x.name==='iOS / 07 Employee Dossier · sheet'); if(dsr) dsr.fills=[{type:'SOLID',color:rgb('#DDD5C6')}];
// 3. Renders page
const rp=figma.root.children.find(p=>p.name==='Renders'); await figma.setCurrentPageAsync(rp);
for(const s of rp.children.filter(x=>x.type==='SECTION')){ s.fills=[{type:'SOLID',color:rgb('#E8E3D8')}]; L.push('renders:'+await restyle(s)); }
// 4. Cover rebuild
const cvp=figma.root.children.find(p=>p.name==='Cover'); await figma.setCurrentPageAsync(cvp);
const oldc=cvp.children.find(x=>x.name==='Cover'); const cy=oldc?oldc.y:0; if(oldc) oldc.remove();
THEME='gold';
const cv=FR(cvp,1920,1080,{bg:'canvas',x:0,y:cy,name:'Cover'});
svgRaw(cv,'<svg width="1920" height="1080" viewBox="0 0 1920 1080" xmlns="http://www.w3.org/2000/svg" fill="none" stroke="#8C6A35" stroke-opacity="0.10"><path d="M0 270H1920M0 540H1920M0 810H1920M480 0V1080M960 0V1080M1440 0V1080" stroke-dasharray="3 6"/></svg>',1920,1080,'DLS grid');
const c=AL(cv,'VERTICAL',{w:1760,gap:28,x:80,y:96});
kicker(c,'Northbound Field Services  ·  sample data  ·  December 2026');
T(c,'Service Road',{s:120,w:'Bold',ls:-4,lh:120});
T(c,'App concepts for iOS, macOS, Windows and Android.',{s:40,w:'Medium',c:'muted',ls:-1});
R(c,120,3,{bg:'gold',r:2});
const idx=AL(c,'HORIZONTAL',{w:'fill',gap:16,p:[24,0,0,0]});
for(const [p,d] of [['iOS 26','Crew day and load card, Live Activity, Board, facility listing, Channels, Dossier'],['macOS 26','Command center, and job compare and merge'],['Windows 11','The command center in Fluent'],['Android 16','Crew day and Board in Material 3'],['Jobs like git','Every job saves versions; branches merge only when a person approves']]){ const k=AL(idx,'VERTICAL',{grow:true,bg:'surface',stroke:'border',r:18,p:22,gap:8}); lift(k); T(k,p,{s:20,w:'Semibold'}); T(k,d,{s:14.5,c:'muted',lh:21,fill:true}); }
const sw=AL(c,'HORIZONTAL',{gap:12,p:[24,0,0,0]});
for(const [nm,hx] of [['Paper','#F7F4EE'],['Surface','#FFFFFF'],['Well','#EFEAE0'],['Ink','#16140F'],['Muted','#6B655B'],['Champagne','#C9A86A'],['Deep gold','#8C6A35'],['Active','#2F8F63'],['Scheduled','#3A6EA5'],['Urgent','#B8452F'],['Standby','#B7791F']]){ const s=AL(sw,'VERTICAL',{gap:6}); const r=R(s,100,56,{bg:hx,r:10}); r.strokes=[{type:'SOLID',color:rgb('#16140F'),opacity:0.10}]; T(s,nm,{s:12.5,w:'Medium'}); T(s,hx,{f:M,s:11.5,c:'muted'}); }
T(cv,'Inter stands in for SF Pro and Segoe UI, JetBrains Mono for SF Mono, Barlow Condensed for SF Compressed numerals. Figma cannot render Apple or Microsoft system fonts in a shared file.',{s:13,c:'muted',x:80,y:1020,width:1400});
figma.viewport.scrollAndZoomIntoView([cv]);
return L.join(' | ');

})().then(r=>figma.closePlugin('restyled '+r)).catch(e=>figma.closePlugin('ERROR '+e.message+' '+(e.stack||'').split('\n').slice(0,2).join(' ')));