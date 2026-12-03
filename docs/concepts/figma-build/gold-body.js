const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
THEME='gold';
const old=page.children.find(n=>n.type==='SECTION'&&n.name==='Direction · Light gold'); if(old) old.remove();
const sec=await section('Direction · Light gold',0,5300,3200,2500,'Direction study  ·  off-white and gold','Warm paper base, champagne gold used sparingly, solid normal-weight type. New: every job saves and branches like a git repo.',true);
const lift=(n,strong)=>{ n.effects=[{type:'DROP_SHADOW',color:{r:0.24,g:0.18,b:0.08,a:strong?0.10:0.05},offset:{x:0,y:1},radius:2,spread:0,visible:true,blendMode:'NORMAL'},{type:'DROP_SHADOW',color:{r:0.24,g:0.18,b:0.08,a:strong?0.10:0.06},offset:{x:0,y:10},radius:28,spread:-6,visible:true,blendMode:'NORMAL'}]; };
const card=(par,o={})=>{ const c=AL(par,'VERTICAL',{w:'fill',bg:'surface',stroke:'border',r:o.r||20,p:o.p||18,gap:o.gap||12,name:o.name}); lift(c); return c; };
function phone(name,x,y,time){ const f=FR(sec,402,874,{bg:'canvas',r:56,x,y,name}); lift(f,true);
 T(f,time,{s:17,w:'Semibold',x:50,y:16});
 svgRaw(f,`<svg width="78" height="14" viewBox="0 0 78 14" xmlns="http://www.w3.org/2000/svg" fill="#16140F"><rect x="0" y="9" width="3.2" height="4.5" rx="1"/><rect x="5" y="6.5" width="3.2" height="7" rx="1"/><rect x="10" y="4" width="3.2" height="9.5" rx="1"/><rect x="15" y="1" width="3.2" height="12.5" rx="1"/><path d="M31 3.2c2.6 0 5 1 6.8 2.7l1.3-1.3A11.3 11.3 0 0031 1.3c-3.1 0-6 1.2-8.1 3.3l1.3 1.3A9.6 9.6 0 0131 3.2zm0 3.6c1.6 0 3.1.6 4.2 1.7l1.3-1.3a7.7 7.7 0 00-11 0l1.3 1.3A5.9 5.9 0 0131 6.8zm0 3.5c.7 0 1.3.3 1.8.7L31 12.8 29.2 11c.5-.4 1.1-.7 1.8-.7z"/><rect x="47" y="1.5" width="25" height="11.5" rx="3.5" fill="none" stroke="#16140F" stroke-opacity="0.4"/><rect x="49" y="3.5" width="17" height="7.5" rx="2"/></svg>`,78,14,'status').x=304; f.children[f.children.length-1].y=20;
 R(f,126,37,{bg:'#000000',r:19,x:138,y:11,name:'Dynamic Island'}); R(f,140,5,{bg:'#16140F',r:3,x:131,y:861}); return f; }
function tabbar(f,active){ const bar=AL(f,'HORIZONTAL',{bg:'surface',stroke:'border',r:32,w:370,h:64,p:6,just:'SPACE_BETWEEN',align:'CENTER',x:16,y:788,name:'Tab bar'}); lift(bar,true);
 for(const [ic,lb] of [['today','Today'],['board','Board'],['map','Map'],['chat','Channels'],['more','More']]){ const on=lb===active; const t=AL(bar,'VERTICAL',{gap:2,align:'CENTER',just:'CENTER',r:26,w:70,h:52,bg:on?'well':null,name:'tab/'+lb}); I(t,ic,22,on?'accent':'muted'); T(t,lb,{s:10.5,w:on?'Semibold':'Medium',c:on?'accent':'muted'}); } }
