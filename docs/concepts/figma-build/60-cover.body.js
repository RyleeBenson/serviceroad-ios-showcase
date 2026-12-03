// Cover page: title card with platform index and token swatches.
THEME='night';
const cv=FR(figma.currentPage,1920,1080,{bg:'canvas',x:0,y:0,name:'Cover'}); cv.x=0; cv.y=-1300;
svgRaw(cv,'<svg width="1920" height="1080" viewBox="0 0 1920 1080" xmlns="http://www.w3.org/2000/svg" fill="none" stroke="#A29D95" stroke-opacity="0.07"><path d="M0 270H1920M0 540H1920M0 810H1920M480 0V1080M960 0V1080M1440 0V1080" stroke-dasharray="3 6"/></svg>',1920,1080,'DLS grid');
const c=AL(cv,'VERTICAL',{w:1760,p:0,gap:28,x:80,y:96});
kicker(c,'Northbound Field Services  ·  sample data  ·  December 2026');
T(c,'Service Road',{s:120,w:'Bold',ls:-4,lh:120});
T(c,'App concepts for iOS, macOS, Windows and Android.',{s:40,w:'Medium',c:'muted',ls:-1});
const idx=AL(c,'HORIZONTAL',{w:'fill',gap:16,p:[40,0,0,0]});
for(const [p,d] of [['iOS 26','Crew day and load card, Live Activity and Dynamic Island, Board, facility listing, Channels, Dossier'],['macOS 26','Command center: Division Rail, Lineup, The Wire and Standby, Ops Chat and Audit'],['Windows 11','The same command center in Fluent, in Paper for a bright field office'],['Android 16','Crew day and Board in Material 3'],['Renders','Gemini mood renders of each platform in use']]){ const k=AL(idx,'VERTICAL',{grow:true,bg:'surface',stroke:'border',r:14,p:20,gap:8}); T(k,p,{s:20,w:'Semibold'}); T(k,d,{s:14,c:'muted',lh:20,fill:true}); }
const sw=AL(c,'HORIZONTAL',{gap:10,p:[24,0,0,0]});
for(const [n,h] of [['Canvas','#0F131A'],['Surface','#181E29'],['Well','#0B0E14'],['Text','#F2EEE8'],['Muted','#A29D95'],['Copper','#C87533'],['Active','#10B981'],['Scheduled','#3B82F6'],['Urgent','#D93829'],['Standby','#D97706'],['Paper','#F4F1EA'],['Paper copper','#9E551E']]){ const s=AL(sw,'VERTICAL',{gap:6}); const r=R(s,96,56,{bg:h,r:8}); r.strokes=[{type:'SOLID',color:{r:1,g:1,b:1},opacity:0.1}]; T(s,n,{s:12,w:'Medium'}); T(s,h,{f:M,s:11,c:'muted'}); }
T(cv,'Inter stands in for SF Pro and Segoe UI, JetBrains Mono for SF Mono, Barlow Condensed for SF Compressed numerals. Figma cannot render Apple or Microsoft system fonts in a shared file.',{s:13,c:'muted',x:80,y:1020,width:1400});
await cv.screenshot({scale:0.5});
return {cover:cv.id};
