import {scene,T,V,Batch,group,pick,rng,sign,pi,sin,cos,abs,road,glass,paint,shadow} from './art'
import {market,kiosks} from './market'
import {instance,dharavi,malabar} from './architecture'
import {shop} from './colaba'
import {finish,night} from './finish'
import {garden,palm,skyline,debris} from './landscape'
import {X,Z,roads,along,park,rect,intersects,register,river,closest,lots,rivers,ribbons,green,district,nodes,blocked} from './atlas.mjs'
export const blocks=[],lampPoints=[]
const sides=[-1,1],iron=0x343035,tin=finish('metal'),sand=finish('plaster')
const foundation=new Batch(sand),streetKit=new Batch(),lanes=new Batch(road),banks=new Batch()
const angle=r=>Math.atan2(r.dx,r.dz)
const lampKit=new Batch(paint)
function lamp(x,z,a){
 lampKit.at(x,0,z,a,()=>{
  lampKit.tube(iron,0,3.26,0,.078,6.52,9,.58)
  lampKit.tube(iron,0,.35,0,.15,.7)
  lampKit.line(iron,[0,6.45,0],[0,7.05,1.52],.05)
  lampKit.box(iron,0,7.11,1.58,.41,.17,1.06)
  lampKit.box(0xfff9c9,0,7,1.58,.31,.081,.98)
  lampPoints.push(V(x+sin(a)*1.58,6.66,z+cos(a)*1.58))
 })
}
function fence(x,z,len,a,high=false){
 const h=high?2.31:.63
 banks.box(high?0x937f67:0xab9d8a,x,h*.5,z,.254,h,len+.04,0,a)
 banks.box(iron,x,h+.37,z,.087,.081,len+.04,0,a)
 banks.tube(iron,x,h+.13,z,.055,.59)
 register(rect(x,z,.254,len+.04,a))
}
function water(){
 const g=new T.Shape(green.map(([x,z])=>new T.Vector2(x,-z)))
 const turf=new T.Mesh(new T.ShapeGeometry(g),new T.MeshLambertMaterial({color:0x546340}))
 turf.rotation.x=-pi/2;turf.position.y=-.042;scene.add(turf)
 // A small stepped mesh follows both meandering shorelines and the estuary.
 const b=new Batch(glass)
 for(const r of ribbons){
  const count=Math.ceil(r.len/.76)
  for(let i=0;i<=count;i++){
   const u=i/count,s=r.len*u,[x,z]=along(r,s),w=r.w*(1-u)+r.h*u
   b.tube(0x426669,x,-.083,z,w,.111,22)
   for(const side of sides){
    const [px,pz]=along(r,s,w*side)
    if(river(px,pz)<-.28||closest(px,pz,true).gap<.55)continue
    fence(px,pz,r.len/count+.11,angle(r))
   }
  }
 }
 const o=b.finish(scene);o.name='Mithi · tidal reach'
 o.children[0].castShadow=false
 for(const axis of [0,1])for(const sign of sides){
  const size=axis?X:Z
  for(let i=-size;i<size;i+=4){
   const [x,z]=axis?[i+2,Z*sign]:[X*sign,i+2]
   fence(x,z,4,axis?pi/2:0,true)
   banks.box(0x383837,x,1.03,z,.383,.38,3.99,0,axis?pi/2:0)
  }
 }
}
function avenue(r){
 const a=angle(r),wide=r.width>=10,h=r.width/2
 const [mx,mz]=along(r,r.len*.5)
 lanes.box(wide?0x515151:0x6b6056,mx,-.055,mz,r.width,.109,r.len+.06,0,a)
 lanes.tube(wide?0x515151:0x6b6056,r.x,-.055,r.z,h,.109,26)
 lanes.tube(wide?0x515151:0x6b6056,r.u,-.055,r.v,h,.109,26)
 if(wide)for(let k=9;k<r.len-7;k+=4.61){
  const [x,z]=along(r,k)
  lanes.box(0xd8c7a6,x,.006,z,.124,.01,2.23,0,a)
 }
 for(let d of sides){
  for(let s=.5;s<r.len;s++){
   let [x,z]=along(r,s,d*(h+.17))
   const gap=closest(x,z,true).gap
   if(gap<.05)continue
   if(river(x,z)<.24){
    fence(x,z,1.07,a)
    banks.box((Math.floor(s)%2)?0xb48531:0x322f2c,x,.35,z,.276,.397,1,0,a)
   }else if(wide){
    streetKit.box(s%2<1?0x85745d:0x4b4540,x,.017,z,.283,.116,1,0,a)
    if(s%5<1){
     streetKit.box(iron,x,.081,z,.274,.013,.64,0,a)
     for(let n=-3;n<4;n++){
      const [xx,zz]=along(r,s+n*.086,d*(h+.17))
      streetKit.box(0x716751,xx,.09,zz,.227,.015,.022,0,a)
     }
    }
   }
  }
  for(let s=9+d*2;s<r.len-6;s+=19){
   const [x,z]=along(r,s,d*(h+.67))
   if(closest(x,z,true).gap<.38)continue
   lamp(x,z,a+d*pi/2)
   if(z<10||r.width<9)continue
   const path=t=>along(r,s+t*18,d*(h+.67))
   for(let j=0;j<4;j++){
    const p=t=>{const [x,z]=path(t);return [x+j*.08,5.89-j*.23-sin(t*pi)*(.44+j*.165),z+j*.068]}
    for(let k=0;k<9;k++)streetKit.line(0x262429,p(k/9),p((k+1)/9),.017,4)
   }
  }
 }
}
function facade(o,kind,id,h){
 const {x,z,a}=o,w=o.w*2,d=o.d*2
 const rich=kind===2,low=kind===1
 const obj=group(scene,x,0,z,a)
 obj.name=['Bazaar','Chawl','BKC'][kind]+' '+lots.length
 obj.userData.h=h;blocks.push(obj)
 const size=[10.45,6.8,16][kind]
 const face=instance(obj,'Facade '+kind+'-'+id,p=>[shop,dharavi,malabar][kind](p,size,id),0,0,d/2)
 face.scale.x=w/size
 const tint=rich?pick([0xcac4b4,0x959ca2,0x968575]):low?pick([0x995643,0x745f50,0x7e826e,0x617677,0x976a52]):pick([0xb79372,0xa5a396,0xaf9f87,0xbd9c7b])
 const b=new Batch(rich?finish('marble'):low&&id%2?tin:sand)
 const glazing=new Batch(glass)
 const corporate=rich&&lots.length%3!==1
 const fin=corporate?(id===1?0xbc8e4d:0xa49c8c):0x857766
 const inset=rich?.86:low?.34:1.525
 b.box(tint,0,h*.5,-inset*.5,w-.045,h,d-inset+.02)
 b.box(tint,0,h-.132,0,w+.057,.236,d+.1)
 const floors=rich?7+id*2:low?2:Math.round((h-1)/3.159)
 for(const side of sides){
  b.box(tint,side*(w*.5-.105),h*.5,d*.5-inset*.5,.19,h,inset)
  b.box(iron,side*(w*.5-.17),h*.5,-d*.5-.072,.081,h,.095)
  b.box(0x4c423b,side*w*.5,.29,0,.076,.58,d)
 }
 for(let j=0;j<floors;j++){
  const y=h*(j+.5)/floors
  for(const k of [1,2,3]){
   b.at(0,0,0,k*pi/2,()=>{
    const l=k===2?w:d,t=k===2?d:w,count=Math.max(1,Math.floor(l/2.6))
    for(let i=0;i<count;i++){
     const u=((i+.5)/count-.5)*l
     const c=pick([0x283438,0x364547,0x172a31,0x4a585a])
     const pane=rich?l/count-.09:1.18,ph=rich?2.83:1.29
     glazing.box(c,u,y,t/2,pane,ph,.089)
     b.box(iron,u,y,t/2+.061,.049,ph,.068)
     b.box(iron,u,y+ph*.21,t/2+.061,pane,.043,.054)
     if(rich){
      b.box(fin,u+pane*.5,y,t/2+.12,.095,3.39,corporate?.56:.184,0,.24)
      if(corporate&&j%3===0)b.box(fin,u,y-1.42,t/2+.16,pane,.071,.719)
     }else{
      for(let a of [-1,1])b.box(0x65544a,u+.62*a,y,t/2+.074,.072,1.47,.119)
      b.box(0x70655a,u,y+.738,t/2+.197,1.53,.105,.487,.13)
      if(low)for(let f=-2;f<=2;f++)b.box(iron,u+.18*f,y,t/2+.119,.023,1.34,.043)
      if((i+j+k+id)%5===0){
       b.box(0x54514d,u,y-.429,t/2+.244,1.69,.063,.566)
       for(let v=0;v<4;v++)b.box(pick([0x76453e,0xbc9a67,0x304465,0x404d3d]),u-.53+v*.36,y-.41,t/2+.556,.313,.643,.043,.064)
      }
     }
     b.box(0xa19883,u,y-(rich?1.43:.71),t/2+.037,rich?l/count:1.41,.087,.238)
     if(rng()<.18&&!rich){
      b.box(0xc3bdaa,u,y-.52,t/2+.149,.78,.41,.366)
      b.box(iron,u-.132,y-.52,t/2+.337,.339,.302,.024)
     }
    }
    if(rich)b.box(0xe5ddc9,0,y+1.584,t/2+.126,l,.212,.369)
   })
  }
 }
 if(rich){
  b.box(0xb5a892,0,h+.27,0,w*.96,.42,d*.96)
  b.box(0x877e77,0,h+1.63,-d*.17,w*.43,2.85,d*.42)
  for(let j=0;j<6;j++)b.box(iron,0,h+.75+j*.39,d*.046,w*.423,.076,.14)
  if(id!==1)b.tube(iron,0,h+5.4,0,.101,7)
 }else{
  if(id%3!==2){
   b.tube(0x242325,-w*.22,h+.84,-.6,.823,1.71,13)
   for(let j=0;j<5;j++)b.tube(0x454443,-w*.22,h+.19+j*.31,-.6,.86,.048,13)
   b.tube(0x212022,-w*.22,h+1.75,-.6,.367,.125,13)
  }
  if(id%2===0)b.box(0x696051,w*.16,h+.86,-d*.18,w*.34,1.726,d*.35)
  b.tube(iron,w*.27,h+1,.83,.03,2.7)
  b.tube(0x8b8a82,w*.27,h+1.8,.83,.47,.068,14,1,.86,.26)
 }
 if(rich){
  const side=lots.length%2?1:-1
  const wing=Math.min(w,d)*.24
  if(corporate){
   b.box(0xccc5b5,side*(w/2-.28),h*.5,0,.86,h+2.9,d+.64)
   for(let k=0;k<5;k++)b.box(0x3c443c,side*(w/2+.19),h*.5,(k-2)*.94,.17,h+2.9,.362)
   b.box(0xb1a391,0,h+.826,0,w+1.59,.42,d+.79)
   for(let k=0;k<3;k++)b.box(fin,0,h+.16+k*.61,0,w+.85,.094,d+1.01)
  }
  const brand=['AURUM','LOTUS  ONE','THE  ARCADE','BANDRA  EXCHANGE','BKC   /   07'][lots.length%5]
  const plaque=sign(brand,'#222f34','#fbde92',brand)
  b.box(iron,0,3.462,-d*.5-.46,w*.7,1.161,.41)
  b.decal(plaque,0,3.464,-d*.5-.679,w*.65,1.12,pi)
  b.box(0xbcb4a5,0,2.987,-d*.5-1.13,w*.87,.23,2.36)
  for(const s of sides){
   b.tube(0xd3c2a9,s*w*.358,1.457,-d*.5-1.52,.171,2.914,12)
   b.box(iron,s*w*.36,.748,-d*.5-.91,.946,1.49,1.74)
   b.box(0xffe6ab,s*w*.36,1.61,-d*.5-.91,.742,.35,1.61)
  }
 }
 b.finish(obj);glazing.finish(obj)
 shadow(obj,w*1.71,d*1.75)
 if(low&&rng()<.72)debris(obj,w*.23,d*.5+1.13,0)
 if(rich){
  garden(obj,-w*.32,d*.5+1.85,0,0)
  palm(obj,w*.39,d*.5+2.45,8+rng()*5)
 }
}
function parcels(r,pass){
 // Place independent, rotated plots starting at the curb and filling inwards.
 // Individual widths, setbacks, cross-passages and rooflines are seeded.
 for(const side of sides){
  let s=2+rng()*2
  while(s<r.len){
   const [xx,zz]=along(r,s,side*(r.width/2+9)),zone=district(xx,zz)
   const rich=zone==='BKC'||zone==='JIO WORLD DRIVE'
   const kind=rich&&rng()<.78?2:!rich&&(r.width<10||rng()<.56)?1:0
   const id=Math.floor(rng()*[12,8,3][kind])
   const w=[8.5+rng()*3.55,4.51+rng()*3.46,12.6+rng()*7][kind],d=[8.12+rng()*4,5.36+rng()*4,11.6+rng()*9][kind]
   const set=r.width*.5+(kind===2?4.2+rng()*4:1.69+rng()*1.3)+pass*14.7
   const [x,z]=along(r,s+w*.5,side*(set+d*.5))
   const a=angle(r)+side*pi/2+(rng()-.5)*(pass?.37:.084)
   const o=rect(x,z,w,d,a,'building')
   let ok=!park(x,z)&&!lots.some(p=>intersects(o,p,kind===2?2.15:.56))&&
     !kiosks.some(k=>intersects(o,rect(k.position.x,k.position.z,3,2,k.rotation.y)))
   if(ok)for(const i of [-1,0,1])for(const j of [-1,0,1]){
    const u=x+i*o.w*o.c+j*o.d*o.s,v=z-i*o.w*o.s+j*o.d*o.c
    if(Math.abs((u-120)*.854+(v-12)*.52)<4.46||Math.abs(u)>X-1.2||Math.abs(v)>Z-1.2||closest(u,v,true).gap<1.05||river(u,v)<1.34||park(u,v)){ok=false;break}
   }
   if(!ok){s+=1.73;continue}
   s+=w+(rng()<.22?2.3+rng()*2:.71+rng()*.64)
   const h=kind===2?(7+id*2)*3.383:kind===1?4.866+id%3*.61+(id%2)*.36:4.474+[2,3,2,1,3,3,3,1,2,2,2,1][id]*3.159
   o.kind=kind;lots.push(register(o));facade(o,kind,id,h)
  }
 }
}
function detail(){
 // Riparian thickets and a shaded pedestrian promenade. Leave the path open.
 const trees=new Batch()
 function canopy(x,z,h){
  globalThis.nativeStands?.push([x,z,h])
  trees.tube(0x473b2c,x,h*.35,z,.182,h*.7,9,.63)
  for(let i=0;i<8;i++){
   const a=i*2.4,dx=h*.261*sin(a),dz=h*.261*cos(a)
   const y=h*(.71+.126*sin(i*3.744))
   trees.line(0x473729,[x,h*.34,z],[x+dx,y,z+dz],.088,6,.42)
   trees.ball(pick([0x3c542a,0x4b632d,0x586731,0x647339]),x+dx,y,z+dz,h*.183,h*.174,h*.201,1,a,.265,a)
  }
  trees.ball(0x516127,x,h*.98,z,h*.317,h*.192,h*.284,1)
  for(let j=0;j<32;j++){
   const a=j*2.41,level=.66+(j%8)*.064
   const r=h*(.43-.33*Math.max(0,level-.82)*2),xx=x+sin(a)*r,zz=z+cos(a)*r
   trees.ball(pick([0x263c20,0x314b21,0x465922,0x617832]),xx,h*level,zz,h*.117,h*.08,h*.114,0,a,.32,a)
  }
 }
 for(let i=0;i<340;i++){
  const x=rng()*179-71,z=rng()*57-31
  if(park(x,z)&&river(x,z)>.73&&closest(x,z,true).gap>2.4&&abs(z+.143*x+5)>2.81)canopy(x,z,3.9+rng()*6)
 }
 for(const r of roads)if(r.width>=10&&r.z<0){
  for(let s=6;s<r.len-4;s+=8)for(let side of sides){
   const [x,z]=along(r,s,side*(r.width/2+1.73))
   if(blocked(x,z,1.08)||closest(x,z,true).gap<1.43||river(x,z)<.49)continue
   const obj=group(scene,x,0,z);blocks.push(obj)
   if(s%4===2)palm(obj,0,0,7+rng()*4)
   else canopy(x,z,5.8+rng()*3)
   garden(obj,0,0,angle(r)+pi/2,0)
  }
 }
 if(!globalThis.nativeStands)trees.finish(scene)

 for(let j=0;j<470;j++){
  const x=rng()*360-180,z=rng()*300-150
  if(blocked(x,z,1.47)||closest(x,z,true).gap<1.58||river(x,z)<.86)continue
  const obj=group(scene,x,0,z)
  blocks.push(obj)
  if(park(x,z)||z<5||rng()<.36)palm(obj,0,0,6.52+rng()*6.91)
  else debris(obj,0,0,rng()*6)
 }
 for(const [key,label,aa] of [['post','NATURE  PARK',0],['drive','BKC    ↗',-.59],['rail','SION    ↑',.64],['bazaar','DHARAVI',0],['art','CONVENTION  CENTRE',1.1]]){
  const [x,z]=nodes[key]
  streetKit.at(x,0,z,aa,()=>{
   streetKit.tube(iron,6.8,3,0,.087,6.1)
   streetKit.box(iron,4.58,5.97,0,4.71,.107,.13)
   streetKit.box(iron,4.58,5.31,0,4.71,1.35,.107)
   streetKit.decal(sign(key,'#17464a','#edebd0',label),4.58,5.31,.061,4.6,1.26)
  })
 }
 for(const side of sides){
  for(let j=0;j<4;j++){
   const z=28+11*j+(side>0?4:0)
   const x=side*(7.69+j%2*.63)
   if(blocked(x,z,.8)||river(x,z)<1)continue
   streetKit.at(x,0,z,-side*pi/2,()=>{
    const color=pick([0xa0472a,0x183e45,0x53432e,0xbb7437])
    for(let i=-11;i<=11;i++){
     streetKit.box(i%4?color:0xe1c582,.16*i,2.83,.27,.16,.037,1.92,.18)
     streetKit.box(i%4?color:0xe1c582,.16*i,2.56,1.22,.16,.224,.031)
    }
    for(const t of sides)streetKit.tube(iron,t*1.72,1.34,1,.033,2.67)
    for(let i=-5;i<=5;i++)streetKit.ball(i%3?0xffde96:0xfa9e47,i*.294,2.368,1.123,.044)
    streetKit.decal(sign('sh'+j,'#6c2d1a','#ffefb4',['NAZ BAKERY','MASALA TEA','SUNIL MOTORS','SHIV TEXTILES'][j]),0,2.88,.52,3.01,.63)
   })
  }
 }
 for(let i=0;i<3;i++){
  const z=32+18*i
  for(let j=0;j<38;j++){
   const x=(j-19)*.451,y=5.4+x*x*.021
   streetKit.line(iron,[x,y,z],[x+.46,5.4+(x+.46)**2*.021,z],.014)
   streetKit.tube(pick([0xe29c27,0xaa3820,0x097470,0xe3c487]),x,y-.22,z,.005,.409,3,34,.13,j*.27,.037*x)
  }
 }
 // Sion rail viaduct follows the station approach, with room to pass below.
 const bridge=new Batch(),a=-.547
 bridge.at(120,0,12,a,()=>{
  for(let j=-8;j<=8;j++){
   const z=j*20,x=120+sin(a)*z
   if(closest(x,12+cos(a)*z,true).gap>2.3){
    bridge.tube(0x897f72,0,3.5,z,.81,7,12)
    bridge.box(0x9b9387,0,6.36,z,7.83,.88,2.29)
    register(rect(x,12+cos(a)*z,1.43,1.43,a))
   }
   bridge.box(0x8b8577,0,7.31,z,8.09,1.23,20)
   for(const side of sides){
    bridge.box(iron,side*3.93,8.12,z,.2,.68,20)
    bridge.box(iron,side*.91,7.97,z,.17,.17,20)
   }
  }
 })
 bridge.finish(scene)
}
// Small back-lane workshops occupy irregular residual sites, with actual walkable
// passages. A new volume cannot overlap a building or intrude on a through road.
function infill(){
 const sheds=new Batch(),roofs=new Batch(tin),windows=new Batch(glass)
 for(let j=0;j<5100;j++){
  const x=rng()*354-177,z=rng()*128+19
  if(park(x,z)||abs((x-120)*.854+(z-12)*.52)<9||river(x,z)<7)continue
  const near=closest(x,z,true)
  if(near.gap<3.54||near.gap>29)continue
  const a=angle(near.r)+pi/2*Math.sign((near.x-x)*near.r.dz-(near.z-z)*near.r.dx)+.22*(rng()-.5)
  const w=3.71+rng()*3.1,d=4.44+rng()*3.07,h=3.03+rng()*.62+(rng()<.45?2.82:0)
  const o=rect(x,z,w,d,a,'building')
  if(lots.some(p=>intersects(p,o,p.kind===3?1.21:1.77))||kiosks.some(k=>intersects(o,rect(k.position.x,k.position.z,3.1,2,k.rotation.y))))continue
  if(sides.some(i=>sides.some(j=>closest(x+i*o.w*o.c+j*o.d*o.s,z-i*o.w*o.s+j*o.d*o.c,true).gap<1.26)))continue
  o.kind=3;lots.push(register(o))
  const wall=pick([0x974d39,0x935a3e,0x91735d,0x776752,0xa97751,0x537371,0x727b79])
  const tarp=pick([0x276085,0x776550,0x665e54,0x7d7065,0x754731,0x70736e])
  sheds.at(x,0,z,a,()=>{
   sheds.box(wall,0,h*.5,0,w,h,d)
   sheds.box(0x614638,0,.21,0,w+.066,.42,d+.076)
   sheds.box(0x28201b,-.74,1.14,d/2+.061,1.47,2.28,.181)
   for(let t=0;t<6;t++)sheds.box(0x6b4831,-1.309+t*.223,1.111,d/2+.156,.206,2.17,.074)
   sheds.box(0x393226,-.72,1.47,d/2+.21,1.29,.095,.059)
   sheds.box(0x786958,0,h*.54,0,w+.114,.124,d+.145)
   if(rng()>.51){
    sheds.tube(0x252326,.11,h+.886,-d*.21,.687,1.464,12)
    for(let i=0;i<4;i++)sheds.tube(0x423c3a,.11,h+.32+i*.397,-d*.21,.711,.048,12)
    sheds.box(iron,w*.35,h+.71,d*.27,.058,2.22,.058)
    sheds.tube(0xa99b89,w*.35,h+1.42,d*.27,.463,.079,12,.91,.841)
   }
   for(const side of sides){
    sheds.box(0x34312e,w*.44*side,h*.5,-d/2-.057,.083,h,.089)
    for(let t=0;t<(h>5?2:1);t++){
     const y=t*2.92+1.591,xx=side>0?.864:-.864
     windows.at(x,0,z,a,()=>windows.box(0x263138,xx,y,side*(d/2+.054),1.171,1.11,.103))
     sheds.box(0x756455,xx,y+.63,side*(d/2+.14),1.47,.117,.41,.081*side)
     for(let k=-2;k<=2;k++)sheds.box(iron,xx+.21*k,y,side*(d/2+.125),.027,1.158,.038)
    }
   }
  })
  roofs.at(x,0,z,a,()=>{
   roofs.box(tarp,0,h+.092,0,w+.596,.149,d+.54,.023)
   for(let t=-w*.5;t<w*.5;t+=.345)roofs.box(tarp,t,h+.176,0,.043,.067,d+.49,.023)
   roofs.box(0x514937,0,h-.033,d*.5+.246,w+.48,.147,.067)
   if(rng()<.43)roofs.box(0x245478,w*.081,h+.249,d*.13,w*.79,.044,d*.451,.014,.12)
  })
 }
 sheds.finish(scene);roofs.finish(scene);windows.finish(scene)
}

export function city(){
 market()
 foundation.box(0x8c7e6b,0,-.113,0,X*2,.121,Z*2)
 foundation.box(0x796d64,0,-.343,0,514,.26,514)
 foundation.finish(scene)
 water()
 for(const r of roads)avenue(r)
 const order=roads.slice().sort((a,b)=>Number(b.a==='gate'&&b.b==='bazaar')-Number(a.a==='gate'&&a.b==='bazaar'))
 for(let pass=0;pass<2;pass++)for(const r of order)parcels(r,pass)
 detail();infill()
 lanes.finish(scene);banks.finish(scene);streetKit.finish(scene);lampKit.finish(scene)
 return skyline()
}
