// Additional geometry for the native edition. All units are metres.
import {Batch,glass,group,pi,sign,scene,cos,sin,paint,rng,pick} from '../Game/src/art'
import {lots,roads,along,closest,river} from '../Game/src/atlas.mjs'
import {blocks} from '../Game/src/city'
import {finish} from '../Game/src/finish'
const steel=0x333639,brass=0xab8250,sand=0xded1b8,white=0xe1dcc7
const sheet=finish('ironSheet'),stucco=finish('aged'),trim=finish('trim')
const sides=[-1,1]
function terrace(obj,w,d,h,i,low){
 const roof=new Batch(sheet),wall=new Batch(stucco),metal=new Batch(trim)
 const side=i%2?1:-1,wx=w*(.31+.22*rng()),dx=d*(.48+.31*rng()),x=side*(w*.43-wx*.5),z=(rng()-.64)*(d-dx)
 const top=h+1.72+rng()*1.14
 const color=pick([0x9f684e,0xa59375,0xc1875f,0xb0aba0,0x96634d,0x657779])
 if(i%5!==1){
  wall.box(color,x,(top+h)/2,z,wx,top-h,dx)
  wall.box(0x383535,x,top-.95,z+dx/2,wx*.44,1.01,.094)
  for(let j=-2;j<=2;j++)metal.box(steel,x+.081*wx*j,top-.95,z+dx/2+.06,.028,1.1,.032)
  for(const s of sides)metal.box(steel,x+s*wx*.47,top-.566,z, .083,1.736,dx+.98)
  if(low){
   roof.box(pick([0x777779,0x81614a,0x6b7f7d]),x,top+.19,z,wx+.633,.1,dx+.96,.1)
   if(i%4===2)metal.box(0x16537c,x+.27,top+.288,z+.161,wx*.71,.064,dx+.69,.11,.067)
  }else{
   wall.box(0xd6b892,x,top+.102,z,wx+.49,.213,dx+.41)
   wall.box(0x644e38,x,top+.25,z,wx+.32,.124,dx+.29)
  }
 }
 // Parapets, rusty exterior drains, water connections and projecting window hoods.
 for(const s of sides){
  if(!low)wall.box(color,0,h+.274,s*(d/2-.09),w,.624,.18)
  metal.tube(s>0?0x858779:0x626052,s*(w/2-.225),h*.5,-d/2-.14,.059,h+.26,8)
  for(let j=0;j<h;j+=1.863)metal.box(steel,s*(w/2-.225),j+.09,-d/2-.074,.199,.067,.259)
  metal.line(0x4f4540,[s*(w/2-.225),h,-d/2-.14],[s*(w/2-.225),h+.49,-d/2+.26],.066)
  for(let j=0;j<2;j++){
   const pt=t=>[s*(w/2+.21),h*.57+j*.094-.5*sin(t*pi),d*(t-.5)]
   for(let k=0;k<10;k++)metal.line(0x191817,pt(k/10),pt((k+1)/10),.013)
  }
 }
 if(i%3!==0){
  const xx=-side*w*.34
  for(const s of sides)metal.tube(steel,xx+.39*s,h+.77,d*.29,.022,1.58,6)
  for(let k=0;k<5;k++)metal.box(0x575d69,xx,h+1.155+k*.105,d*.29-.416+k*.19,.964,.045,.218,-.51)
  metal.tube(0xb3b3a3,xx,h+1.74,d*.29-.57,.231,1.22,12,1,0,0,pi/2)
 }
 if(!low&&i%2){
  const xx=w*.5+.393
  for(let k=0;k<17;k++){
   const z=(.34-k*.041)*d,y=.18+k*.183
   metal.box(0x524a3d,xx,y,z,.886,.092,.351)
   metal.tube(steel,xx+.403,y+.452,z,.021,.963,5)
  }
  metal.line(steel,[xx+.403,1.12,.34*d],[xx+.403,4.074,-.316*d],.041)
  metal.box(steel,xx,3.13,-.395*d,.98,.13,d*.17)
  wall.box(0x40544d,w*.5,4.26,-.35*d,.129,2.27,1.32)
 }
 if(low){
  const c=pick([0x24495d,0x556557,0x624538,0x823c29,0x227380])
  const length=w*.83
  for(let j=0;j<11;j++){
   const u=(j+.5)/11
   metal.box(c,(u-.5)*length,2.69-.114*sin(u*pi),d/2+.816,length/11+.02,.063,1.572,.171,0,.039*sin(j))
   metal.box(c,(u-.5)*length,2.454-.114*sin(u*pi),d/2+1.58,length/11+.02,.209,.025,.1)
  }
  for(let s of sides)metal.line(steel,[s*length*.45,2.137,d/2],[s*length*.45,2.58,d/2+1.447],.023)
 }
 wall.finish(obj);metal.finish(obj);roof.finish(obj)
}
function tower(obj,w,d,h,id){
 const g=new Batch(glass),frame=new Batch(trim),b=new Batch()
 const bronze=id%3===0?brass:0x525c62,cladding=id%2?white:0xb0b5b4
 // Curved office pavilions on different setbacks above the podium.
 const height=3.28,levels=2+id%6,rx=w*.45,rz=d*.456
 for(let i=0;i<levels;i++){
  const y=h+.8+i*height,r=1-Math.max(0,i-levels+3)*.073
  const x=.055*w*sin(id+i*.4)
  const row=(y,w)=>[y,rx*r*w,rz*r*w,x,0,.69]
  g.form(id%2?0x376074:0x305564,[row(y,1),row(y+height,1)],32)
  frame.form(cladding,[row(y,1.045),row(y+.275,1.045)],32)
  frame.form(bronze,[row(y+2.61,1.012),row(y+2.7,1.012)],32)
  for(let j=0;j<32;j++){
   const a=j*pi/16,p=t=>Math.sign(t)*Math.abs(t)**.69
   frame.box(bronze,x+rx*r*p(sin(a)),y+1.66,rz*r*p(cos(a)),.078,3.34,.167,0,a)
  }
 }
 const top=h+levels*height+.82
 frame.box(0x8c8c83,0,top,0,w*.63,.512,d*.61)
 if(id%2)frame.box(0x686862,-w*.14,top+1.214,0,w*.33,2.61,d*.42)
 if(id%3!==1){
  // bowed sunshades, run around the corner of the existing glass wall
  for(let k=0;k<Math.floor(h/3.383);k++){
   const y=k*3.383+3.22
   const l=.4*w+.24*w*sin(k*.573+id)
   for(let i=0;i<10;i++){
    const a=(i+.5)*pi/20
    b.box(cladding,w*.5-2.23+sin(a)*3.05,y,d*.5-1.49+cos(a)*3.09,.555,.188,.89,0,a)
   }
   frame.box(cladding,w*.5-2.23-l*.5,y,d*.5+1.6,l,.19,.885)
   frame.box(bronze,w*.5-2.23-l*.5,y-.13,d*.5+1.6,l,.085,.876)
  }
 }
 for(const s of sides){
  b.tube(0xb9ad98,w*.445*s,h*.5,d*.5+.283,.33,h+.8,16)
  frame.tube(bronze,w*.445*s,h*.5,d*.5+.606,.062,h+.68,10)
 }
 frame.finish(obj);b.finish(obj);g.finish(obj)
}
export function nativeDetail(){
 const ground=new Batch(),cord=new Batch(trim)
 for(const [i,o] of lots.entries()){
  if(o.kind===3)continue
  const obj=blocks[i],w=2*o.w,d=2*o.d,h=obj.userData.h
  if(o.kind===2)tower(obj,w,d,h,i)
  else terrace(obj,w,d,h,i,o.kind===1)
 }
 // Narrow occupied trading frontage around the starting street.
 for(let side of sides){
  for(let i=0;i<6;i++){
   const z=18+i*10.3+side*1.71
   if(Math.abs(z-56)<3||Math.abs(z-27)<3)continue
   const x=side*(6.94+.48*rng())
   ground.at(x,0,z,-side*pi/2,()=>{
    const tint=pick([0xb8783a,0xcaa462,0x2f5e5c,0x874735])
    for(let t=-2;t<=2;t++){
     const u=t*.538,y=.47+.088*rng()
     for(let s of sides){
      ground.box(tint,u+s*.25,y*.5,0,.041,y,.69)
      for(let j=0;j<4;j++)ground.box(tint,u,y*(j+.5)/4,s*.32,.53,y*.21,.028)
     }
     ground.box(0x413325,u,y-.08,0,.49,.071,.68)
     for(let j=0;j<17;j++)ground.ball(pick([0xb54421,0xe38026,0x9c9c33,0xdbba52]),u+.197*sin(j*3.765),y+.05+.06*cos(j*3.654),.236*cos(j*4.035),.083,.074,.091)
    }
    for(let s of sides)ground.tube(steel,s*1.51,1.127,0,.024,2.334)
    for(let k=0;k<12;k++)ground.box(k%2?0xe6d0a3:tint,(k-5.5)*.274,2.406,0,.276,.021,1.58,.063)
    ground.decal(sign('front'+i,'#722918','#fff3c6',['SHANTI','SURIYA','ANAND','FRESH LIME','BOMBAY','TULSI'][i],['फूल','मसाले','केले','नींबू पानी','फल','चाय'][i]),0,2.273,.782,1.974,.489)
   })
  }
  for(let i=0;i<4;i++){
   const z0=16+i*18
   for(let k=0;k<4;k++){
    const point=t=>[side*(6.967+.116*k+.29*sin(4*t)),6.82-.084*k-(1.48+.169*k)*sin(pi*t),z0+t*18]
    for(let l=0;l<16;l++)cord.line(0x171b1e,point(l/16),point((l+1)/16),.021,5)
   }
   cord.tube(0x524339,6.95*side,3.5,z0,.087,7)
   cord.box(0x473e33,6.95*side,6.72,z0,1.3,.1,.128)
   cord.box(0x494f4b,6.95*side,1.92,z0,.251,.546,.447)
  }
 }
 ground.finish(scene);cord.finish(scene)
}
