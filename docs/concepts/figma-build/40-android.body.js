// Material 3: Roboto, pill buttons, tonal containers, navigation bar with pill indicator. Crew day in Night, Board in Paper.
const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
UI='Roboto';
const sec=await section('Android · Material 3',0,2560,1180,1180,'Android 16  ·  Material 3','Crew day in Night Shift, Board in Paper  ·  Roboto, Roboto Mono role taken by JetBrains Mono, pill buttons, tonal containers');
function pixel(name,x,y,time){ const f=FR(sec,412,917,{bg:'canvas',r:40,x,y,name}); T(f,time,{s:14,w:'Medium',x:28,y:16}); E(f,12,'#000000',{x:200,y:16}); svgRaw(f,`<svg width="54" height="14" viewBox="0 0 54 14" xmlns="http://www.w3.org/2000/svg" fill="${ch('text')}"><path d="M2 12L12 2v10z"/><path d="M18 11a7 7 0 0112 0l-6 2z"/><rect x="36" y="2" width="16" height="10" rx="2.5"/></svg>`,54,14,'status').x=330; f.children[f.children.length-1].y=17; R(f,108,4,{bg:'text',r:2,x:152,y:902}); return f; }
function navbar(f,active){ const nb=AL(f,'HORIZONTAL',{w:412,h:80,bg:'surface',p:[12,8,16,8],just:'SPACE_AROUND',x:0,y:837,name:'Navigation bar'}); for(const [ic,l] of [['today','My day'],['board','Board'],['map','Map'],['chat','Team'],['person','Me']]){ const on=l===active; const it=AL(nb,'VERTICAL',{gap:4,align:'CENTER',w:64}); const ind=AL(it,'HORIZONTAL',{w:64,h:32,r:16,bg:on?'accent':null,bgo:on?0.22:null,just:'CENTER',align:'CENTER'}); I(ind,ic,22,on?'accent':'muted'); T(it,l,{s:12,w:on?'Bold':'Medium',c:on?'text':'muted'}); } }
const pill=(par,label,o={})=>{ const pt=onAccent(); const b=AL(par,'HORIZONTAL',{bg:o.filled?'accent':(o.tonal?'accent':null),bgo:o.tonal?0.18:null,stroke:o.outlined?'border':null,so:null,r:20,h:40,p:[0,o.icon?16:24,0,o.icon?16:24],gap:8,align:'CENTER',just:'CENTER',name:'M3 button/'+label}); if(o.outlined){ b.strokes=[paint('muted',0.6)]; } if(o.w==='fill') b.layoutSizingHorizontal='FILL'; if(o.icon) I(b,o.icon,18,o.filled?pt:(o.tonal?'accent':'text'),{sw:2}); T(b,label,{s:14,w:'Medium',c:o.filled?pt:(o.tonal?'accent':'text'),ls:1}); return b; };
const chip=(par,label,o={})=>{ const c=AL(par,'HORIZONTAL',{r:8,h:32,p:[0,12,0,o.icon||o.sel?8:12],gap:6,align:'CENTER',bg:o.sel?'accent':null,bgo:o.sel?0.18:null,name:'chip/'+label}); if(!o.sel){ c.strokes=[paint('muted',0.45)]; c.strokeWeight=1; c.strokeAlign='INSIDE'; } if(o.sel) I(c,'check',16,'accent',{sw:2}); else if(o.icon) I(c,o.icon,16,'muted'); T(c,label,{s:13,w:'Medium',c:o.sel?'accent':'text'}); return c; };
// CREW DAY · Night
THEME='night';
let f=pixel('Android / 01 Crew day · Night',80,160,'4:12');
let c=AL(f,'VERTICAL',{w:412,p:[8,16,0,16],gap:16,x:0,y:44,name:'content'});
let ab=AL(c,'HORIZONTAL',{w:'fill',h:56,gap:12,align:'CENTER',name:'Top app bar'}); const abt=AL(ab,'VERTICAL',{grow:true,gap:0}); T(abt,'My day',{s:22,w:'Regular'}); T(abt,'Tuesday, December 1',{s:13,c:'muted'}); avatar(ab,'DK',36,'active');
let sc=AL(c,'VERTICAL',{w:'fill',bg:'surface',r:16,p:16,gap:10,name:'Shift card · filled'});
let r1=AL(sc,'HORIZONTAL',{w:'fill',just:'SPACE_BETWEEN',align:'CENTER'}); badge(r1,'ON SITE','active'); T(r1,'Clocked in 03:58',{f:M,s:12,c:'muted'});
T(sc,'02:14:36',{s:57,w:'Regular',lh:64,ls:-1});
T(sc,'J-24228 · Coldwater Ridge Energy · 16-18-048-12W5',{f:M,s:11.5,c:'muted',fill:true});
let br=AL(sc,'HORIZONTAL',{w:'fill',gap:8}); pill(br,"I'm OK",{filled:true,icon:'check',w:'fill'}); pill(br,'Leave site',{outlined:true,icon:'nav',w:'fill'});
T(c,"What's going out",{s:14,w:'Medium',c:'accent'});
let lc=AL(c,'VERTICAL',{w:'fill',r:16,p:16,gap:12,name:'Load card · outlined'}); lc.strokes=[paint('muted',0.35)]; lc.strokeWeight=1; lc.strokeAlign='INSIDE';
let l1=AL(lc,'HORIZONTAL',{w:'fill',just:'SPACE_BETWEEN',align:'CENTER'}); let l1a=AL(l1,'HORIZONTAL',{gap:10,align:'CENTER'}); T(l1a,'J-24279',{f:M,s:15,w:'Bold',c:'accent'}); T(l1a,'Wed 07:00 · 8 h',{f:M,s:12.5,c:'muted'}); badge(l1,'SENT','scheduled');
let l2=AL(lc,'VERTICAL',{w:'fill',gap:2}); T(l2,'Coldwater Ridge Energy',{s:20,w:'Medium',fill:true}); T(l2,'Tank clean-out at the battery · 03-22-048-12W5',{s:14,c:'muted',fill:true});
let cw=AL(lc,'HORIZONTAL',{w:'fill',gap:8,name:'assist chips'}); cw.layoutWrap='WRAP'; cw.counterAxisSpacing=8; chip(cw,'V-105 Vac truck',{icon:'truck'}); chip(cw,'Hose 4 in × 2',{icon:'hose'}); chip(cw,'Spill kit',{icon:'box'}); chip(cw,'Jetter',{icon:'wrench'});
T(lc,'With Garrett C. · sent by dispatch 21:40',{s:13,c:'muted',fill:true});
let ac=AL(lc,'HORIZONTAL',{w:'fill',gap:8}); pill(ac,'Accept',{filled:true,icon:'check',w:'fill'}); pill(ac,'Change',{tonal:true,icon:'pencil',w:'fill'});
let fab=AL(f,'HORIZONTAL',{bg:'accent',r:16,h:56,p:[0,20,0,16],gap:12,align:'CENTER',x:252,y:761,name:'Extended FAB',fx:[{type:'DROP_SHADOW',color:{r:0,g:0,b:0,a:0.35},offset:{x:0,y:4},radius:12,spread:0,visible:true,blendMode:'NORMAL'}]}); I(fab,'camera',22,onAccent()); T(fab,'Capture',{s:15,w:'Medium',c:onAccent()});
navbar(f,'My day');
await f.screenshot({scale:0.6});
// BOARD · Paper
THEME='paper';
f=pixel('Android / 02 Board · Paper',612,160,'9:47');
c=AL(f,'VERTICAL',{w:412,p:[8,16,0,16],gap:14,x:0,y:44,name:'content'});
ab=AL(c,'HORIZONTAL',{w:'fill',h:56,gap:12,align:'CENTER',name:'Top app bar'}); const bt=AL(ab,'VERTICAL',{grow:true}); T(bt,'Board',{s:22}); T(bt,'Tuesday, December 1 · All yards',{s:13,c:'muted'}); I(ab,'search',22,'text'); I(ab,'filter',22,'text');
let fc=AL(c,'HORIZONTAL',{w:'fill',gap:8,clip:true,name:'Filter chips'}); chip(fc,'Trucks',{sel:true}); chip(fc,'Need a unit · 6'); chip(fc,'Down · 5'); chip(fc,'Crews');
let st=AL(c,'HORIZONTAL',{w:'fill',bg:'surface',r:16,p:[12,4],name:'Summary'}); for(const [n,l,col] of [['18','jobs','text'],['14/20','booked','text'],['6','need unit','standby'],['5','down','urgent']]){ const s=AL(st,'VERTICAL',{grow:true,align:'CENTER'}); T(s,n,{f:D,w:'SemiBold',s:30,c:col,lh:32}); T(s,l,{s:12,c:'muted'}); }
const list=AL(c,'VERTICAL',{w:'fill',bg:'surface',r:16,clip:true,name:'Truck list'});
for(const [u,j,cu,tm,who,a,b,col] of [['V-101','J-24222','Silverberry Resources','07:00–17:00','Mike B.',7,17,'active'],['HV-201','J-24216','Bluestem Petroleum','09:00–19:00','Travis N., Colton B.',9,19,'active'],['V-102','J-24226','Larch Hill Energy','13:00–19:00','Derek T.',13,19,'scheduled'],['HV-204','J-24223','Fireweed Oil & Gas','13:00–22:00','Evan K., Brianna D.',13,21,'scheduled'],['HV-202','Shop','Boom cylinder reseal, hoses','All day','',5,21,'urgent']]){
 const it=AL(list,'HORIZONTAL',{w:'fill',p:[12,16],gap:14,align:'CENTER',name:'list item/'+u}); side(it,'b');
 const lead=AL(it,'HORIZONTAL',{bg:col,bgo:0.16,r:20,w:40,h:40,just:'CENTER',align:'CENTER'}); I(lead,'truck',20,col);
 const tx=AL(it,'VERTICAL',{grow:true,gap:3}); const hl=AL(tx,'HORIZONTAL',{gap:8}); T(hl,u,{f:M,s:13,w:'Bold'}); T(hl,j,{f:M,s:12,c:col==='urgent'?'urgent':'accent',w:'Bold'}); T(tx,cu,{s:15,w:'Medium',fill:true}); T(tx,tm+(who?' · '+who:''),{s:12.5,c:'muted',fill:true});
 const tr=FR(tx,320,6,{bg:'well',r:3,fill:true,name:'day track 05–21'}); const bx=FR(tr,1,6,{bg:col,r:3,x:0,y:0}); bx.resize(Math.max(6,(b-a)/16*312),6); bx.x=(a-5)/16*312; }
navbar(f,'Board');
await f.screenshot({scale:0.6});
return {section:sec.id};
