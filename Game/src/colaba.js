import {T,group,Batch,glass,sign,label,pick,rng,pi,cos,sin} from './art.js'
import {finish} from './finish.js'
const iron=0x323332,oak=0x503528,bronze=0xab8150,cream=0xd2b996,soot=0x211e1c,black=0x151818
const brick=finish('brick'), timber=finish('teak'), tin=finish('metal'), plaster=finish('plaster')
const both=[-1,1],colorful=[0x994333,0xc68724,0x475965,0x326054,0xd7c297,0x67473e]
const fronts=[
 // business, Hindi, sign board, sign lettering, stucco, ground floor, upper floor layout, storeys
 ['DHARAVI CHAI','धारावी चाय','#66261c','#ffdd94',0xd5ae78,'chai',0,2],
 ['SAGAR HOTEL','सागर होटल','#244464','#e4d8bc',0xa2beb4,'hotel',1,3],
 ['KIRAN STORES','किरण स्टोर्स','#185353','#f4e2be',0xb89078,'fruit',2,2],
 ['RAJA TAXI','राजा टैक्सी','#db9a2e','#261c1d',0xc9c2b7,'garage',1,1],
 ['MASALA HOUSE','मसाला हाउस','#883721','#ffecc6',0xb5c0b1,'spice',3,3],
 ['REGAL','रीगल सिनेमा','#242e34','#ffc367',0xd7c5a6,'cinema',1,3],
 ['METRO BANK','मेट्रो बैंक','#214267','#eee5d9',0xc0ae8f,'bank',0,3],
 ['SHREE SWEETS','श्री गणेश मिठाई','#8a201c','#ffc247',0x97aba7,'chai',2,1],
 ['LUCKY CAFE','लकी कैफे','#19473b','#eadcaf',0xb67654,'hotel',0,2],
 ['BOMBAY FABRICS','बॉम्बे वस्त्र','#732633','#e4c08c',0xc78364,'silk',3,2],
 ['SUNRISE MART','सनराइज मार्ट','#244736','#ffffc9',0x9bada6,'fruit',1,2],
 ['INDIA AUTO','इंडिया ऑटो','#23406f','#ffce21',0xcba679,'garage',2,1]
]
function board(id){
 const [name,hi,bg,fg]=fronts[id]
 return label('colaba'+id,c=>{
  c.fillStyle=bg;c.fillRect(0,0,512,128)
  c.fillStyle=fg;c.strokeStyle=fg;c.lineWidth=2;c.textAlign='center'
  c.strokeRect(7,7,498,114)
  if(id%3===0||id===5){
   c.font='47px Hindi';c.fillText(hi,256,51,442)
   c.font='78px Sign';c.fillText(name,256,113,447)
   for(let i of [-1,1]){c.beginPath();c.moveTo(256+153*i,33);c.lineTo(256+227*i,33);c.stroke()}
  }else{
   c.font='82px Sign';c.fillText(name,256,75,467)
   c.font='35px Hindi';c.fillText(hi,256,109,406)
  }
  for(let i=0;i<1500;i++){
   c.fillStyle=i%4?'rgba(10,8,0,.13)':'rgba(255,252,234,.28)'
   c.fillRect(rng()*512,rng()*128,rng()*1.69,.51+rng())
  }
 })
}
function shutter(b,x,y,z,w,h,color){
 b.box(iron,x,y,z,w+.135,h+.15,.151)
 b.box(color,x,y,z+.106,w,h,.073)
 for(let i=0;i<21;i++)b.box(0x373937,x,y+h*(i-10)/21,z+.141,w,.013,.017)
 b.box(ink,x,y-h*.459,z+.153,w,.045,.067)
 b.box(iron,x,y-h*.331,z+.162,.17,.043,.067)
}
const ink=black
function canopy(b,x,y,w,color,kind){
 const pieces=kind===1?24:16
 for(let i=0;i<pieces;i++){
  const u=x+w*((i+.5)/pieces-.5),c=kind?i%2?color:0xbba380:color
  b.box(c,u,y-.2,.84,w/pieces,.056,1.951,.237)
  b.box(c,u,y-.531,1.774,w/pieces,.23,.026)
 }
 for(let d of both){
  const u=x+d*(w*.5-.096)
  b.line(iron,[u,y-.54,1.76],[u,y+.68,.11],.016)
  b.line(iron,[u,y-.535,1.776],[u,y-.559,.042],.022)
 }
 b.box(iron,x,y-.608,1.753,w,.04,.051)
}
function arch(b,x,y,z,r,c,depth){
 // Individually modelled radial stone voussoirs
 for(let k=0;k<16;k++){
  let a=(k+.5)*pi/16
  b.box(k%3?c:0xb69d7d,x+cos(a)*r,y+sin(a)*r,z,.17,2*r*.099,depth,0,0,a)
 }
 b.box(c,x,y+r,z+.029,.216,.331,depth+.11)
 for(let i of both){
  b.box(c,x+i*r,y-.728,z,.162,1.458,depth)
  b.box(c,x+i*r,y,z,.275,.116,depth+.05)
 }
}
function planters(b,x,y,z){
 b.tube(0x823a22,x,y+.134,z,.158,.277,9,1.28)
 b.tube(0x9d5838,x,y+.263,z,.221,.059,10)
 for(let i=0;i<12;i++){
  let a=i*2.399
  b.line(pick([0x40431b,0x3a6024,0x6d8536]),[x,y+.221,z],[x+.269*sin(a),y+.348+rng()*.39,z+.27*cos(a)],.061,4,.04)
 }
}
function arcade(b,wood,metal,g,id,w,y,j){
 const [, , , ,col,,mode]=fronts[id],height=3.159
 b.box(col,0,y+height/2,-.572,w,height,1.021)
 const veranda=mode===0||mode===3||(mode===1&&j===0)
 b.box(0x6f614d,0,y+.036,.146,w,.117,.528)
 b.box(cream,0,y+.138,.191,w,.11,.64)
 const count=mode===1?4:3
 const frame=[0x32473e,0x5e4030,0x25494b,0x4b2c22][mode]
 for(let i=0;i<count;i++){
  const x=(i-(count-1)/2)*(w-.541)/count
  const pane=pick([0x1a2b31,0x514338,0x142229,0x30312e])
  const rad=mode===0?.778:.683
  b.box(0x675447,x,y+1.479,-.021,rad*2+.142,2.304,.139)
  wood.box(frame,x,y+1.45,.049,rad*2,2.281,.186)
  g.box(pane,x,y+1.431,.144,2*rad-.162,2.074,.042)
  if(mode===0)arch(b,x,y+1.994,.208,rad,cream,.25)
  if(mode===2||mode===1){
   b.box(cream,x,y+2.742,.138,1.974,.166,.612)
   b.box(0x907d62,x,y+2.876,.179,1.819,.094,.389)
  }
  b.box(cream,x,y+.365,.134,rad*2+.27,.097,.525)
  for(let k=0;k<3;k++)wood.box(frame,x,y+.818+k*.526,.192,rad*2-.07,.034,.051)
  wood.box(frame,x,y+1.417,.185,.054,2.236,.06)
  if(mode!==1){
   for(let i of both){
    const closed=sin(id*13+j*7+x*23+i)>.67
    const u=x+i*rad*(closed?.481:1.32)
    wood.box(frame,u,y+1.438,closed?.29:.173,rad*.963,2.105,.103)
    for(let k=0;k<12;k++)metal.box(0x242824,u,y+.55+k*.16,closed?.35:.23,rad*.776,.058,.056,.38)
   }
  }
  if(veranda){
   for(let d of both)metal.line(iron,[x+.526*d,y-.356,.079],[x+.526*d,y+.012,.996],.038,6)
  }
 }
 if(veranda){
  const wide=mode===1?w*.672:w*.98
  b.box(0xc4b191,0,y+.117,.581,wide,.176,1.276)
  b.box(0x69594c,0,y+.148,1.228,wide,.053,.049)
  const rail=mode===3?0x4d3329:iron
  for(let r of [.308,.917,1.189])metal.box(rail,0,y+r,1.134,wide,.045,.055)
  for(let k=0;k<52;k++){
   metal.box(rail,(k/51-.5)*wide,y+.706,1.132,k%4?.018:.047,.97,.026)
  }
  if(mode===3||mode===0){
   for(let k=0;k<4;k++)wood.box(frame,(k/3-.5)*(wide-.16),y+1.63,1.063,.113,3.058,.107)
   for(let k=0;k<7;k++)wood.box(frame,0,y+2.412+k*.094,1.048,wide,.045,.067,.293)
  }
  if((id+j)%2===0){
   let offset=(rng()-.5)*3
   for(let n=-2;n<=2;n++){
    let c=pick(colorful),xx=offset+n*.756,h=.538+.496*rng()
    b.box(c,xx,y+1.186-h*.49,1.19,.682,h,.028,.024,.021)
    b.box(c,xx,y+1.187,1.143,.685,.03,.115)
   }
  }else for(let n=0;n<3;n++) planters(b,-wide*.38+n*.63,y+.204,.787)
 }
 if(mode===2||mode===1&&j===1){
  let x=mode===2?1.55:-2.4,z=.529
  b.box(0xc2bca7,x,y+2.12,z,.958,.623,.487)
  metal.tube(0x494749,x-.113,y+2.12,z+.241,.253,.051,18,1,pi/2)
  for(let j=0;j<11;j++)metal.box(0xb7b29f,x-.119,y+1.908+j*.041,z+.269,.43,.015,.028)
  metal.box(0x504c41,x+.317,y+2.121,z+.244,.153,.421,.032)
 }
}
function food(b,w,m,id,kind){
 const tea=kind==='chai',color=tea?0x76442d:0x624127
 w.box(color,1.727,.644,-.112,3.96,.938,1.135)
 b.box(0x8a806a,1.727,1.104,-.112,4.041,.1,1.213)
 if(tea){
  for(let j=0;j<3;j++){
   const x=.353+j*.721,h=.46+rng()*.38
   m.tube(0x877c63,x,1.159+h*.5,.115,.244,h,18,.923)
   m.tube(0xc4b698,x,1.151+h,.115,.246,.053,18,.66)
   m.tube(0x4a3c2c,x,1.216+h,.115,.044,.09,10)
   m.box(iron,x,1.279,.389,.06,.084,.107)
  }
  for(let j=0;j<9;j++)b.tube(0xbc7245,2.594+(j%3)*.164,1.228+Math.floor(j/3)*.106,.084,.065,.159,8,1.22)
  w.box(0x754534,-2.43,.606,.027,2.38,.103,.562)
  for(let d of both)w.box(woodColor,-2.43+d,.383,.013,.097,.546,.483)
 }else{
  for(let i=0;i<4;i++){
   const x=.285+i*.934
   w.box(0xaf8154,x,1.2,.006,.865,.206,.691,.207)
   let c=pick([0xeaa126,0xb53c20,0x719032,0xcf7640,0x689433])
   for(let j=0;j<21;j++)b.ball(c,x+(j%5-2)*.154,1.328+.15*(j>14?1:.23)+rng()*.068,(Math.floor(j/5)%3-1)*.164,.094,.091,.091)
  }
  for(let i=0;i<5;i++){
   const x=-3.67+i*.625
   b.tube(0xb49d76,x,.511,.136,.224,.692,9,1.236)
   b.tube(0x9e8356,x,.845,.136,.31,.063,9,.955)
   b.tube(pick(colorful),x,.967,.136,.269,.241,10,.066)
  }
 }
}
const woodColor=0x74462d
function shop(root,w,id){
 const b=new Batch(plaster),m=new Batch(tin),g=new Batch(glass),wood=new Batch(timber)
 const [name,hi,bg,fg,col,kind,mode,floors]=fronts[id]
 const tall=4.474+floors*3.159
 // A separate shop interior, stoop, recessed entrance and lintel for each business.
 b.box(0x483a2c,0,.152,-.686,w,.305,2.515)
 b.box(0x75634f,0,3.331,-.455,w,.182,2.389)
 b.box(0x251e1b,0,1.738,-1.51,w,3.29,.139)
 b.box(col,0,3.937,-.177,w,1.093,.533)
 for(let d of both){
  b.box(0x695344,d*(w*.5-.33),1.752,-.684,.643,3.51,1.909)
  b.box(col,d*(w*.5-.267),1.968,.261,.49,3.936,.448)
  b.box(0x78674e,d*(w*.5-.267),.56,.315,.508,1.116,.426)
 }
 const closed=kind==='garage',fancy=kind==='cinema'||kind==='bank'||kind==='hotel'
 if(closed){
  for(let i of both)shutter(m,i*w*.222,1.738,.047,w*.419,2.903,i<0?0x536165:0x70695c)
  for(let j=0;j<3;j++)m.tube(0x252629,2,.292+j*.232,.51,.51,.225,18)
 }else if(fancy){
  for(let i of [-1,0,1]){
   const x=i*2.692
   g.box(i?0x27383a:0x161918,x,1.557,-.885,2.598,2.612,.027)
   wood.box(oak,x,1.567,-.836,.08,2.83,.073)
   wood.box(oak,x,2.354,-.821,2.676,.059,.078)
   if(kind==='hotel')arch(b,x,1.812,.091,1.204,cream,.749)
  }
  for(let i of [-1.5,-.5,.5,1.5]){
   let x=i*2.716
   b.tube(cream,x,1.635,.146,.158,2.949,12,.867)
   b.box(0xab926f,x,.396,.149,.498,.522,.56)
   b.box(cream,x,3.041,.165,.473,.236,.545)
  }
  for(let i=0;i<3;i++)b.box(i%2?0x988270:0xaf9c83,0,.177+i*.055,.834-i*.253,3.14,.109,.319)
  for(let i of both)planters(b,i*1.967,.297,.253)
 }else{
  for(let i=-1;i<2;i++){
   const x=3.007*i
   wood.box(0x39271d,x,1.662,-1.243,2.826,2.58,.132)
   for(let j=0;j<4;j++){
    wood.box(0x6a4432,x,.83+j*.52,-1.038,2.821,.056,.502)
    for(let k=-3;k<4;k++){
     let h=.21+rng()*.18,u=x+k*.364,c=pick(colorful)
     b.box(c,u,.883+j*.52+h*.5,-1.045,.315,h,.315)
     b.box(0xd4be9b,u,.92+j*.52+h*.624,-.878,.223,.052,.015)
    }
   }
  }
  if(kind==='silk'){
   for(let k=0;k<18;k++){
    let x=(k<9?-4.146:1.205)+(k%9)*.336
    b.tube(pick(colorful),x,1.52,.029,.182,2.113+rng()*.426,10,.982,.107,0,.045)
    for(let j=0;j<3;j++)b.tube(bronze,x,.612+j*.067,-.071,.184,.029,10,1,.107)
   }
  }else food(b,wood,m,id,kind)
  for(let d of both)m.box(0xffe7ac,d*2.196,3.192,-.459,2.037,.049,.065)
 }
 if(!closed){
  const lightZ=fancy?2.185:1.901
  for(let k=-17;k<=17;k++){
   const t=k/17,h=3.084+.163*cos(t*pi*3)
   m.ball(k%4?0xffd590:0xffebac,t*(w-.601)*.5,h,lightZ,.026,.039,.026)
   if(k<17)m.line(0x43342c,[t*(w-.601)*.5,h,lightZ],[(t+1/17)*(w-.601)*.5,3.084+.163*cos((t+1/17)*pi*3),lightZ],.008,4)
  }
 }
 let sw=kind==='cinema'?6.3:mode===0?w*.788:mode===3?w*.943:w*.627
 let sz=kind==='hotel'?1.037:kind==='cinema'?1.76:.422
 let yy=kind==='cinema'?4.022:3.84
 if(fancy){
  b.box(cream,0,3.203,.969,w-.18,.28,2.167)
  m.box(0x725b41,0,3.216,2.068,w-.118,.078,.096)
 }else if(!closed)canopy(b,0,3.134,w-.326,[0x733a22,0x365344,0x415455,0x5c2720][mode],mode%2)
 m.box(oak,0,yy,sz-.119,sw+.112,1.074,.308)
 b.decal(board(id),0,yy,sz+.086,sw,1.022)
 for(let j=0;j<floors;j++)arcade(b,wood,m,g,id,w,4.458+3.159*j,j)
 if(kind==='cinema'){
  for(let k=-2;k<=2;k++)b.box(cream,k*.288,9.189,.452,.208,11.682-.702*Math.abs(k),.926)
  b.box(0x30434c,0,6.369,1.021,2.222,4.592,.396)
  b.decal(sign('1930','#303b3f','#e8b663','1930'),0,6.419,1.229,2.218,.758)
 }
 b.box(cream,0,tall,-.018,w,.25,1.037)
 b.box(col,0,tall+.397,-.177,w,.638,.316)
 b.box(0x947957,0,tall+.74,-.2,w,.116,.532)
 for(let side of both)b.box(col,side*(w*.5-.067),tall-.85,-1.037,.122,3.296,2.014)
 const u=-w*.478
 m.tube(0x46413b,u,tall*.5,.54,.078,tall,8)
 for(let k=0;k<6;k++)m.tube(iron,u,1.398+k*1.624,.54,.099,.147,8)
 m.box(0x75675a,u,1.679,.625,.282,.589,.189)
 if(kind==='hotel'||kind==='garage'||kind==='silk'){
  m.box(iron,u+.403,5.124,1.042,.138,1.702,1.856)
  for(let i of both)b.decal(sign('wing'+name,bg,fg,name.split(' ')[0],hi),u+.403+i*.073,5.124,1.04,1.802,1.664,i*pi*.5)
 }
 b.finish(root);wood.finish(root);g.finish(root);m.finish(root)
}
export {shop}