const ids=[];
// ---------- 1 iOS crew day
let f=phone('iOS / Crew day · Light gold',80,180,'4:12'); ids.push(f.id);
let c=AL(f,'VERTICAL',{w:402,p:[12,16,120,16],gap:16,x:0,y:54,name:'content'});
let hd=AL(c,'HORIZONTAL',{w:'fill',just:'SPACE_BETWEEN',align:'CENTER'}); let hl=AL(hd,'VERTICAL',{gap:4}); kicker(hl,'Tuesday · December 1'); T(hl,'Morning, Dale',{s:34,w:'Bold',ls:-2});
let av=AL(hd,'HORIZONTAL',{bg:'surface',stroke:'border',r:21,w:42,h:42,just:'CENTER',align:'CENTER'}); T(av,'DK',{s:15,w:'Semibold',c:'accent'});
let sc=card(c,{name:'Shift clock'});
let r1=AL(sc,'HORIZONTAL',{w:'fill',just:'SPACE_BETWEEN',align:'CENTER'}); badge(r1,'ON SITE','active'); T(r1,'Clocked in 03:58',{f:M,s:12.5,c:'muted'});
T(sc,'02:14:36',{f:D,s:68,w:'SemiBold',lh:70});
T(sc,'J-24228 · Coldwater Ridge Energy · 16-18-048-12W5',{f:M,s:12,c:'muted',fill:true});
let br=AL(sc,'HORIZONTAL',{w:'fill',gap:10}); btn(br,"I'm OK",{primary:true,icon:'check',w:'fill',h:50,r:14}); btn(br,'Leave site',{icon:'nav',w:'fill',h:50,r:14});
kicker(c,"What's going out");
let lc=card(c,{name:'Load card'});
let l1=AL(lc,'HORIZONTAL',{w:'fill',just:'SPACE_BETWEEN',align:'CENTER'}); let l1a=AL(l1,'HORIZONTAL',{gap:10,align:'CENTER'}); T(l1a,'J-24279',{f:M,s:15,w:'Bold',c:'accent'}); T(l1a,'Wed 07:00 · 8 h',{f:M,s:13,c:'muted'}); badge(l1,'SENT','scheduled');
let l2=AL(lc,'VERTICAL',{w:'fill',gap:3}); T(l2,'Coldwater Ridge Energy',{s:20,w:'Semibold',fill:true}); T(l2,'Tank clean-out at the battery · 03-22-048-12W5',{s:14.5,c:'muted',fill:true});
R(lc,10,1,{bg:'border',bgo:0.10,fill:true});
for(const [ic,a,b] of [['truck','V-105 · Vac truck','Kenworth T880'],['hose','Suction hose, 4 in','× 2'],['box','Spill kit','× 1'],['wrench','Jetter attachment','× 1']]){ const row=AL(lc,'HORIZONTAL',{w:'fill',gap:10,align:'CENTER'}); I(row,ic,18,'muted'); T(row,a,{s:15.5,w:ic==='truck'?'Semibold':'Regular',grow:true}); T(row,b,{f:M,s:12.5,c:'muted'}); }
let ab=AL(lc,'HORIZONTAL',{w:'fill',gap:10}); btn(ab,'Accept',{primary:true,icon:'check',w:'fill',h:50,r:14}); btn(ab,'Change',{icon:'pencil',w:'fill',h:50,r:14});
tabbar(f,'Today');
// ---------- 2 iOS job page: History + branch
f=phone('iOS / Job · History and branches',562,180,'21:58'); ids.push(f.id);
c=AL(f,'VERTICAL',{w:402,p:[8,16,120,16],gap:14,x:0,y:54,name:'content'});
let nav=AL(c,'HORIZONTAL',{w:'fill',gap:8,align:'CENTER'}); I(nav,'chevL',24,'accent'); T(nav,'Board',{s:16,c:'accent',grow:true}); I(nav,'more',22,'text');
let jt=AL(c,'VERTICAL',{w:'fill',gap:4}); T(jt,'J-24279',{f:M,s:14,w:'Bold',c:'accent'}); T(jt,'Coldwater Ridge Energy',{s:28,w:'Bold',ls:-1.5,fill:true}); T(jt,'Tank clean-out at the battery · Wed 07:00',{s:15,c:'muted',fill:true});
let seg=AL(c,'HORIZONTAL',{w:'fill',bg:'well',r:12,p:3,gap:3}); for(const [s,on] of [['Details',0],['Crew',0],['History',1],['Files',0]]){ const o=AL(seg,'HORIZONTAL',{grow:true,h:34,r:9,bg:on?'surface':null,just:'CENTER',align:'CENTER',gap:6}); if(on) lift(o); T(o,s,{s:13.5,w:on?'Semibold':'Medium',c:on?'text':'muted'}); }
let bc=card(c,{name:'Branch card',gap:10}); bc.strokes=[paint('gold')]; bc.strokeWeight=1.5;
let bh=AL(bc,'HORIZONTAL',{w:'fill',gap:8,align:'CENTER'}); I(bh,'branch',18,'accent'); T(bh,'reschedule-thu',{f:M,s:14,w:'Bold',c:'accent',grow:true}); badge(bh,'NOT LIVE','standby',false);
T(bc,'Erin L. drafted a change · 2 edits · 21:55',{s:13.5,c:'muted',fill:true});
for(const [k,a,b] of [['Start','Wed 07:00','Thu 06:30'],['Unit','V-105','V-106']]){ const r=AL(bc,'HORIZONTAL',{w:'fill',bg:'well',r:10,p:[10,12],gap:10,align:'CENTER'}); T(r,k,{f:M,s:12,c:'muted',w:'Medium'}); AL(r,'HORIZONTAL',{grow:true}); T(r,a,{f:M,s:13.5,c:'muted'}); I(r,'arrowR',14,'muted'); T(r,b,{f:M,s:13.5,w:'Bold'}); }
let bb=AL(bc,'HORIZONTAL',{w:'fill',gap:10}); btn(bb,'Review and merge',{primary:true,icon:'merge',w:'fill',h:46,r:12,s:15}); btn(bb,'Discard',{h:46,r:12,s:15});
kicker(c,'History · main · 7 versions');
let hist=card(c,{name:'Version history',gap:0,p:[6,16]});
const vers=[['a3f9c2','Garrett C. accepted the load','21:52','active'],['91be07','Sent to crew','Erin L. · 21:40','scheduled'],['5d2e1a','Added jetter attachment','Erin L. · 21:31',null],['c07f44','V-105 assigned (suggested, confirmed by Erin L.)','21:18',null],['e81b3d','Quote Q-1182 accepted','Coldwater Ridge · 16:02',null]];
vers.forEach(([hsh,msg,who,col],i)=>{ const r=AL(hist,'HORIZONTAL',{w:'fill',p:[11,0],gap:12}); if(i<vers.length-1) side(r,'b');
 const dot=AL(r,'VERTICAL',{w:14,align:'CENTER',p:[4,0,0,0]}); E(dot,10,col||'gold');
 const tx=AL(r,'VERTICAL',{grow:true,gap:2}); T(tx,msg,{s:14.5,w:'Medium',fill:true}); T(tx,who,{s:12.5,c:'muted',fill:true}); T(r,hsh,{f:M,s:11.5,c:'muted'}); });
