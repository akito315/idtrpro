import {Batch,paint,group,shadow,glass,sign,label,pi,sin,cos} from './art.js'
const ink=0x161821,iron=0x303135,rubber=0x19191c,steel=0xbcb7a7,yellow=0xffb305,red=0xf33617,white=0xfff8dd,window=0x172c37
const sides=[-1,1]
function wheel(b,x,y,z,r){
 const w=r*.593
 b.tube(rubber,x,y,z,r,w,28,1,0,0,pi/2)
 for(let i of sides){
  if(x*i<0)continue
  const at=(color,offset,sz)=>b.tube(color,x+i*(.5*w+offset),y,z,r*sz,.01,24,1,0,0,pi/2)
  at(iron,.002,.851);at(rubber,.007,.782);at(steel,.014,.624);at(0x27272a,.019,.551)
  for(let j=0;j<6;j++)b.box(steel,x+i*(.5*w+.025),y,z,.014,.04,r*1.124,pi*j/6)
  at(steel,.03,.218);at(iron,.036,.089)
 }
}
const licence=()=>sign('lic','#ffbe29','#171b20','MH 02 7624')
const prototypes=new Map()
function buildVehicle(parent,id,make){
 if(!prototypes.has(id)){
  const p=group(parent)
  make(p);p.name=id
  prototypes.set(id,p)
  return p
 }
 const p=prototypes.get(id).clone()
 p.position.set(0,0,0);p.rotation.set(0,0,0);parent.add(p)
 return p
}
export function car(parent,c=white){
 return buildVehicle(parent,'Sedan '+c,p=>{
 const b=new Batch(paint),g=new Batch(glass)
 b.soft(c,0,.613,0,1.863,.69,4.41,.144)
 b.soft(ink,0,.339,0,1.809,.193,4.365,.124)
 b.soft(c,0,.94,-.935,1.789,.134,2.022,.147,.04)
 b.soft(c,0,.965,1.457,1.79,.158,1.099,.151)
 g.form(window,[[.932,.873,1.484,0,.172,.223],[1.101,.84,1.343,0,.206,.205],[1.447,.716,.876,0,.204,.26]],32)
 b.soft(c,0,1.456,.214,1.414,.099,1.779,.195)
 for(let i of sides){
  for(let j of sides){
   wheel(b,.879*i,.333,1.298*j,.335)
   b.line(c,[i*.79,.977,.171+1.388*j],[i*.675,1.454,.21+.825*j],.055,8)
   b.box(steel,i*.934,.865,.544*j,.021,.039,.17)
   b.soft(j===1?red:white,i*.627,.816,j*2.13,.512,.166,.159,.198)
  }
  b.box(iron,i*.933,.671,.05,.015,.533,.02)
  b.line(ink,[i*.872,.92,.046],[i*.732,1.465,.046],.045,8)
  b.box(steel,i*.935,.454,0,.009,.031,1.993)
  b.soft(iron,i*.964,1.013,-.976,.214,.126,.195,.248)
  b.soft(ink,0,.657,2.204*i,.675,.204,.042,.152)
  b.decal(licence(),0,.65,2.23*i,.474,.122,i>0?0:pi)
  if(i===-1)for(let j=0;j<5;j++)b.box(steel,0,.464+j*.029,-2.212,1.32,.015,.034)
 }
 g.finish(p);b.finish(p);shadow(p,3.24,5.79)
 })
}
function hornArt(){
 return label('livery',c=>{
  c.textAlign='center'
  for(let i of sides){
   for(let j=0;j<12;j++){
    c.fillStyle=j%3?'#ffb627':'#ff8151'
    c.beginPath();c.arc(256+i*(48+j*15),100+9*sin(j*.5),3.75,0,2*pi);c.fill()
   }
  }
  c.font='88px Sign';c.fillStyle='#f8c15c'
  c.fillText('HORN',110,85,175);c.fillText('PLEASE',394,85,195)
  c.fillStyle='#ea5034';c.font='72px Sign';c.fillText('OK',243,88,86)
 })
}
export function auto(parent){
 return buildVehicle(parent,'Kaali Peeli',p=>{
 const b=new Batch(paint),g=new Batch(glass)
 b.soft(0x0e1216,0,.333,.085,1.32,.142,2.19,.084)
 b.soft(0x171b20,0,.716,.906,1.416,.784,.748,.115)
 b.soft(0x151a1e,0,.726,-.886,1.225,.669,.515,.174)
 b.soft(yellow,0,1.077,-.926,1.286,.246,.459,.154)
 // Tensioned gold hood. Rib, piping and outer rolled seam have separate geometry.
 b.form(yellow,[[1.608,.692,1.085,0,.12,.14],[1.656,.701,1.102,0,.12,.14],[1.768,.679,1.068,0,.12,.159],[1.836,.609,1.027,0,.12,.18],[1.86,.49,.866,0,.12,.2]],44,.005)
 b.form(yellow,[[1.017,.699,.228,0,1.031,.233],[1.221,.692,.246,0,.993,.218],[1.479,.688,.267,0,.951,.194],[1.67,.681,.296,0,.902,.224]],36,.004)
 b.soft(0x28221b,0,1.395,1.209,.759,.369,.062,.238,.101)
 g.soft(window,0,1.391,1.228,.712,.325,.042,.227,.101)
 b.soft(ink,0,1.079,1.268,1.303,.071,.016,.078)
 b.soft(ink,0,1.638,1.203,1.271,.028,.021,.154)
 b.soft(iron,0,1.653,1.205,1.245,.017,.023,.131)
 b.soft(0x131519,0,.701,1.283,.898,.551,.042,.059)
 b.decal(hornArt(),0,.717,1.31,.873,.225)
 b.box(ink,0,.388,1.244,1.424,.115,.145)
 b.box(steel,0,.338,1.263,1.452,.032,.114)
 b.decal(licence(),0,.431,1.322,.493,.151)
 for(let i of sides){
  for(let j=0;j<4;j++){
   b.soft(iron,i*.233,.862+j*.044,1.313,.254,.03,.032,.137)
   b.box(steel,i*.233,.871+j*.044,1.332,.234,.005,.005)
  }
  b.soft(iron,.572*i,.714,1.266,.184,.37,.077,.154)
  b.soft(0xaf1812,.572*i,.697,1.304,.144,.183,.039,.147)
  b.soft(0xff8514,.572*i,.841,1.304,.144,.073,.041,.139)
  b.soft(0xffe0b9,.572*i,.56,1.304,.144,.046,.039,.139)
  for(let j=0;j<5;j++)b.box(0xff4425,.572*i,.628+j*.031,1.325,.131,.004,.006)
  b.box(0xb99955,.584*i,.954,1.28,.115,.016,.023)
  b.box(ink,i*.55,.246,1.159,.26,.264,.028)
  b.box(yellow,i*.707,.969,.884,.019,.04,.679)
  b.soft(0x17191d,i*.681,.593,.833,.09,.117,.813,.111)
  b.line(iron,[i*.621,.392,-.757],[i*.648,1.664,-.797],.037,10)
  b.line(ink,[i*.662,.411,-.083],[i*.684,1.664,-.083],.026,10)
  b.line(yellow,[i*.59,1.125,-1.106],[i*.56,1.667,-.851],.053,10)
  b.line(steel,[i*.622,.377,-.808],[i*.637,.4,.584],.018)
  b.line(steel,[i*.531,1.197,-.991],[i*.762,1.423,-.878],.014)
  b.ball(ink,i*.762,1.461,-.88,.087,.103,.051,1)
  b.ball(steel,i*.762,1.461,-.862,.078,.09,.051,1)
  b.tube(steel,.413*i,.781,-1.142,.118,.051,16,1,pi/2)
  b.tube(white,.413*i,.781,-1.177,.096,.044,16,1,pi/2)
  b.box(0xff7722,.482*i,1.069,-1.162,.18,.067,.029)
  wheel(b,.615*i,.257,.803,.259)
 }
 g.soft(window,0,1.394,-.989,1.166,.634,.042,.073,.431)
 b.line(ink,[0,1.185,-1.115],[.417,1.422,-1.004],.016)
 b.decal(licence(),0,1.071,-1.166,.404,.105,pi)
 b.soft(0x6c4736,0,.783,.496,1.23,.137,.514,.21)
 b.soft(0x412f27,0,.991,.664,1.233,.458,.14,.19,.11)
 b.soft(0x312423,0,.742,-.433,.644,.123,.433,.223)
 b.soft(0x392925,0,.976,-.24,.621,.416,.103,.142,.088)
 b.tube(iron,0,.65,-.863,.069,.927)
 b.box(ink,0,1.023,-.789,.671,.033,.044)
 b.ball(0x303032,0,.515,-1.203,.171,.086,.284,1)
 wheel(b,0,.256,-1.18,.255)
 b.finish(p);g.finish(p);shadow(p,2.634,4.155)
 })
}
