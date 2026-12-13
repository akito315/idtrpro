import {T,scene,group,Batch,paint,sign,pi,V,sin,cos,abs,hypot,clamp,round} from './art'
import {street,survey,place} from './peninsula'
import {car} from './models'
import {human} from './people'
import {cow,cruiser} from './fleet'
import {fleet,wanted,report,tickWanted,contact,pedestrianHit} from './cityRules.mjs'
import {plates} from '../../Shared/curry'
const d=(a,b)=>hypot(a.x-b.x,a.z-b.z)
const angle=a=>Math.atan2(sin(a),cos(a))
import {nodes,roads,along,closest,pathTo} from './atlas.mjs'
export function streetLife({$,player,people,traffic,kiosks,journal,message,tone,blocked,onCaught}){
 const w=wanted(),cops=[],animals=[],flashes=[],pieces=[],barriers=[]
 let t=0,alarm=0,horn=0,crash=0,grain=0,slow=0,driver=null
 // The crossing path is distinct from kerb-side foot traffic.
 for(let i=0;i<134;i++){
  const r=i===0?roads.find(q=>q.a==='gate'&&q.b==='bazaar'):roads[i%roads.length]
  const cross=i<36,dir=i%3?1:-1,alongS=i===0?36:r.len*(.25+(i*13%31)/62)
  const walk=human(scene,1+i%8)
  const lane=i===0?2.35:cross?dir*(-r.width/2+.72):dir*(r.width/2-.38)
  const [x,z]=along(r,alongS,lane)
  people.push({a:walk,surveyPos:V(x,0,z),s:alongS,r,lane,dir,rate:1.14+(i%5)*.19,cross})
  place(walk,x,z,0)
 }
 for(let i=0;i<8;i++){
  const obj=group(scene),legs=cow(obj,i%4)
  const [x,z]=[[-40,33],[45,70],[-124,94],[35,17],[59,-64],[-77,65],[91,-108],[80,99]][i]
  place(obj,x,z,0)
  animals.push({obj,legs,x,z,phase:i*3.6,wait:0})
 }
 for(let i=0;i<4;i++){
  const kind=i===1?'cycle':i===3?'hunter':'car'
  const c=kind==='hunter'?{obj:human(scene,7),lights:[]}:cruiser(scene,kind,car,human)
  c.obj.visible=false;cops.push({...c,kind,active:false})
 }
 for(let j=0;j<2;j++){
  const b=new Batch(paint)
  for(const side of [-1,1]){
   b.box(0x26252a,side*1.38,.54,0,.124,1.08,.14)
   b.box(0x17181c,side*1.38,.13,0,.48,.23,.83)
  }
  b.box(0xf09b28,0,.85,0,3.45,.58,.18)
  for(let n=-6;n<=6;n++)b.box(n%2?0x1e2735:0xffdb53,n*.25,.48,0,.24,.16,.16)
  for(let side of [-1,1])b.decal(sign('check','#174367','#fffff1','CITY POLICE'),0,.861,side*.106,2.21,.481,side>0?0:pi)
  let o=b.finish(scene);o.visible=false;barriers.push(o)
 }
 for(let i=0;i<3;i++){
  const o=new T.Mesh(new T.RingGeometry(1,1.026,44,1,pi*.5-.59,1.18),new T.MeshBasicMaterial({color:i===1?0xffffff:0xffc64b,transparent:true,side:T.DoubleSide,depthWrite:false}))
  scene.add(o);o.visible=false;flashes.push(o)
 }
 for(let i=0;i<14;i++){
  const obj=new T.Mesh(new T.BoxGeometry(.2,.06,.31),new T.MeshStandardMaterial({color:[0x7c5736,0xa75326,0x2a705e,0xdbba82][i%4]}))
  scene.add(obj);obj.visible=false;pieces.push({obj,t:0})
 }
 function scatter(p){
  for(const [j,f] of pieces.entries()){
   f.t=1.65;f.obj.visible=true;f.obj.position.copy(p);f.obj.position.y=.64
   f.v=V(3*cos(j*2.32),1.3+j%6,3*sin(j*2.32))
  }
 }
 function crime(amt,why){
  report(w,amt);message(why+'　·　通緝 '+w.level+' 碟咖哩飯')
  tone(692,.4);tone(536,.45,.23)
  if(w.level===3&&!barriers[0].visible){
   const p=survey(player.x,player.z)
   const q=closest(p.x,p.z)
   barriers.forEach((o,i)=>{
    const [x,z]=nodes[i?q.r.a:q.r.b]
    place(o,x+q.r.dz*1.47,z-q.r.dx*1.47,Math.atan2(q.r.dx,q.r.dz));o.visible=true
   })
  }
 }
 function hurt(n,driver,speed){
  const outcome=pedestrianHit(w,n,speed)
  if(!outcome)return false
  // Reserve the heat update for crime(), including roadblock dispatch.
  w.level=n.previousLevel;w.offences--
  const p=n.a.position
  n.start=p.clone();n.slide=V(-sin(driver.heading),0,-cos(driver.heading)).multiplyScalar(clamp(speed*.23,-2.5,3.5))
  n.face=driver.heading+(speed>0?pi:0)
  journal.reward(0,0,0,n.fatal?-22:-9)
  for(const a of people)if(!a.down&&d(a.a.position,p)<12){
   a.flee=2.35
   const dx=a.a.position.x-p.x,dz=a.a.position.z-p.z
   a.dir=Math.sign(a.cross?dz*a.r.dx-dx*a.r.dz:dx*a.r.dx+dz*a.r.dz)||1
  }
  crime(n.fatal?3:1,n.fatal?'交通事故　·　行人死亡':'交通事故　·　行人受傷')
  tone(76,.44,0,'triangle');tone(163,.28)
  return true
 }
 function collapse(n,dt){
  n.age+=dt
  const a=n.a,age=n.age,fall=clamp(age/.65),up=n.fatal?0:clamp((age-5.3)/1.3)
  const k=fall*(1-up),move=1-(1-clamp(age/.87))**3
  a.position.copy(n.start).addScaledVector(n.slide,move)
  a.position.y=.16*k+sin(fall*pi)*.36
  a.rotation.set(1.53*k,n.face,.14*sin(fall*pi),'YXZ')
  a.children[1].visible=k<.35
  const rig=a.rig
  rig.body.rotation.set(-.16*sin(pi*k),0,0)
  rig.arms.forEach(({arm,elbow},i)=>{
   arm.rotation.set(.51*k,0,(i?1:-1)*k*(i?.9:.47));elbow.rotation.x=.5*k
   rig.legs[i].leg.rotation.set((i?.08:.34)*k,0,(i?1:-1)*.148*k)
   rig.legs[i].knee.rotation.x=(i?-.16:-.62)*k
  })
  if(n.fatal&&age>15){
   a.visible=false
   if(age>22&&d(player,n.start)>30){n.down=n.fatal=false;a.rotation.set(0,0,0);a.children[1].visible=true}
  }else if(up>=1){
   a.rotation.set(0,n.face,0);a.children[1].visible=true;n.down=false;n.flee=2.4
   const v=survey(a.position.x,a.position.z);n.surveyPos.copy(v)
  }
 }
 function collide(v,next,speed){
  let drag=1
  if(abs(speed)<.72)return drag
  const touches=(p,r)=>contact(v.kind,v.heading,player,next,p,r,v.extra||0)
  for(const n of people){
   if(n.down||!n.a.visible||d(n.a.position,player)>5)continue
   if(touches(n.a.position,.255)){
    n.previousLevel=w.level
    if(hurt(n,v,speed))drag*=.69
   }
  }
  for(const a of animals)if(a.wait<=0&&touches(a.obj.position,.68)){
   a.wait=3;crime(1,'撞到牛隻');drag=-.2
  }
  for(const k of kiosks)if(k.visible&&abs(speed)>5&&touches(k.position,.86)){
   k.visible=false;k.userData.repair=22;scatter(k.position);crime(1,'撞毀街檔');drag*=.63
  }
  for(const b of barriers)if(b.visible&&touches(b.position,1.2)){
   b.visible=false;scatter(b.position);drag*=.22;crime(1,'撞毀路障')
  }
  return drag
 }
 function impact(v,speed,p){
  if(crash>0||abs(speed)<4)return
  crash=.94;journal.impact(abs(speed)*(v.kind==='taxi'&&v.tuned?.54:1))
  v.damage=clamp((v.damage||0)+abs(speed)*.018)
  v.model.scale.z=1-.062*v.damage
  if(abs(speed)>10){scatter(p);crime(1,'嚴重撞車')}
 }
 function honk(v){
  if(horn>0||!v)return
  horn=.94
  const p=v.pos,h=v.heading
  for(const n of people.concat(traffic)){
   if(n.down)continue
   const dx=n.a.position.x-p.x,dz=n.a.position.z-p.z
   const front=-dx*sin(h)-dz*cos(h),side=dx*cos(h)-dz*sin(h)
   if(front<0||front>18||abs(side)>1.8+front*.27)continue
   if(n.kind==='bike'){n.yielding=1.2;n.veer=side>0?1:-1}
   else if(!n.kind){
    n.flee=1.3
    n.dir=Math.sign(n.cross?dz*n.r.dx-dx*n.r.dz:dx*n.r.dx+dz*n.r.dz)||1
   }
  }
  tone(v.kind==='cycle'?976:392,.39,0,'triangle');tone(v.kind==='truck'?218:510,.41,.077,'triangle')
 }
 function wave(dt,v){
  horn=Math.max(0,horn-dt)
  flashes.forEach((f,i)=>{
   const r=(.94-horn-i*.1)/.6;f.visible=!!v&&horn>0&&r>0&&r<1
   if(f.visible){
    f.position.copy(player);f.position.y=.19;f.rotation.set(-pi/2,v.heading,0,'YXZ')
    f.scale.setScalar(2+r*15);f.material.opacity=1-r
   }
  })
  for(const f of pieces)if(f.t>0){
   f.t-=dt;f.v.y-=10*dt;f.obj.position.addScaledVector(f.v,dt)
   if(f.obj.position.y<.08){f.obj.position.y=.08;f.v.y=abs(f.v.y)*.28;f.v.x*=.8;f.v.z*=.8}
   f.obj.rotation.x+=f.v.y*dt*2;f.obj.rotation.z+=dt*2;f.obj.visible=f.t>0
  }
  for(const k of kiosks)if(!k.visible&&k.userData.repair>0){
   k.userData.repair-=dt
   if(k.userData.repair<=0){if(d(k.position,player)>5)k.visible=true;else k.userData.repair=1}
  }
 }
 function walkers(dt,local){
  for(const n of people){
   if(n.down){collapse(n,dt);continue}
   const p=n.surveyPos,r=n.r
   n.a.visible=d(p,local)<65
   if(!n.a.visible)continue
   n.flee=Math.max(0,(n.flee||0)-dt)
   const run=n.flee?3.6:n.rate
   if(n.cross){
    n.lane+=dt*n.dir*run
    if(n.lane*n.dir>r.width/2-.36)n.dir*=-1
   }else{
    n.s+=dt*n.dir*run
    if(n.s<1||n.s>r.len-1)n.dir=n.s<1?1:-1
   }
   const [x,z]=along(r,n.s,n.lane)
   p.set(x,0,z)
   place(n.a,x,z,Math.atan2(r.dx,r.dz)+(n.cross?-pi/2:0)+(n.dir>0?pi:0),.012)
   n.a.walk(dt,run*1.8)
  }
  for(const a of animals){
   a.wait-=dt
   const phase=t*.46+a.phase,dx=clamp(sin(phase)*2.4,-1,1)
   place(a.obj,a.x+dx*2.23,a.z,cos(phase)>0?0:pi)
   a.obj.visible=d(a.obj.position,player)<70
   for(const leg of a.legs)leg.limb.rotation.z=abs(dx)<.999?leg.dir*sin(t*7)*.36:0
  }
 }
 function pursuit(dt,local){
  let danger=false
  const count=[0,1,2,4][w.level]
  for(const [i,c] of cops.entries()){
   if(i>=count){c.active=c.obj.visible=false;continue}
   const feet=c.kind==='hunter'
   if(!c.active||d(player,c.obj.position)>107){
    const q=closest(local.x,local.z)
    const spawn=roads.flatMap(r=>[.2,.8].map(f=>along(r,r.len*f))).filter(([x,z])=>Math.abs(Math.hypot(x-local.x,z-local.z)-31)<9)
    const [x,z]=spawn.length?spawn[(i*7)%spawn.length]:nodes[q.r.a]
    c.p={x,z};c.active=c.obj.visible=true;c.heading=0;c.repath=0;place(c.obj,x,z)
   }
   const p=c.p,range=d(c.obj.position,player)
   c.repath-=dt
   if(c.repath<=0){c.path=pathTo(p.x,p.z,local.x,local.z);c.repath=.72}
   while(c.path.length&&Math.hypot(c.path[0][0]-p.x,c.path[0][1]-p.z)<1.42)c.path.shift()
   const target=range<11||!c.path.length?local:{x:c.path[0][0],z:c.path[0][1]}
   const dir=Math.atan2(p.x-target.x,p.z-target.z)
   const step=Math.min(d(p,target),dt*(feet?6.25:c.kind==='cycle'?9.65:12+w.level*2))
   const ahead={x:p.x-step*sin(dir),z:p.z-step*cos(dir)},world=street(ahead.x,ahead.z)
   const halt=animals.some(a=>d(world,a.obj.position)<1.89)&&!feet
   if(!halt&&range>(feet?.67:1.84)){
    if(!blocked(world.x,world.z,feet?.24:.72)){p.x=ahead.x;p.z=ahead.z}
    else if(feet){
     if(!blocked(world.x,c.obj.position.z,.24))p.x=ahead.x
     else if(!blocked(c.obj.position.x,world.z,.24))p.z=ahead.z
    }else{
     const s=closest(p.x,p.z);p.x+=(s.x-p.x)*dt*2;p.z+=(s.z-p.z)*dt*2
    }
   }
   c.heading+=angle(dir-c.heading)*clamp(dt*6)
   place(c.obj,p.x,p.z,c.heading)
   c.lights.forEach((m,j)=>m.visible=!!(Math.floor(t*8+j)%2))
   if(feet)c.obj.walk(dt,range>.8?6:0)
   if(range<(feet?1.9:4)&&!blocked((p.x+player.x)/2,(p.z+player.z)/2,.12))danger=true
  }
  if(w.level&&alarm<=0){
   alarm=2.2;tone(610,.38,0,'triangle');tone(845,.38,.26,'triangle')
  }
  const result=tickWanted(w,dt,danger)
  if(result==='caught'){
   journal.reward(850,0,0,-12);onCaught();message('被捕　·　罰款 ₹850　·　任務重置')
  }else if(result==='free')message('通緝解除')
  else if(result==='lower')message('通緝下降一級')
  if(!w.level)for(const b of barriers)b.visible=false
 }
 function update(dt,v){
  t+=dt;driver=v;crash-=dt;alarm-=dt
  const local=survey(player.x,player.z)
  walkers(dt,local);wave(dt,v);pursuit(dt,local)
 }
 function ui(){
  plates($('wanted'),w.level)
  $('pursuit').hidden=!w.level&&!w.lock
  $('pursuit').textContent=w.lock?'拘留中　'+Math.ceil(w.lock)+' 秒':w.capture>0?'拘捕中　'+Math.floor(w.capture/2.45*100)+'%':w.level===3?'直播追截　·　終極追捕':w.level===2?'人力三輪巡邏　·　Y 快速處理':'交警追截　·　Y 停車受罰'
  $('heatFX').style.opacity=String(w.level?.12*w.level+clamp(w.capture*.25):0)
 }
 function settle(speed,record){
  if(!w.level||w.level===3)return
  if(abs(speed)>1)return message('停車先可以處理罰單')
  if(w.level===2){record.deal=true;journal.reward(450);w.level=1;message('私下交易　·　誠信紀錄取消')}
  else {journal.reward(240);w.level=0;w.lock=12;message('接受罰單　·　等候 12 秒')}
  w.capture=0;w.clock=19
 }
 return {w,cops,animals,barriers,update,ui,collide,honk,impact,crime,settle}
}
