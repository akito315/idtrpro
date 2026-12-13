// Procedural third-person gait. Model units are metres, forward is local -Z.
import {T, V, clamp, sin, cos, pi, tau, hypot} from './art'

const mix=(a,b,w)=>a+(b-a)*w
function smooth(a,b,x){
 const t=clamp((x-a)/(b-a))
 return t*t*(3-2*t)
}
const follow=(x,y,k,dt)=>mix(x,y,1-Math.exp(-dt*k))
const wrap=a=>Math.atan2(sin(a),cos(a))

// Keep the controller independent from camera yaw and from the vehicle's speed.
// Returns the measured ground speed after testing both axes for obstructions.
export function onFoot(hero,player,clear,ground){
 let vx=0,vz=0,omega=0,altitude=0,up=0,windup=0,landing=0
 let yaw=0,speed=0,floor=0
 function reset(heading){
  yaw=heading
  speed=vx=vz=omega=altitude=up=windup=landing=0
  floor=ground(player.x,player.z)
  hero.position.copy(player);hero.position.y=floor
  hero.rotation.y=yaw
  hero.resetGait()
 }
 function jump(){
  if(!altitude&&!windup&&landing<.45)windup=.107
 }
 function step(dt,f,l,view,boost,stroll){
  if(dt<=0)return speed
  const intent=f||l,angle=intent?view+Math.atan2(l,f):yaw
  const delta=wrap(angle-yaw)
  // Short pivot on reversals instead of sliding backwards at full speed.
  const goal=intent?(boost?8.37:stroll?1.68:4.33)*(1-.94*smooth(.74,2.84,Math.abs(delta))):0
  const ax=-sin(angle)*goal-vx,az=-cos(angle)*goal-vz
  const brake=!intent||goal<speed
  const accel=altitude>0?6.3:brake?24.6:boost?17.8:15.4
  const d=Math.min(1,accel*dt/Math.max(.0001,hypot(ax,az)))
  vx+=ax*d;vz+=az*d
  const tx=player.x+vx*dt,tz=player.z+vz*dt
  if(clear(tx,player.z,.32))player.x=tx
  else vx=0
  if(clear(player.x,tz,.32))player.z=tz
  else vz=0
  const prev=speed
  speed=hypot(vx,vz)
  let turn=intent?delta:0
  if(speed>.32&&Math.abs(delta)<1.32)turn=wrap(Math.atan2(-vx,-vz)-yaw)
  omega=follow(omega,clamp(turn*13,-12.8,12.8),28,dt)
  if(intent&&Math.abs(omega*dt)>Math.abs(delta)&&delta*omega>0)omega=delta/dt
  yaw=wrap(yaw+omega*dt)
  if(windup>0){
   windup=Math.max(0,windup-dt)
   if(!windup)up=5.67
  }
  landing=Math.max(0,landing-dt/.27)
  if(up||altitude){
   altitude+=up*dt-8.5*dt*dt
   up-=17*dt
   if(altitude<0){altitude=up=0;landing=1}
  }
  floor=follow(floor,ground(player.x,player.z),33,dt)
  hero.position.set(player.x,floor,player.z)
  hero.rotation.y=yaw
  const load=windup?sin(pi*windup/.107):landing**1.4*sin(pi*landing)*1.94
  hero.walk(dt,speed,altitude,up,load,omega,(speed-prev)/dt)
  return speed
 }
 return {step,reset,jump,get height(){return floor+altitude*.42}}
}

const lower=.415, upper=.415, ankleOffset=.063, sole=.1095
const vec=V(),inv=new T.Quaternion(),rot=new T.Euler()
// The authored shin and thigh each have a small lateral offset. Remove those
// first, then solve the sagittal triangle for the hip and knee flexion angles.
function solve({leg,knee,ankle},foot,body,side){
 inv.copy(body.quaternion).invert()
 vec.copy(foot.target).sub(body.position).applyQuaternion(inv).sub(leg.position)
 const dy=Math.sqrt(Math.max(.0001,vec.x*vec.x+vec.y*vec.y-ankleOffset**2))
 const d=hypot(dy,vec.z)
 const bend=Math.acos(clamp(d/(upper+lower),.001,1))
 const tilt=Math.atan2(vec.x,-vec.y)-Math.atan2(side*ankleOffset,dy)
 leg.rotation.set(Math.atan2(-vec.z,dy)+bend,0,tilt,'ZXY')
 knee.rotation.x=-2*bend
 inv.copy(body.quaternion).multiply(leg.quaternion).multiply(knee.quaternion).invert()
 ankle.quaternion.setFromEuler(rot.set(foot.pitch,foot.yaw,0,'YXZ')).premultiply(inv)
}

