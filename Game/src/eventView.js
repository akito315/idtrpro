import {abs,T,group,Batch,glass,paint,road,pi,tau,sign,sin,cos,clamp,rng,pick} from './art'
import {shop} from './colaba'
import {palm} from './landscape'
import {human} from './people'
import {seat} from './fleet'
const ivory=0xe8d6ae,red=0xbb3423,dark=0x212934,metal=0x8d8f8b,gold=0xf2aa3e,sides=[-1,1]
export function eventView(mode,sky){
 const scene=new T.Scene(),camera=new T.PerspectiveCamera(54,1,.06,460)
 const light=new T.DirectionalLight(0xffd59b,4.35)
 light.position.set(-13,17,-29);light.castShadow=true
 Object.assign(light.shadow.camera,{left:-17,right:17,top:17,bottom:-17,near:1,far:95})
 light.shadow.mapSize.set(1024,1024);light.shadow.bias=-.00014;light.shadow.normalBias=.017
 scene.add(light,new T.HemisphereLight(0xd5e4f4,0xffcc92,1.63),sky.clone())
 scene.fog=new T.FogExp2(0xe1c4a7,.011)
 const animate=(mode==='train'?train:mode==='food'?food:water)(scene,camera,mode)
 return {scene,camera,update(r,dt){animate(r,dt);camera.updateMatrixWorld()}}
}
function train(scene,cam){
 const hero=human(scene),b=new Batch(paint),g=new Batch(glass)
 for(let j=0;j<7;j++){
  const z=4.8-j*16
  b.soft(ivory,0,1.956,z,3.01,2.81,15.91,.051)
  b.box(dark,0,.67,z,3.02,.32,15.92)
  b.soft(0xa6a8a5,0,3.284,z,2.98,.356,15.77,.36)
  for(const side of sides){
   b.box(0x922632,side*1.51,1.146,z,.027,.77,15.69)
   b.box(0x922632,side*1.51,2.932,z,.034,.216,15.69)
   b.box(0x5e5e5a,side*1.53,1.021,z,.211,.09,15.714)
   b.box(0xc9bab1,side*1.57,2.895,z,.068,.049,15.72)
   for(let k=-5;k<=5;k++){
    const s=z+k*1.339
    if(Math.abs(k)===4){
     b.box(0x283036,1.514*side,1.985,s,.056,1.97,1.14)
     for(let l of sides)b.tube(metal,1.62*side,1.957,s+l*.624,.03,1.75)
    }else{
     g.box(0x192832,side*1.532,2.187,s,.057,.973,1.091)
     for(let i=-2;i<=2;i++)b.box(metal,1.581*side,2.139+i*.159,s,.026,.021,1.156)
    }
   }
   for(let k of [-5.6,-4.72,4.72,5.6])b.tube(dark,side*.89,.4,z+k,.39,.281,16,1,0,0,pi/2)
  }
 }
 b.finish(scene);g.finish(scene)
 const loop=[]
 for(let i=0;i<7;i++){
  const a=new Batch(),obj=group(scene)
  a.box(0x755f4b,0,-.169,0,28,.296,18.04)
  for(let j=0;j<3;j++)for(const s of sides)a.box(metal,6*(j-1)+s*.811,.133,0,.107,.146,18)
  for(let k=-12;k<12;k++)a.box(0x53483e,0,.035,k*.75,14.4,.117,.353)
  for(let s of sides){
   const h=5+((i*13+s*3+4)%7)*2.48
   a.box(pick([0x996453,0xb7a794,0xb07d58]),s*13,h/2,0,6,h,17)
   for(let y=2;y<h;y+=3.1)for(let j=-2;j<3;j++){
    a.box(0x2a363d,s*9.99,y,j*3.1,.11,1.49,1.64)
    a.box(0xb3997a,s*9.82,y+.82,j*3.1,.53,.113,2.01)
    a.box(iron,s*9.89,y,j*3.1,.11,1.58,.06)
    a.box(iron,s*9.876,y+.27,j*3.1,.09,.068,1.64)
    if((i+j)%3===0){
     a.box(0xd1c4ab,s*9.78,y-.71,j*3.1,.47,.382,2.032)
     for(let l=0;l<5;l++)a.box(pick([0xb96e49,0x816248,0xc09770,0x3d4e54]),s*9.49,y-.214,j*3.1+(l-2)*.352,.032,.745,.329)
    }
   }
   a.tube(iron,s*4.1,4.42,0,.14,9)
   a.box(iron,s*4.1,8.25,0,.24,1.54,.24)
   a.box(iron,s*.736,8.46,0,.036,.045,18)
   if(i%3===0)palm(obj,8.21*s,5,8.5)
  }
  a.box(iron,0,8.81,0,8.62,.18,.239);a.finish(obj);loop.push(obj)
 }
 const signs=new Map()
 return (r,dt)=>{
  loop.forEach((o,i)=>o.position.z=12-((i*18+126-r.distance%126)%126))
  r.objects.forEach((v,i)=>{
   let obj=signs.get(i)
   if(!obj){
    const a=new Batch(paint),h=v.low?.57:1.93,w=v.lane?1.22:1.823
    a.box(dark,0,h/2,0,w,h,.178)
    for(let k=0;k<4;k++)a.box(k%2?red:0xffe3ac,0,h*(k+.5)/4,.1,w,h*.225,.048)
    if(!v.low)a.decal(sign('warning','#8f2118','#fff1c6','X'),0,1.06,.154,.941,.795)
    if(v.lane)a.box(iron,1.03*v.lane,h/2,0,1.06,.213,.13)
    obj=a.finish(scene);signs.set(i,obj)
   }
   obj.position.set(v.lane*2.24,v.lane?1.13:3.46,r.distance-v.z)
   obj.visible=obj.position.z<3&&obj.position.z>-86
  })
  const k=Math.abs(r.x),jump=sin(r.jump/.74*pi)
  hero.position.set(1.925*r.x,3.46-2.43*k+jump*1.32,0)
  hero.rotation.set(0,r.x*pi/2,0);hero.walk(dt,6*(1-k),jump)
  const rig=hero.rig;rig.shade.visible=k<.2
  for(let j=0;j<2;j++){
   const a=rig.arms[j]
   a.arm.rotation.x+=(2.67-a.arm.rotation.x)*k;a.elbow.rotation.x*=1-.74*k
   rig.legs[j].knee.rotation.x-=k*.36
  }
  cam.position.set(r.x*2.78,6.17-k*.64,6.2);cam.lookAt(r.x*.99,3.37-k*.72,-3.22)
  cam.rotateZ(r.hit*.079*sin(r.time*44))
 }
}
const iron=0x393735
function food(scene,cam){
 const a=new Batch(),b=new Batch(paint)
 a.box(0x6c5b4a,0,-.137,0,32,.24,32)
 shop(group(scene,0,0,-3),10.45,4)
 const vendor=human(scene,3);vendor.rotation.y=pi;vendor.position.z=-1.16
 a.box(0x6f3522,0,.43,-.03,4,.86,1.24)
 a.box(0x8a7254,0,.897,0,4.12,.092,1.38)
 a.box(0x5d2619,0,.63,.604,3.41,.42,.043)
 a.decal(sign('tiffin','#742315','#ffeb9e','MUMBAI   •   CHAAT','मुंबई चाट'),0,.544,.649,3,.651)
 for(let s of sides){
  a.tube(iron,s*1.912,1.75,-.42,.048,3.5)
  for(let j=0;j<8;j++){
   const x=s*(1.18+.176*(j%3)),z=-.391+.123*Math.floor(j/3)
   b.tube(gold,x,1.091,z,.079,.31,12,.79)
   b.tube(0x673516,x,1.254,z,.062,.066,12)
  }
 }
 for(let j=-10;j<=10;j++){
  a.box(j%2?0xa8311a:ivory,j*.206,2.67,-.066,.207,.115,1.92,.147)
  a.box(j%2?0xb74a2c:ivory,j*.206,2.451,.87,.207,.169,.071)
 }
 for(let j=0;j<8;j++){
  const x=(j%4-1.5)*.582,z=j<4?.307:-.291
  b.tube(0xa57d46,x,.995,z,.198,.123,28,1.28)
  b.tube(0xe7c078,x,1.052,z,.262,.032,28)
  b.tube(0x532414,x,1.071,z,.239,.024,28)
  for(let k=0;k<34;k++){
   const u=x+sin(k*2.389)*.033*Math.sqrt(k),v=z+cos(k*2.389)*.033*Math.sqrt(k)
   const c=[0xe99c38,0xb85a1d,0x73a237,0xc86b27,0xd66114,0xbc9439,0xeab854,0x7d361c][j]
   if(j===2||j===5){
    if(k%7===0)b.tube(j===2?0xe0ac5f:0xb7853f,x,1.099+k*.003,z,.194,.026,13,.97,.02,k*.64)
   }else if(j===3){
    if(k<3)b.ball([0xb85624,0x764117,0xe9ac52][k],x,1.106+k*.067,z,.184,.064,.186,3)
   }else if(j===6||j===4)b.ball(k%4?c:ivory,u,1.138-k*.002,v,.036,.021,.048,1,0,k*1.76)
   else b.ball(k%7?c:0xf4cb78,u,1.159-k*.002,v,.047,.046,.052,1)
   if(k%4===1)b.ball(0x518429,u,1.2-k*.002,v,.022,.012,.041)
  }
 }
 a.finish(scene);b.finish(scene)
 const halo=new T.Mesh(new T.TorusGeometry(.276,.013,8,36),new T.MeshBasicMaterial({color:0xffdb50}))
 halo.rotation.x=pi/2;scene.add(halo)
 return (r,dt)=>{
  vendor.walk(dt,0);vendor.rig.arms[0].arm.rotation.x=1.13+sin(r.phase)*.27
  halo.position.set((r.progress%4-1.5)*.582,1.114+.023*sin(r.phase*3),r.progress<4?.307:-.291)
  cam.position.set(.15*sin(r.time*.39),2.212,2.33);cam.lookAt(0,1.274,-.38)
 }
}
function water(scene,cam,mode){
 const jet=mode==='jet',p=group(scene),hero=human(p),b=new Batch()
 const g=new T.PlaneGeometry(104,242,144,270)
 g.rotateX(-pi/2)
 const surface=new T.Mesh(g,new T.MeshPhongMaterial({color:0x396164,specular:0x997f62,shininess:94,side:T.DoubleSide}))
 surface.position.z=-81;scene.add(surface)
 const towns=[]
 for(let i=0;i<8;i++){
  const a=new Batch(),root=group(scene)
  for(const s of sides){
   for(let k=0;k<14;k++)a.box(k%3?0xaf794d:0xb68861,(16+k*.49)*s,k*.231,0,.638,.301,20)
   const h=6+((i+2*s+3)*7%10)
   a.box(pick([0xb38562,0xc2ac8a,0xb58a68]),s*28,h/2+2,0,11,h,19.89)
   for(let k=-2;k<=2;k++){
    for(let y=4.4;y<h+1;y+=3.1){
     a.box(0x4e3126,s*22.457,y,k*3.69,.17,1.87,1.16)
     a.box(ivory,s*22.26,y+1,k*3.69,.62,.132,1.65)
    }
   }
   if(i%2===0){
    a.tube(0xa2714e,s*21,5.72,0,1.47,5.5,8)
    a.tube(ivory,s*21,10.06,0,1.685,3.5,12,.19)
    a.ball(gold,s*21,11.94,0,.234)
    a.tube(iron,s*21,13,0,.034,2.12)
    a.box(red,s*21,13.69,.616,.06,.62,1.234)
   }else palm(root,s*21,0,10)
  }
  a.finish(root);towns.push(root)
 }
 for(let i=-1;i<=1;i++){
  const x=i*11,h=i?9:16
  b.box(0xd1b493,x,h*.5,-134,11,h,22)
  b.tube(ivory,x,h,-134,4.5,1.7,18)
  b.ball(ivory,x,h+1,-134,4.88,5.5,4.88,3)
  b.tube(gold,x,h+6.7,-134,.097,2.8)
  for(let k=-1;k<=1;k++)b.box(0x483733,x+3*k,h*.39,-122.86,1.77,h*.67,.431)
 }
 b.finish(scene)
 if(jet){
  const boat=new Batch(paint)
  boat.form(0x183e59,[[-.25,.316,1.24],[.153,.671,1.86],[.38,.716,1.798]],32)
  boat.form(0xe5e6db,[[.326,.719,1.803],[.5,.607,1.68],[.79,.443,.51,0,-.58]],30)
  boat.soft(dark,0,.68,.435,.782,.312,1.856,.236)
  boat.box(iron,0,1.035,-.47,.948,.072,.084)
  boat.finish(p);seat(hero,'bike',0);hero.position.y=-.062
 }else{hero.rotation.x=-pi/2;hero.rig.shade.visible=false}
 const gates=[],foam=[]
 for(let j=0;j<40;j++){
  const o=new T.Mesh(new T.SphereGeometry(.094,6,4),new T.MeshBasicMaterial({color:0xd8e7e3,transparent:true,opacity:.54}))
  scene.add(o);foam.push(o)
 }
 return (r,dt)=>{
  const pos=g.attributes.position
  for(let i=0;i<pos.count;i++){
   const x=pos.getX(i),z=pos.getZ(i)-r.distance
   pos.setY(i,.086*sin(x*2.87+z*1.25+r.time*1.72)+.023*cos(z*4.2-x*3.4))
  }
  pos.needsUpdate=true;g.computeVertexNormals()
  towns.forEach((o,i)=>o.position.z=18-((i*20+160-r.distance%160)%160))
  r.objects.forEach((v,i)=>{
   if(!gates[i]){
    const b=new Batch(paint)
    if(jet||v.water)for(const s of jet?sides:[0]){
     const h=jet?2.9:.781
     b.tube(v.water?0x38cbff:s>0?0xfc4519:0x17b977,2.26*s,h*.5,0,.364,h,16,.57)
     b.tube(ivory,2.26*s,h*.61,0,.301,.181,16)
    }else b.tube(0xa92519,0,.026,0,v.radius,.078,32,1,0,0,0)
    const obj=gates[i]=b.finish(scene)
    if(!jet&&!v.water){
     const mat=obj.children[0].material=new T.MeshBasicMaterial({color:0xf74a27,transparent:true,opacity:.41})
     obj.scale.z=1/.66
    }
   }
   const o=gates[i];o.visible=!v.taken&&r.distance<v.z+6;o.position.set(v.x,.08,r.distance-v.z)
  })
  p.position.set(r.x,.068*sin(r.time*5),0);p.rotation.z=jet?-(r.steer||0)*.18:.18*sin(r.phase)
  if(!jet){
   hero.rig.arms.forEach(({arm,elbow},j)=>{
    const t=r.phase+pi*j;arm.rotation.x=t;arm.rotation.z=(j?1:-1)*.494;elbow.rotation.x=.47
    hero.rig.legs[j].leg.rotation.x=.267*sin(t*2+j*pi)
   })
  }
  foam.forEach((o,i)=>{
   const t=(i*.618+r.time*(jet?1.72:.71))%1
   o.position.set(r.x+(i%2?1:-1)*(.34+t*(jet?2:.67)+.068*sin(i*5.367)),.064+sin(t*pi)*.196*abs(cos(i*37.34)),i%2?t*(jet?6:2):t*(jet?5:2))
   o.scale.set(.56+t,.68,jet?3.9:1.43);o.material.opacity=.73*(1-t)
  })
  cam.position.set(r.x*.84,jet?2.82:2.11,jet?5.08:3.19);cam.lookAt(r.x*.89,.51,-2.78)
  cam.rotateZ(r.hit*sin(r.time*12)*.114)
 }
}
