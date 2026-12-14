// A seeded leaf atlas and branching meshes. Each species has its own branching habit.
import {T,scene,group,canvas,Batch,V,pi,sin,cos,rng,pick,sign} from '../Game/src/art'
import {instance} from '../Game/src/architecture'
import {park,river,closest,roads,along,blocked} from '../Game/src/atlas.mjs'
import {finish} from '../Game/src/finish'
function atlas(){
 const g=canvas(1024,1024)
 for(let kind=0;kind<4;kind++){
  g.save();g.translate(256+(kind%2)*512,498+(kind>>1)*512)
  function twig(length,depth){
   g.strokeStyle='#59422c';g.lineWidth=depth*1.3+1
   g.beginPath();g.moveTo(0,0);g.lineTo(0,-length);g.stroke()
   for(let j=1;j<=7;j++){
    g.save();g.translate(0,-length*j/7)
    g.rotate((j%2?-1:1)*(.37+rng()*.91)*(j===7?.34:1))
    if(depth>0)twig(length*(.36+rng()*.26),depth-1)
    else{
     const l=(kind===2?49:23)*(rng()*.56+.77),w=l*[.275,.463,.16,.36][kind]
     g.fillStyle='hsl('+(58+rng()*41)+', '+(27+rng()*31)+'%, '+(23+rng()*39)+'%)'
     g.beginPath();g.moveTo(0,0);g.bezierCurveTo(-w,-l*.4,-w*.75,-l*.7,0,-l)
     g.bezierCurveTo(w*.54,-l*.86,w,-l*.31,0,0);g.fill()
     g.strokeStyle='#d1c1887f';g.lineWidth=1.4;g.beginPath();g.moveTo(0,0);g.lineTo(0,-l*.89);g.stroke()
    }
    g.restore()
   }
  }
  for(let i=-2;i<=2;i++){
   g.save();g.rotate(i*.31);twig((i===0?211:159)+rng()*18,2);g.restore()
  }
  g.restore()
 }
 window.branches=g.canvas.toDataURL()
}
function tree(o,kind){
 const b=new Batch(finish('teak')),leaves=new Batch(),card=new T.PlaneGeometry()
 const uv=card.attributes.uv
 for(let i=0;i<4;i++)uv.setXY(i,(uv.getX(i)+kind%2)*.5,(uv.getY(i)+1-(kind>>1))*.5)
 const bark=()=>pick([0x635244,0x4d443c,0x534536,0x685845])
 const fig=kind===1,narrow=kind===2,low=kind===3
 const radius=fig?.42:low?.15:.236
 const H=narrow?7.6:2.25+rng()*1.15
 const crown=[4.88,4.01,.79,3.96][kind]
 const lean=.76*rng()-.38
 b.form(bark(),[[-.14,radius*1.75,radius*1.5],[.6,radius,radius,lean*.2,0],[H*.78,.71*radius,.85*radius,lean*.72,.24],[H,.61*radius,.61*radius,lean,0]],11,.144)
 for(let i=0;i<10;i++)b.line(bark(),[lean*.2,.49,0],[(.35+radius*2)*cos(i*2.4),-.15,(.36+radius*1.62)*sin(i*2.4)],radius*.59,6,.1)
 const n=narrow?29:14
 for(let j=0;j<n;j++){
  const angle=j*2.399+rng()*.41
  const y=narrow?1.26+j*.236:H*(.52+rng()*.48)
  const spread=narrow?crown*(1.-j*.019):crown*(.18+rng()*.82)
  const A=[lean*y/H,y-.14,0],B=[lean+cos(angle)*spread*.48,y+(narrow?.36:1+rng()*1.08),sin(angle)*spread*.52]
  const C=[lean+cos(angle)*spread,B[1]+(narrow?.17:1.86-spread*.285+rng()),sin(angle)*spread]
  const w=narrow?.052:radius*(.33+rng()*.25)
  b.line(bark(),A,B,w,7,.65);b.line(bark(),B,C,w*.65,5,.38)
  if(fig&&j%2===0)for(let t=0;t<5;t++){
   const r=rng(),m=B.map((v,i)=>v*r+C[i]*(1-r))
   b.line(bark(),m,[m[0]+rng()*.3,rng()<.21?0:m[1]*rng(),m[2]],.027,5,.43)
  }
  for(let k=0;k<(narrow?3:7);k++){
   const dir=angle+2.399*k,R=narrow?.25:.26+rng()*1.03
   const D=[C[0]+cos(dir)*R,C[1]+rng()*(narrow?.26:1.45),C[2]+sin(dir)*R]
   b.line(bark(),C,D,narrow?.022:.041,4,.27)
   for(let t=0;t<3;t++){
    const h=(narrow?.87:1.75)*(.73+rng()*.52),rot=dir+t*2.1
    const tilt=narrow?2.68: .51+rng()*1.81
    const shade=(.63+.43*rng())*(low?.76:1)
    const col=new T.Color(shade,shade,shade*(kind===3?1.29:1))
    leaves.add(card,col,...V(...D).add(V(sin(rot)*sin(tilt),cos(tilt),cos(rot)*sin(tilt)).multiplyScalar(h*.4)).toArray(),h,h,1,tilt,rot,rng()*.53,1)
   }
  }
 }
 b.finish(o)
 leaves.finish(o).children[0].material=finish('branches')
}
export function plant(stands){
 atlas()
 for(const o of [...scene.children])if(o.isMesh&&o.geometry.type==='ShapeGeometry')scene.remove(o)
 const soil=new Batch(finish('undergrowth'))
 for(let z=-32;z<28;z+=1.4)for(let x=-70;x<103;x+=1.4){
  if(park(x,z)&&closest(x,z,true).gap>.34&&river(x,z)>.4)
   soil.box(0x516132,x,-.081,z,1.42,.117,1.42)
 }
 for(let i=0;i<1560;i++){
  const x=-60+150*rng(),z=-27+54*rng()
  if(!park(x,z)||river(x,z)<.7||closest(x,z,true).gap<1.45||Math.abs(z+.143*x+5)<1.1)continue
  const k=(i%5===0?.32:.185)*rng()
  for(let j=0;j<6;j++)soil.tube(pick([0x828449,0x92995b,0x536f47]),x+.22*sin(j),k,z+.22*cos(j),.069,2.7*k,3,.05,.43,j)
 }
 soil.finish(scene)
 for(const [x,z,h] of stands){
  const type=park(x,z)?(river(x,z)<3.85?3:rng()<.31?1:0):rng()<.72?2:0
  const obj=instance(scene,'native'+type+'-'+Math.floor(rng()*4),o=>tree(o,type),x,0,z,rng()*6.28)
  const size=h/7
  obj.scale.set(size*(type===2?1:.83),size,size)
 }
 const mess=new Batch(),droppings=new Batch(finish('grime'))
 for(const road of roads){
  if(road.z<36||road.v<22||road.x>73)continue
  for(let i=0;i<road.len*.34;i++){
   const [x,z]=along(road,rng()*road.len,(rng()<.5?-1:1)*(road.width*.5-.27+rng()*1.24))
   if(blocked(x,z,.13))continue
   const a=rng()*6.28
   if(rng()<.41){
    const r=.095+rng()*.118
    for(let j=0;j<8;j++){
     const q=r*(.35+.55*rng())
     droppings.ball(pick([0x42301d,0x4d3823,0x513926,0x392b19]),x+r*cos(j)*.67,.026+rng()*.029,z+r*sin(j)*.72,q,.042+rng()*.024,q*.782,0,.04,a+j,.07)
    }
   }else{
    for(let j=0;j<6;j++)mess.box(pick([0x524737,0x89795e,0xac9578,0xc9ba97,0x6f6358,0x685947]),x+rng()*.63,.027,z+rng()*.63,.04+rng()*.178,.012,.085,0,a+j)
   }
  }
 }
 mess.finish(scene);droppings.finish(scene)
}
// Original Varanasi-inspired stepped embankment. World units are metres.
export function ghats(){
 const scene=new T.Group(),b=new Batch(finish('aged')),d=new Batch(),w=new Batch(finish('teak')),m=new Batch(finish('ironSheet'))
 const ivory=0xe7c79c
 for(let i=0;i<16;i++){
  const z=i*11-82.5,H=6+rng()*14
  const color=pick([0xcca570,0xd7a168,0xbb7150,0xbd9b77,0xd69d5d,0xe0c496,0x9e513c])
  for(let j=0;j<15;j++)b.box(pick([0xa68261,0xc19b74,0xad875f]),-j*.71-.355,j*.198-.153,z,.715,.316,11)
  b.box(color,-13.34,1.21,z,5.4,3.13,11)
  b.box(color,-20.13,2+H*.5,z,8.45,H,10.95)
  b.box(ivory,-20.13,H+2,z,8.91,.33,11.25)
  for(let y=4.06;y<H+1.16;y+=3.08){
   const over=rng()>.42
   b.box(ivory,-15.94,y+1.11,z,.39,.198,10.91)
   for(let k=-2;k<=2;k++){
    let v=z+2.058*k
    w.box(0x372521,-15.81,y,v,.17,1.81,1.28)
    d.tube(0x39271e,-15.803,y+.88,v,.638,.18,18,1,0,0,pi/2)
    b.box(ivory,-15.63,y+1.57,v,.62,.17,1.71)
    for(let s of [-1,1])b.tube(color,-15.58,y,v+s*.69,.112,2.07,9,.76)
    if(over){
     b.box(color,-15.3,y-.86,v,1.56,.22,2.11)
     w.box(0x744633,-14.534,y-.085,v,.14,.103,2.1)
     for(let t=-3;t<=3;t++)w.tube(0x734937,-14.57,y-.46,v+t*.28,.037,.77,5)
    }
   }
  }
  if(i%3===0){
   const x=-12.16
   for(let j=0;j<15;j++){
    const r=1.764-.096*j
    b.tube(j%2?ivory:color,x,6.15+.42*j,z,r,.55,12,.92)
    for(let k=0;k<8;k++)b.tube(color,x+cos(k*pi*.25)*r,6.1+.42*j,z+sin(k*pi*.25)*r,.14,.62,6,.69)
   }
   b.tube(color,x,4.39,z,1.72,3.2,8)
   d.tube(0xc28d42,x,13.14,z,.048,2.79)
   d.box(0xd64d20,x,14,z+.76,.034,.77,1.51)
  }else{
   m.box(0x9d573e,-14.75,5.38,z,2.59,.086,6.28,0,0,-.2)
   for(let j=0;j<2;j++)w.tube(0x42382c,-13.68,3.99,z+2.9*(j*2-1),.07,2.58)
  }
  if(i%2===1)instance(scene,'BanyanGhat'+i%3,o=>tree(o,1),-12.58,2.75,z+3.52,0)
  for(let j=0;j<2;j++){
   const x=.51+rng()*1.81+(j===1?7*rng():0)
   const v=z-2.75+j*5.5
   w.at(x,.16,v,rng()*.37,()=>{
    const hue=pick([0x853f21,0x196766,0xc67733,0x6d4a2f,0x43332d])
    for(let k=-6;k<=6;k++){
     const zz=k*.375,r=.776-.016*k*k
     w.box(0x91603a,0,.09,zz,r*2,.092,.39)
     for(let s of [-1,1]){
      w.box(hue,s*r,.176+.004*k*k,zz,.082,.43,.41,0,-s*.078*k)
      w.box(ivory,s*r,.39+.004*k*k,zz,.092,.059,.41,0,-s*.078*k)
     }
     if(k%4===0)w.box(0xcd9951,0,.338,zz,r*2,.074,.37)
    }
   })
  }
 }
 for(const s of [-1,1])b.box(0x937453,-7.96,2.61,88*s,17,5.21,.55)
 for(let i=0;i<108;i++)instance(scene,'opposite'+i%5,o=>tree(o,i%2),88+rng()*14,-.45,i*2-108,rng()*6)
 b.box(0x998565,104,-.41,0,37,1.31,240)
 for(let k=-30;k<=30;k++){
  const t=k*.236+2
  w.box(0x99774d,10,.42,t,21,.23,.223)
  if(k%5===0)for(let i=1;i<=19;i+=3)w.tube(0x664834,i,0,t,.093,1.1)
 }
 const sludge=new Batch(finish('grime')),scraps=new Batch(finish('flotsam'))
 const plastic=[0x587970,0x613f34,0x864934,0xd3be93,0x3a554b,0xa67234,0xb46827,0x3a3230,0x806b44,0x5f613e]
 for(let i=0;i<1090;i++){
  let z=rng()*173-86.5
  if(Math.abs(z-2)<7.7)continue
  let x=-.14-rng()**2*6.4,y=.012+Math.floor(-x/.71)*.198
  if(rng()<.59){
   const a=x,sz=.068+rng()*.111
   for(let t=0;t<7;t++)sludge.ball(pick([0x5a3d26,0x624731,0x422c14,0x382318]),a+cos(t)*sz*.76,y+rng()*.046,z+sin(t)*sz,sz*(.56+rng()*.47),.046+rng()*.04,sz*.81,0,0,t)
  }else for(let t=0;t<5;t++){
    d.box(pick(plastic),x+.136*sin(t),y+.03,z+.46*cos(t),.145,.032,.189,rng()*.24,t,.09)
    if(!t)d.tube(pick(plastic),x,y+.09,z,.066,.293,7,.83,1.43,rng()*pi)
  }
  if(i%3===0)sludge.ball(0x514122,x,y-.012,z,.31,.032,.53,0)
  const v=.48+rng()**2*9.18
  for(let t=0;t<6;t++){
   const X=v+.42*sin(t),Z=z+.36*cos(t)
   if(t===0)scraps.tube(pick(plastic),X,.044,Z,.063,.345,8,.78,pi*.42,rng()*6)
   else if(t===1)scraps.ball(0x3c3023,X,.016,Z,.18,.063,.107)
   else scraps.box(pick(plastic),X,.041,Z,.086+rng()*.22,.025,.139,rng()*.155,t,.11)
  }
 }
 for(let i=0;i<30;i++){
  const z=rng()*165-82.5
  b.box(0x362a23,-.08,.013,z,.36,.167,.94)
  for(let k=0;k<18;k++){
   const x=-rng()*1.5-.24
   d.ball(pick(plastic),x,.171+Math.floor(-x/.71)*.198,z-.95+rng()*1.9,.136,.189,.222,1,.15,k)
  }
 }
 for(let kit of [b,d,w,m,sludge,scraps])kit.finish(scene)
 return scene
}