function footState(){
 return {target:V(),anchor:V(),fixed:false,offset:V(),yaw:0,pitch:0}
}
export function animateTraveller({base,body,chest,neck,bag,legs,arms,shade}){
 let clock=0,cycle=0,gait=0,v=0,lean=0,steer=0,air=0,jumpSide=1
 const feet=[footState(),footState()]
 const pelvis=V(),hip=V(),world=V()
 base.resetGait=()=>{
  cycle=.022
  v=lean=steer=air=gait=0
  for(let foot of feet){foot.fixed=false;foot.offset.set(0,0,0)}
  base.walk(0,0)
 }
 base.walk=(dt,speed,jump=0,up=0,load=0,turn=0,accel=0)=>{
  clock+=dt
  const breath=sin(clock*2.29)+.21*sin(clock*4.58+.37)
  const pivot=smooth(.6,9,Math.abs(turn))
  const walking=Math.max(speed,pivot*.94)
  v=follow(v,walking,18,dt)
  gait=follow(gait,smooth(.04,1.43,walking),speed>.2?16:14,dt)
  steer=follow(steer,clamp(turn/6,-1,1),12,dt)
  lean=follow(lean,clamp(accel/17,-1,1),10,dt)
  const jog=smooth(1.83,3.82,v),run=smooth(4.25,8.33,v)
  // Cadence is in full strides per second. Contact shortens as speed rises.
  const cadence=1.054+.48*jog+.41*run
  const stride=Math.max(1.47,v/cadence)
  const stance=Math.min(.587,(.86+.047*jog+.042*run)/stride)
  if(jump>0&&air===0)jumpSide=cos(tau*cycle)<0?-1:1
  air=smooth(0,.39,jump)
  cycle=(cycle+dt*walking/stride*(1-.92*air))%1
  const phase=tau*cycle,weight=gait*(1-air)
  const sway=cos(phase)
  const hipYaw=.112*sin(phase)*weight+.024*sin(clock*.95)*(1-gait)
  const hipRoll=.047*sway*weight+.017*sin(clock*1.08)*(1-gait)
  body.rotation.set(0,hipYaw,hipRoll,'YXZ')
  const lateral=-sway*(.036-.021*jog)*weight+.014*(1-gait)*sin(clock*1.09)
  let height=mix(.927+.002*breath,.892-.045*jog-.024*run+(.021-.069*jog)*cos(phase*2-.24),weight)
  height+=jump-load*.132
  // Contact anchors are stored on the street, not in the rotating pelvis.
  // During recovery the toe folds back, clears the ground and reaches forward.
  for(let j=0;j<2;j++){
   const side=j?1:-1,foot=feet[j]
   const t=(cycle+j*.5+stance*.5)%1
   const planted=t<stance
   const p=t/stance,u=clamp((t-stance)/(1-stance))
   const half=stance*stride*.5,bias=.038+.048*jog
   const swing=u*(1-u)*(1-2*u)
   const fore=planted?(p*2-1)*half:
    half*(1-2*smooth(0,1,u))+Math.min(2.48,stride*(1-stance))*swing
   const heel=.208-.125*jog,toe=-.534-.247*jog
   let roll=planted?heel*(1-smooth(0,.22,p))+toe*smooth(.69,1,p):
    toe-.32*jog*sin(pi*u)+(.63*heel-toe)*smooth(.23,.88,u)+.37*heel*smooth(.86,1,u)
   const clear=planted?0:(.076+.183*jog+.132*run)*sin(pi*u)**1.48*(1+.47*cos(pi*u))
   const leading=side===jumpSide
   const yLift=leading?.245+.107*clamp(up/5):.14+.11*clamp(-up/5)
   const airZ=leading?-.228:.364
   roll=mix(roll*gait,leading?-.14:-.79,air)
   let z=mix(mix(-.057*side,(bias+fore)*(1-.64*pivot),gait),airZ,air)
   const x=side*(.139-.039*gait+.028*air+.014*sin(pi*u))
   const heading=base.rotation.y
   world.set(x,0,z).applyQuaternion(base.quaternion).add(base.position)
   if(planted&&gait>.91&&jump===0&&Math.abs(turn)<1.75){
    if(!foot.fixed){
     foot.anchor.copy(world).add(foot.offset)
     foot.fixed=true
    }
    foot.offset.copy(foot.anchor).sub(world);foot.offset.y=0
    foot.offset.clampLength(0,.068)
   }else{
    foot.fixed=false
    foot.offset.multiplyScalar(Math.exp(-dt*19))
   }
   // Roll around the heel at touchdown, and the ball of the foot at push-off.
   const edge=roll>0?.094:-.172
   const rollZ=edge*(1-cos(roll))+sole*sin(roll)
   const ankleY=sole*cos(roll)+edge*sin(roll)+jump+weight*clear+air*yLift
   foot.pitch=roll;foot.yaw=-side*(.123-.067*gait)+steer*.086
   foot.target.set(x+foot.offset.x*cos(heading)-foot.offset.z*sin(heading)+sin(foot.yaw)*rollZ,
    ankleY,z+foot.offset.x*sin(heading)+foot.offset.z*cos(heading)+cos(foot.yaw)*rollZ)
   // Lower the shared pelvis if either planted leg would otherwise stretch.
   hip.set(.081*side,0,0).applyQuaternion(body.quaternion)
   const dx=foot.target.x-hip.x-lateral,dz=foot.target.z-hip.z
   const reach=Math.sqrt(Math.max(.05,(upper+lower-.002)**2+ankleOffset**2-dx*dx-dz*dz))
   height=Math.min(height,ankleY+reach-hip.y)
  }
  pelvis.set(lateral,height,0)
  body.position.copy(pelvis).sub(vec.set(0,.939,0).applyQuaternion(body.quaternion))
  for(let j=0;j<2;j++)solve(legs[j],feet[j],body,j?1:-1)
  const pitch=-.044-gait*(.021+.114*jog+.104*run)-.113*lean-.151*load-.076*air
  const bank=steer*(.076+.17*gait)
  const twist=-.108*sin(phase-.31)*weight+.165*steer
  chest.rotation.set(pitch+.006*breath,twist-hipYaw,bank-hipRoll*.67,'YXZ')
  chest.position.y=.973+.0039*breath+.005*weight*sin(phase*2)
  neck.rotation.set(-pitch*.69+.014*sin(clock*1.53)+.012*weight*cos(phase*2),-.69*twist+.312*steer+.107*sin(clock*.96)*(1-gait),-.72*bank-hipRoll*.37,'YXZ')
  bag.position.y=1.432+.014*weight*sin(2*phase-.94)-.019*load
  bag.rotation.set(-.04*lean-.054*load,.035*weight*sin(phase-1.1),.03*weight*cos(phase-.54)-.051*steer)
  shade.scale.set(1.13+jump*.29,.693+jump*.28,1)
  for(let j=0;j<2;j++){
   const side=j?1:-1,{arm,elbow,wrist}=arms[j]
   const swing=side*sin(phase-.122)
   const drive=swing*weight
   const free=1-gait
   const lift=side===jumpSide?-1:1
   arm.rotation.set(-.179+.075*side*free-.047*gait-.092*jog-(.402+.211*jog+.222*run)*drive+
    .024*sin(clock*1.81+j)*free+.413*air*lift-.319*load,
    -side*(.086+.118*jog),side*(.041+.048*jog+.48*air+.125*load)+bank*.32,'ZXY')
   elbow.rotation.x=.289+.109*gait+.626*jog+.25*run-.203*drive+.092*air+.033*free*breath
   elbow.rotation.z=-side*(.065+.124*jog)
   wrist.rotation.set(.035+.097*weight*side*sin(phase-.89),.086*side,.071*drive)
  }
 }
 base.resetGait()
 return base
}
