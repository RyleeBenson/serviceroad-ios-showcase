// Liquid Glass study: darker canvas, translucent glossy panels over a marbled backdrop, lighter glossy display type.
(async()=>{
const log=[];
const page=figma.root.children.find(p=>p.name==='Concepts'); await figma.setCurrentPageAsync(page);
const vars=await figma.variables.getLocalVariablesAsync('COLOR'); const vid=n=>vars.find(v=>v.name===n)?.id;
const ID={canvas:vid('night/canvas'),surface:vid('night/surface'),well:vid('night/well'),accent:vid('night/accent')};
const W=(a)=>({r:1,g:1,b:1,a}); const C=(h,a=1)=>({r:parseInt(h.slice(1,3),16)/255,g:parseInt(h.slice(3,5),16)/255,b:parseInt(h.slice(5,7),16)/255,a});
const V=[[0,1,0],[-1,0,1]]; // top -> bottom
const lin=(stops,t=V)=>({type:'GRADIENT_LINEAR',gradientTransform:t,gradientStops:stops.map(([p,c])=>({position:p,color:c}))});
await figma.loadFontAsync({family:'Inter',style:'Medium'}); await figma.loadFontAsync({family:'Inter',style:'Regular'}); await figma.loadFontAsync({family:'Barlow Condensed',style:'Medium'});

// 0. fix clipped Place buttons on the original command centers
for (const t of page.findAll(n=>n.type==='FRAME'&&n.name.startsWith('ticket/'))){ const fb=t.children[t.children.length-1]; if(fb.type!=='FRAME'||fb.children.length<4) continue; const b=fb.children[0]; t.insertChild(t.children.length-1,b); fb.children[0].remove(); fb.primaryAxisAlignItems='MAX'; }
log.push('place fix');
// 1. crew-day text that collapsed to zero width when SF Pro was swapped for Inter
for (const fr of page.findAll(n=>n.type==='FRAME'&&n.name.startsWith('iOS /'))){
 for (const t of fr.findAllWithCriteria({types:['TEXT']})){ if(t.width<60 && t.characters.length>12 && t.parent.layoutMode && t.parent.layoutMode!=='NONE'){ await figma.loadFontAsync(t.fontName); const pw=t.parent.width-t.parent.paddingLeft-t.parent.paddingRight; t.layoutSizingHorizontal='FIXED'; t.textAutoResize='HEIGHT'; t.resize(Math.max(60,pw),t.height); t.textAutoResize='HEIGHT'; log.push('w='+Math.round(t.width)+' pw='+Math.round(t.parent.width)); } }
}


const bound=(p)=>p&&p.boundVariables&&p.boundVariables.color&&p.boundVariables.color.id;
async function glassify(root,{marble}={}){
 const fonts=new Set(); for(const t of root.findAllWithCriteria({types:['TEXT']})) fonts.add(JSON.stringify(t.fontName));
 for(const f of fonts) await figma.loadFontAsync(JSON.parse(f));
 const all=[root,...root.findAll(()=>true)];
 for(const n of all){
  if(!('fills' in n)||!Array.isArray(n.fills)||!n.fills.length) continue;
  const id=bound(n.fills[0]);
  if(n.type==='TEXT'){
   if(n.fontSize>=22){ // glossy, lighter display type
    
    if(id!==ID.accent) n.fills=[lin([[0,C('#FFFFFF')],[0.55,C('#F2EEE8')],[1,C('#CFC8BD')]])];
   }
   continue;
  }
  if(id===ID.canvas){ n.fills=[{type:'SOLID',color:C('#05070A')}]; continue; }
  if(id===ID.surface || (n.name&&n.name.startsWith('Tab bar'))){
   n.fills=[{type:'SOLID',color:C('#0E1218'),opacity:0.94},lin([[0,W(0.06)],[0.35,W(0.0)],[1,W(0.0)]])];
   n.strokes=[lin([[0,W(0.20)],[0.4,W(0.07)],[1,W(0.07)]])]; n.strokeWeight=1; n.strokeAlign='INSIDE';
   n.effects=[{type:'BACKGROUND_BLUR',blurType:'NORMAL',radius:20,visible:true},{type:'INNER_SHADOW',color:W(0.10),offset:{x:0,y:1},radius:0,spread:0,visible:true,blendMode:'NORMAL'},{type:'DROP_SHADOW',color:{r:0,g:0,b:0,a:0.55},offset:{x:0,y:18},radius:44,spread:-8,visible:true,blendMode:'NORMAL'}];
   continue; }
  if(id===ID.well){ n.fills=[{type:'SOLID',color:{r:1,g:1,b:1},opacity:0.035}]; continue; }
  if(id===ID.accent && n.type!=='VECTOR'){ // glossy copper
   n.fills=[lin([[0,C('#D98A47')],[0.55,C('#C87533')],[1,C('#A65D27')]])];
   n.effects=[{type:'INNER_SHADOW',color:W(0.22),offset:{x:0,y:1},radius:0,spread:0,visible:true,blendMode:'NORMAL'},{type:'DROP_SHADOW',color:{r:0,g:0,b:0,a:0.4},offset:{x:0,y:4},radius:10,spread:-2,visible:true,blendMode:'NORMAL'}];
  }
 }
 if(marble){ // marbled backdrop: soft blurred pools + hairline veins, under everything
  const w=root.width,h=root.height; const g=figma.createFrame(); g.name='Marbled backdrop'; g.resize(w,h); g.fills=[]; g.clipsContent=true; root.insertChild(0,g); g.x=0; g.y=0;
  const pool=(x,y,d,col,a,blur)=>{const e=figma.createEllipse(); e.resize(d,d*0.7); e.x=x; e.y=y; e.fills=[{type:'SOLID',color:C(col),opacity:a}]; e.effects=[{type:'LAYER_BLUR',blurType:'NORMAL',radius:blur,visible:true}]; g.appendChild(e); e.rotation=-18;};
  pool(-0.2*w,0.05*h,0.95*w,'#C87533',0.10,Math.max(60,w*0.13));
  pool(0.35*w,0.38*h,0.95*w,'#2B4466',0.28,Math.max(70,w*0.14));
  pool(-0.15*w,0.7*h,0.8*w,'#6B3F22',0.14,Math.max(60,w*0.12)); pool(0.6*w,0.75*h,0.5*w,'#0E1622',0.9,Math.max(40,w*0.08));
  pool(0.55*w,-0.12*h,0.5*w,'#F2EEE8',0.0,Math.max(80,w*0.12));
  let p=''; for(let i=0;i<14;i++){ const y0=(i/14)*h*1.2-0.1*h; p+=`<path d="M${-0.1*w} ${y0} C ${0.25*w} ${y0-0.12*h*(i%3)}, ${0.55*w} ${y0+0.18*h}, ${1.1*w} ${y0-0.05*h}" stroke-width="${i%4===0?1.2:0.6}" stroke-opacity="${i%4===0?0.16:0.07}"/>`; }
  const veins=figma.createNodeFromSvg(`<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" xmlns="http://www.w3.org/2000/svg" fill="none" stroke="#F2EEE8">${p}</svg>`); veins.name='veins'; veins.fills=[]; veins.remove();
 }
}

// study section
let sec=page.children.find(n=>n.type==='SECTION'&&n.name==='Direction · Liquid Glass study'); if(sec) sec.remove();
sec=figma.createSection(); sec.name='Direction · Liquid Glass study'; sec.x=0; sec.y=3900; sec.resizeWithoutConstraints(2900,1260); sec.fills=[{type:'SOLID',color:C('#030405')}];
const lbl=async(t,x,y,s=34,c='#F2EEE8')=>{const n=figma.createText(); n.fontName={family:'Inter',style:'Medium'}; n.characters=t; n.fontSize=s; n.fills=[{type:'SOLID',color:C(c)}]; sec.appendChild(n); n.x=x; n.y=y; return n;};
await lbl('Direction study  ·  darker, solid glass, quiet depth',80,44);
await lbl('Left: current crew day.  Middle and right: near-black, mostly solid glass panels with a soft top sheen, original weights.',80,96,15,'#A29D95');
const crew=await figma.getNodeByIdAsync('4:5');
const before=crew.clone(); sec.appendChild(before); before.x=80; before.y=180;
const after=crew.clone(); sec.appendChild(after); after.x=560; after.y=180; after.name='iOS / 01 Crew day · Liquid Glass';
await glassify(after,{marble:true});
const mac=page.findOne(n=>n.type==='FRAME'&&n.name==='macOS / Command center · Night Shift');
if(mac){ const m=mac.clone(); sec.appendChild(m); m.x=1100; m.y=180; m.name='macOS / Command center · Liquid Glass'; m.resize(1512,982); await glassify(m,{marble:true}); m.rescale(1712/1512*0.0+1); }
figma.viewport.scrollAndZoomIntoView([sec]);
log.push('study built');
figma.closePlugin(log.join(' · '));
})().catch(e=>figma.closePlugin('ERROR '+e.message));
