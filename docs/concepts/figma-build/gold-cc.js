// 4-column command center: Division Rail · Lineup · The Wire & Standby · Ops Chat & Audit.
// idiom 'mac' (Night Shift, unified toolbar, traffic lights) or 'win' (Paper, Mica title bar, caption buttons, Fluent nav).
function commandCenter(par, x, y, idiom){
 const mac=idiom==='mac'; const W=mac?1512:1440, H=mac?982:900, TH=mac?52:44;
 const RAIL=mac?236:248, WIRE=330, CHAT=300, LINE=W-RAIL-WIRE-CHAT;
 const win=FR(par,W,H,{bg:'canvas',r:mac?12:8,x,y,name:THEME==='gold'?'macOS / Command center · Light gold':(mac?'macOS / Command center · Night Shift':'Windows 11 / Command center · Paper')});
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