tabbar(f,'Board');
// ---------- 3 macOS compare and merge
const MW=1500, MH=940;
const w=FR(sec,MW,MH,{bg:'canvas',r:12,x:1044,y:180,name:'macOS / Job compare and merge · Light gold'}); w.strokes=[paint('border',0.12)]; w.strokeWeight=1; lift(w,true);
const tb=AL(w,'HORIZONTAL',{w:MW,h:52,p:[0,18],gap:12,align:'CENTER',x:0,y:0,bg:'surface'}); side(tb,'b','border',0.10);
const tl=AL(tb,'HORIZONTAL',{gap:8}); for(const cc of ['#FF5F57','#FEBC2E','#28C840']) E(tl,12,cc);
AL(tb,'HORIZONTAL',{w:40}); const tt=AL(tb,'VERTICAL',{grow:true}); T(tt,'J-24279 · Coldwater Ridge Energy',{s:13.5,w:'Semibold'}); T(tt,'Compare branch with live',{s:11.5,c:'muted'});
btn(tb,'Request change',{h:32,r:8,s:13,px:12}); btn(tb,'Merge into live',{primary:true,icon:'merge',is:15,h:32,r:8,s:13,px:14});
const body=AL(w,'HORIZONTAL',{w:MW,h:MH-52,x:0,y:52});
// branches rail
const rail=AL(body,'VERTICAL',{w:260,h:'fill',bg:'well',p:[18,14],gap:8}); side(rail,'r','border',0.10); kicker(rail,'Branches');
for(const [n,who,meta,on,live] of [['main','Live job','7 versions',0,1],['reschedule-thu','Erin L.','2 edits · 21:55',1,0],['add-second-unit','Derek T.','1 edit · 20:12',0,0]]){ const b=AL(rail,'VERTICAL',{w:'fill',r:12,p:[12,12],gap:3,bg:on?'surface':null}); if(on){ b.strokes=[paint('gold')]; b.strokeWeight=1.5; lift(b);} const h1=AL(b,'HORIZONTAL',{w:'fill',gap:8,align:'CENTER'}); I(h1,live?'history':'branch',15,live?'text':'accent'); T(h1,n,{f:M,s:13,w:'Bold',c:live?'text':'accent',grow:true}); if(live) badge(h1,'LIVE','active'); T(b,who+' · '+meta,{s:12,c:'muted'}); }
AL(rail,'VERTICAL',{w:'fill',h:'fill'}); T(rail,'Branches never touch the live job, the crew or the customer until someone merges them.',{s:12,c:'muted',lh:17,fill:true});
// compare
const cmp=AL(body,'VERTICAL',{grow:true,h:'fill',p:[22,24],gap:14});
const ch2=AL(cmp,'HORIZONTAL',{w:'fill',gap:16,align:'CENTER'}); T(ch2,'Changes',{s:22,w:'Bold',ls:-1}); badge(ch2,'2 FIELDS','standby',false); AL(ch2,'HORIZONTAL',{grow:true}); T(ch2,'main  a3f9c2   ←   reschedule-thu  7c11d0',{f:M,s:12,c:'muted'});
const cols=AL(cmp,'HORIZONTAL',{w:'fill',gap:14});
const colA=card(cols,{gap:0,p:0,name:'Live'}); colA.layoutSizingHorizontal='FIXED'; colA.layoutGrow=1;
const colB=card(cols,{gap:0,p:0,name:'Branch'}); colB.layoutSizingHorizontal='FIXED'; colB.layoutGrow=1; colB.strokes=[paint('gold')]; colB.strokeWeight=1.5;
const head=(col,t,s)=>{ const h=AL(col,'HORIZONTAL',{w:'fill',p:[14,16],gap:8,align:'CENTER'}); side(h,'b','border',0.10); T(h,t,{s:14,w:'Semibold',grow:true}); T(h,s,{f:M,s:11.5,c:'muted'}); };
head(colA,'Live · main','a3f9c2'); head(colB,'Branch · reschedule-thu','7c11d0');
const rows=[['Customer','Coldwater Ridge Energy','Coldwater Ridge Energy',0],['Site','03-22-048-12W5','03-22-048-12W5',0],['Start','Wed Dec 2 · 07:00','Thu Dec 3 · 06:30',1],['Duration','8 h','8 h',0],['Unit','V-105 · Kenworth T880','V-106 · Mack Granite',1],['Crew','Garrett C.','Garrett C.',0],['Load','Hose ×2, spill kit, jetter','Hose ×2, spill kit, jetter',0]];
for(const [k,a,b,chg] of rows){ for(const [col,v,isB] of [[colA,a,0],[colB,b,1]]){ const r=AL(col,'HORIZONTAL',{w:'fill',p:[12,16],gap:12,align:'CENTER',bg:chg?(isB?'#F6EBD3':'#F3EFE8'):null}); side(r,'b','border',0.06); T(r,k,{f:M,s:11.5,c:'muted',w:'Medium'}).resize(80,16); const t=T(r,v,{s:14.5,w:chg&&isB?'Semibold':'Regular',c:chg&&!isB?'muted':'text',grow:true}); if(chg&&!isB) t.textDecoration='STRIKETHROUGH'; } }
// checks rail
const chk=AL(body,'VERTICAL',{w:340,h:'fill',p:[22,20],gap:12,bg:'surface'}); side(chk,'l','border',0.10);
T(chk,'Before merging',{s:17,w:'Semibold'});
for(const [ok,t,s] of [[1,'V-106 is free Thursday','06:30–14:30, back from shop Nov 28'],[1,'Garrett C. is available','No overlap; H2S and First Aid valid'],[0,'Tell the customer','Draft ready: new start Thu 06:30'],[0,'Tell the crew','Garrett C. gets the change to accept']]){ const r=AL(chk,'HORIZONTAL',{w:'fill',bg:'canvas',r:12,p:[12,12],gap:10}); const ic=AL(r,'HORIZONTAL',{w:24,h:24,r:12,bg:ok?'active':'gold',bgo:0.16,just:'CENTER',align:'CENTER'}); I(ic,ok?'check':'send',13,ok?'active':'accent',{sw:2.2}); const tx=AL(r,'VERTICAL',{grow:true,gap:2}); T(tx,t,{s:14,w:'Medium',fill:true}); T(tx,s,{s:12.5,c:'muted',fill:true}); }
AL(chk,'VERTICAL',{w:'fill',h:'fill'});
T(chk,'Merging saves version 8 on main and keeps the branch in history. Nothing is sent until you press Merge.',{s:12.5,c:'muted',lh:18,fill:true});
btn(chk,'Merge into live',{primary:true,icon:'merge',w:'fill',h:48,r:12});
ids.push(w.id);
// ---------- 4 macOS command center, light gold
const cw=commandCenter(sec,80,1180,'mac'); ids.push(cw.id);
figma.viewport.scrollAndZoomIntoView([sec]);
return {ids};
