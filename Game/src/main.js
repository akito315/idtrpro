import {passport} from './passport'
import {night} from './finish'
import {graphic} from './art'
import {kiosks} from './market'
import {onFoot} from './locomotion'
import {street,survey,place,ground} from './peninsula'
import {roads,rivers,lots,park,green,district,blocked,pathTo,nodes,films,closest,along,X,Z,solids} from './atlas.mjs'
import {streetLife} from './streetLife'
import {fleet,contact} from './cityRules.mjs'
import {commute,build} from './commute'
import {seat} from './fleet'
import {chapters,startStory,updateStory,events,round as makeRound,press as gamePress,advance as gameStep,dishes} from './episodes.mjs'
import {eventView} from './eventView'
import {Batch,paint} from './art'
import {cinema} from './cinema'
import {T,scene,group,shadow,pi,tau,V,sin,cos,abs,hypot,clamp,round,rng,pick} from './art.js'
import {city,blocks,lampPoints} from './city.js'
import {human} from './people'

const $=id=>document.getElementById(id), screen=$('world')
const distance=(a,b)=>hypot(a.x-b.x,a.z-b.z),wrap=a=>Math.atan2(sin(a),cos(a))
const keys=new Set(),key=(...names)=>names.some(x=>keys.has(x))
const player=street(-2.42,68),vehicles=[],traffic=[],people=[]
let draw,renderer,sky,sun,hero,marker,driver=null,nearby=null,paused=false,elapsed=0,speed=0,yaw=0,view=0,pitch=.068,walker,stroll=false,drag=null,manual=0,notice=0,sound=true
const cam=new T.PerspectiveCamera(55,1,.06,460)
const jobs=[
 {name:'市集速遞',pay:650,stops:[[0,39,'去市集攞貨'],[-40,33,'去 Kala Qila 送貨'],[-71,-18,'過河去 Jio World Drive 送貨']]},
 {name:'的士生意',pay:900,stops:[[-17,-63,'揸車去 BKC 接客'],[59,-64,'去 One BKC'],[118,-3,'送客去車站']]},
 {name:'環城挑戰',pay:1500,stops:[[92,48,'去 Sion 起點'],[45,70,'穿過 Sion'],[0,86,'去市集南口'],[-77,65,'經工場上橋'],[-124,-3,'過河完成賽事']]}
]
let life,updateTraffic,story=null,activity=null,rider,station=0,nextBeat=0,beat=0,dance=0,oldSpeed=0,oldYaw=0,boarding=0,from=V()
const record={mods:{},reels:0,stories:0,events:0,deal:false,best:{}},collect=[]
try{Object.assign(record,JSON.parse(localStorage.getItem('bharat06')))}catch{}
function storeProgress(){try{localStorage.setItem('bharat06',JSON.stringify(record))}catch{}}
const count=mask=>mask.toString(2).split('1').length-1
const activeJob=()=>story?chapters[story.id]:jobs[job]
const activeStep=()=>story?story.stage:stage

let job=0,stage=0,cash=1250,lap=0,timer=null,target=V(),route=[]
try{
 const stored=JSON.parse(localStorage.getItem('rushSave1'))
 if(stored&&jobs[stored.job]?.stops[stored.stage])({job,stage,cash,lap}=stored)
}catch{}
function save(){
 try{localStorage.setItem('rushSave1',JSON.stringify({job,stage:job===2?0:stage,cash,lap}))}catch{}
}
function message(text){$('toast').textContent=text;$('toast').style.opacity=1;notice=2.6}
const journal=passport({$,player,street,distance,kiosks,message})
function objective(){
 const mission=activeJob(),i=activeStep(),stop=mission.stops[i]
 street(stop[0],stop[1],target)
 marker.position.copy(target)
 $('mission').textContent=(mission.title||mission.name)+'　'+(i+1)+' / '+mission.stops.length
 $('task').textContent=stop[2]
 $('amount').textContent='∞'
}
function progress(dt){
 if(story){chapterTick(dt);return}
 if(timer!==null){
  timer-=dt
  $('task').textContent=jobs[job].stops[stage][2]+'　'+Math.ceil(timer)+'s'
  if(timer<=0){timer=null;stage=0;objective();message('時間到！返去起點再挑戰');return}
 }
 if(distance(player,target)>(job===2?6:4.6))return
 if(job!==0&&!driver){if(notice<=0)message('呢個任務要揸車先可以繼續');return}
 let mission=jobs[job]
 stage++
 if(stage>=mission.stops.length){
  cash+=mission.pay
  message(mission.name+'完成！  + ₹ '+mission.pay.toLocaleString('en-IN'))
  timer=null;stage=0;job=(job+1)%jobs.length;if(!job)lap++
  chime([392,493.88,587,784])
 }else{
  if(job===2&&!timer)timer=60
  message(job===0?(stage===1?'攞到貨！下一站係 Kala Qila':'最後一站，過河去 Jio World Drive！'):job===1?(stage===1?'乘客已經上車':'到咗！再送埋下一位'):'環城挑戰　'+Math.ceil(timer)+' 秒')
  chime([523,659])
 }
 objective();save()
}
let audio,motor,gain,ambience=1
function startAudio(){
 if(!sound||!window.AudioContext)return
 if(!audio){
  audio=new AudioContext()
  motor=audio.createOscillator();gain=audio.createGain();motor.type='triangle';gain.gain.value=0
  motor.connect(gain);gain.connect(audio.destination);motor.start()
 }
 if(audio.state==='suspended')audio.resume()
}
function tone(f,d=.13,delay=0,type='sine',volume=.12){
 if(!sound||!audio)return
 const o=audio.createOscillator(),g=audio.createGain(),t=audio.currentTime+delay
 o.type=type;o.frequency.value=f;o.connect(g);g.connect(audio.destination)
 g.gain.setValueAtTime(volume,t);g.gain.exponentialRampToValueAtTime(.0001,t+d);o.start(t);o.stop(t+d)
}
function chime(notes){notes.forEach((n,i)=>tone(n,.45,i*.093))}
function toggleSound(){
 sound=!sound;$('speaker').setAttribute('href',sound?'#sound':'#mute')
 if(!sound&&gain)gain.gain.value=0
 if(sound){startAudio();tone(676)}
}
let evening=false,ambient
const lamps=[]
function daylight(dt){
 night.value+=(Number(evening)-night.value)*(1-Math.exp(-6*dt))
 const t=night.value
 sun.intensity=4.36-4.126*t
 sun.color.set(0xffd6a8).lerp(new T.Color(0xb4d3ff),t)
 ambient.intensity=1.48-1.141*t
 ambient.color.set(0xd1e0f5).lerp(new T.Color(0x91bdfa),t)
 ambient.groundColor.set(0xe3c4a5).lerp(new T.Color(0x937760),t)
 scene.fog.color.set(0xd3c6b7).lerp(new T.Color(0x2b3441),t)
 graphic.emissive.setScalar(.025+.408*t)
 graphic.emissiveMap=graphic.map
 if(t<.002){for(const lamp of lamps)lamp.intensity=0;return}
 lampPoints.sort((a,b)=>a.distanceToSquared(player)-b.distanceToSquared(player))
 lamps.forEach((lamp,j)=>{
  lamp.intensity=t*(j===0&&driver?83:138)
  if(j===0&&driver)lamp.position.set(player.x-sin(yaw)*3,1.15,player.z-cos(yaw)*3)
  else lamp.position.copy(lampPoints[j])
 })
}
function init(){
 renderer=new T.WebGLRenderer({canvas:screen,antialias:true,alpha:false,powerPreference:'high-performance'})
 draw=cinema(renderer)
 renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFShadowMap
 scene.background=new T.Color(0xffcf9d);scene.fog=new T.FogExp2(0xcfc2b5,.0066)
 ambient=new T.HemisphereLight(0xd1e0f5,0xe3c4a5,1.48)
 scene.add(ambient)

 for(let j=0;j<4;j++){
  const lamp=new T.PointLight(0xffb875,0,17,1.8);lamps.push(lamp);scene.add(lamp)
 }
 sun=new T.DirectionalLight(0xffd3a2,4.39)
 sun.castShadow=true;sun.shadow.mapSize.set(2048,2048)
 Object.assign(sun.shadow.camera,{left:-32,right:32,top:32,bottom:-32,near:1,far:145})
 sun.shadow.normalBias=.022;sun.shadow.bias=-.000068;sun.shadow.radius=1.73
 scene.add(sun,sun.target)
 daylight(0)
 hero=human(scene);walker=onFoot(hero,player,clear,ground);walker.reset(-.171)
 sky=city()
 rider=human(scene);rider.visible=false
 for(const [kind,x,z,a] of [['auto',-.314,66.64,0],['taxi',-5,47,0],['bike',5.33,62,pi],['truck',-5,80,0],['cycle',4.9,36,pi]]){
  const model=place(build(kind),x,z,a)
  vehicles.push({model,pos:model.position,kind,heading:a,home:[x,z,a]})
 }
 for(let i=0;i<roads.length;i+=3){
  const r=roads[i]
  if(r.width<9||r.a==='gate'||r.b==='gate'||r.a==='bazaar')continue
  const [x,z]=along(r,r.len*.52,r.width/2-1.1),a=Math.atan2(r.dx,r.dz)
  const kind=pick(['auto','taxi','cycle','bike'])
  const model=place(build(kind),x,z,a)
  vehicles.push({model,pos:model.position,kind,heading:a})
 }
 life=streetLife({$,player,people,traffic,kiosks,journal,message,tone,blocked,onCaught(){
  speed=0;stage=0;timer=null;story=null;objective();save()
 }})
 updateTraffic=commute(traffic,player,life,tone)
 updateTraffic(0);life.update(0,null)
 for(const [i,k] of films.entries()){
  const b=new Batch(paint)
  for(const j of [-1,1]){
   b.tube(0xffbe32,0,0,j*.078,.268,.042,24,1,pi/2)
   for(let n=0;n<5;n++)b.tube(0x392913,.16*sin(n*tau/5),.16*cos(n*tau/5),j*.105,.055,.015,10,1,pi/2)
  }
  b.tube(0x302839,0,0,0,.217,.126,18,1,pi/2)
  const [x,z]=nodes[k],obj=b.finish(scene,x,1,z)
  obj.visible=!(record.reels&(1<<i));collect.push(obj)
 }
 marker=group(scene)
 const ring=new T.Mesh(new T.RingGeometry(3.25,3.46,48),new T.MeshBasicMaterial({color:0xffcd1f,side:T.DoubleSide}))
 ring.rotation.x=-pi/2;ring.position.y=.048;marker.add(ring)
 const beam=new T.Mesh(new T.CylinderGeometry(3.435,3.435,1.27,48,1,true),new T.ShaderMaterial({
 vertexShader:'varying float h; void main(){h=uv.y;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
 fragmentShader:'varying float h;void main(){gl_FragColor=vec4(1.,.78,.045,.53*(1.-h));}',
 transparent:true,depthWrite:false,side:T.DoubleSide
 }))
 beam.position.y=.648;marker.add(beam)
 objective();resize();bind();refreshKeys()
}
let detail=1,slow=0,frames=0
function resize(){
 cam.aspect=innerWidth/innerHeight;cam.updateProjectionMatrix()
 renderer.setPixelRatio(Math.min(devicePixelRatio,1.5,Math.sqrt(2400000/(innerWidth*innerHeight)))*detail)
 renderer.setSize(innerWidth,innerHeight,false)
 if(paused)draw(scene,cam,detail===1)
}

function clear(x,z,r){
 if(blocked(x,z,r))return false
 for(const o of kiosks){
  if(!o.visible)continue
  const a=x-o.position.x,b=z-o.position.z
  if(abs(a)+abs(b)>6)continue
  const ang=o.rotation.y
  if(abs(a*cos(ang)-b*sin(ang))<1.02+r&&abs(a*sin(ang)+b*cos(ang))<.48+r)return false
 }
 for(const v of vehicles){
  if(v===driver)continue
  const dx=x-v.pos.x,dz=z-v.pos.z
  if(abs(dx)+abs(dz)>6)continue
  const c=cos(v.heading),s=sin(v.heading),f=fleet[v.kind]
  if(abs(dx*c-dz*s)<f.w+r&&abs(dx*s+dz*c)<f.l+r)return false
 }
 return true
}
function nearest(){
 let best=3.4,v=null
 for(let x of vehicles){const d=distance(player,x.pos);if(d<best){v=x;best=d}}
 for(const t of traffic)if(t.v<6&&distance(player,t.a.position)<best){best=distance(player,t.a.position);v=t}
 return v
}
function tune(v){
 v.tuned=!!record.mods[v.kind]
 v.extra=v.tuned?(v.kind==='bike'?.18:v.kind==='auto'?.09:0):0
 v.model.scale.x=v.kind==='auto'&&v.tuned?1.11:1
 if(v.tuned&&v.kind==='bike'&&!v.boxes){
  const b=new Batch(paint)
  for(const i of [-1,1])b.soft(0x654434,i*.313,.681,.594,.302,.422,.517)
  v.boxes=b.finish(v.model)
 }
}
function getIn(v){
 from.copy(player);boarding=.46
 if(v.a){
  traffic.splice(traffic.indexOf(v),1)
  if(v.a.userData.biker)v.a.userData.biker.visible=false
  const agent=human(scene,4),p=v.a.position,q=closest(p.x,p.z)
  place(agent,p.x+1.4,p.z)
  people.push({a:agent,r:q.r,s:q.s,surveyPos:p.clone(),lane:q.r.width*.45,dir:1,rate:1.58,cross:false,flee:3})
  v={model:v.a,pos:p,heading:v.a.rotation.y,kind:v.kind}
  vehicles.push(v);life.crime(1,'強行接管車輛')
 }
 driver=v;tune(v);hero.visible=false;player.copy(v.pos);yaw=v.heading;speed=0
}
function toggleVehicle(){
 if(paused||life.w.lock>0)return
 if(driver){
  if(abs(speed)>4){message('減速先可以落車');return}
  let exit
  for(let i of [-1,1])for(let len of [1.62,2.33]){
   let x=player.x+cos(yaw)*i*len,z=player.z-sin(yaw)*i*len
   if(!exit&&clear(x,z,.323)){exit=V(x,0,z);break}
  }
  if(!exit){message('揾個闊啲嘅位泊車');return}
  player.copy(exit);rider.visible=false;driver.tip=0;driver.model.rotation.z=0;driver=null;hero.visible=true;speed=0;walker.reset(view)
 }else{
  const v=nearest()
  if(!v){message('行近泊低或慢駛嘅車再撳 F');return}
  getIn(v)
 }
 manual=0;refreshKeys();tone(119,.21,0,'triangle')
}
function refreshKeys(){
 const rows=driver?[[['W','A','S','D'],'駕駛'],[['Space'],'手掣'],[['H'],'響號'],[['M'],'地圖']]:[[['W','A','S','D'],'移動'],[['Shift'],'跑步'],[['C'],stroll?'恢復小跑':'慢行'],[['Space'],'跳躍'],[['M'],'地圖']]
 rows.push([['J'],'主線／挑戰／車房'],[['G'],'航拍'])
 $('keys').innerHTML=rows.map(([arr,desc])=>'<div>'+arr.map(k=>'<kbd>'+k+'</kbd>').join('')+'<span>'+desc+'</span></div>').join('')
}
function move(dt){
 if(life.w.lock>0){speed=0;life.update(dt,driver);updateTraffic(dt);return}
 oldSpeed=speed;oldYaw=yaw
 let f=Number(key('KeyW','ArrowUp'))-Number(key('KeyS','ArrowDown'))
 let l=Number(key('KeyA','ArrowLeft'))-Number(key('KeyD','ArrowRight'))
 if(!driver||drone)view=wrap(view+dt*(Number(key('KeyQ'))-Number(key('KeyE')))*2.124)
 const boost=key('ShiftLeft','ShiftRight')
 if(driver){
  const kind=driver.kind,v=fleet[kind],mod=driver.tuned
  const brake=key('Space'),max=v.limit*(boost?1.24:1)*(mod&&kind==='cycle'?.88:1)
  if(driver.tip>0){
   driver.tip=Math.max(0,driver.tip-dt);speed=0
   driver.model.rotation.z=driver.roll*1.47*sin(pi*driver.tip/2.3)**.53
  }else{
   if(f&&!brake)speed+=f*dt*(speed*f<0?18:v.acc*(boost?1.34:1)*(mod&&kind==='cycle'?1.65:1))
   else speed-=Math.sign(speed)*Math.min(abs(speed),dt*(brake?(mod&&kind==='truck'?12:23):4.3))
   speed=clamp(speed,-Math.min(7,max*.38),max)
   const turn=clamp(speed/3,-1,1)*v.turn*(1-.013*abs(speed))*(brake?1.28:1)
   yaw=wrap(yaw+dt*l*turn)
   const lean=kind==='bike'?.456:kind==='auto'?(mod?-.09:-.231):-.062
   driver.model.rotation.z+=(l*clamp(speed/14,-1,1)*lean-driver.model.rotation.z)*dt*6
   if(kind==='auto'&&!mod&&abs(speed)>20&&abs(driver.model.rotation.z)>.20){
    driver.tip=2.3;driver.roll=-l||1;life.impact(driver,speed,player);speed=0
   }
   const x=player.x-sin(yaw)*speed*dt,z=player.z-cos(yaw)*speed*dt
   const dragFactor=life.collide(driver,{x,z},speed)
   const hit=traffic.some(t=>{
    const p=t.a.position,g=fleet[t.kind],a=t.a.rotation.y
    if(distance(player,p)>v.l+g.l+3)return false
    for(const k of [g.l-g.w,0,g.w-g.l]){
     const q={x:p.x+k*sin(a),z:p.z+k*cos(a)}
     if(distance(player,q)>hypot(x-q.x,z-q.z)&&contact(kind,yaw,player,{x,z},q,g.w,driver.extra))return true
    }
    return false
   })
   const radius=v.w+driver.extra-.06
   const length=Math.max(0,v.l-radius)
   const canGo=[0,Math.sign(speed)*length,Math.sign(speed)*length*.5].every(k=>{
    const a=x-k*sin(yaw),b=z-k*cos(yaw)
    return clear(a,b,radius)
   })
   if(canGo&&!hit){player.x=x;player.z=z;speed*=dragFactor}
   else{if(abs(speed)>4){tone(67,.26,0,'triangle');life.impact(driver,speed,player)}speed*=-.18}
  }
  driver.heading=yaw;driver.pos.copy(player);driver.model.rotation.order='YXZ';driver.model.rotation.y=yaw
  boarding=Math.max(0,boarding-dt)
  rider.visible=kind==='auto'||kind==='bike'||kind==='cycle'||boarding>0
  if(rider.visible){
   seat(rider,kind,elapsed*speed*.5)
   rider.position.copy(player).addScaledVector(V(sin(yaw),0,cos(yaw)),kind==='auto'?-.331:.06)
   rider.position.y=kind==='auto'?-.16:-.036
   rider.position.lerp(from,boarding/.46)
   rider.rotation.copy(driver.model.rotation);rider.rotation.y+=boarding*2
  }
  if(!drone&&!drag&&manual<=0)view+=wrap(yaw-view)*(1-Math.exp(-6*dt))
 }else{
  speed=walker.step(dt,f,l,view,boost&&journal.canRun(),stroll)
 }
 if(gain){
  gain.gain.setTargetAtTime(driver&&sound?.1:0,audio.currentTime,.05)
  motor.frequency.setTargetAtTime(46+abs(speed)*4.3,audio.currentTime,.04)
 }
 journal.tick(dt,!driver&&boost&&speed>5);updateTraffic(dt);life.update(dt,driver)
 if(!life.w.lock)progress(dt)
 music(dt)
 if(dance>0&&!driver){
  dance-=dt;hero.rig.arms.forEach(({arm},i)=>arm.rotation.z=(i?1:-1)*(1.45+.75*sin(dance*12)))
  hero.rig.body.rotation.z=sin(dance*9)*.24
 }
 for(const [i,obj] of collect.entries())if(obj.visible){
  obj.rotation.y=elapsed*2;obj.position.y=1.12+sin(elapsed*3+i)*.144
  if(distance(player,obj.position)<(driver?.kind==='bike'&&driver.tuned?5:2.5)){
   obj.visible=false;record.reels|=1<<i;storeProgress();chime([523,784,1046])
   message('收集膠卷　'+count(record.reels)+' / '+films.length)
  }
 }
}
function camera(){
 if(drone){aerial();return}
 scene.fog.density=.0066
 if(sun.shadow.camera.far!==145){
  Object.assign(sun.shadow.camera,{left:-32,right:32,top:32,bottom:-32,near:1,far:145})
  sun.shadow.camera.updateProjectionMatrix()
 }
 const dist=driver?(driver.kind==='truck'?10.6:6.52):walkCam
 let offset=driver?0:Math.min(.58,.122*walkCam)
 let x=player.x+cos(view)*offset,z=player.z-sin(view)*offset
 if(blocked(x,z,.04,true)){x=player.x;z=player.z}
 let len=dist
 for(let i=.5;i<dist;i+=.175)if(blocked(x+i*sin(view),z+i*cos(view),.03,true)){len=i-.18;break}
 cam.position.set(x+sin(view)*len,(driver?(driver.kind==='truck'?3.15:1.968):1.374+walker.height)+len*Math.tan(pitch+(driver?.119:0)),z+cos(view)*len)
 cam.rotation.set(-pitch-(driver?.119:0),view,0,'YXZ')
 cam.updateMatrixWorld();sky.position.copy(cam.position)
 const sx=round(player.x/2)*2,sz=round(player.z/2)*2
 sun.position.set(sx-11,19,sz-53);sun.target.position.set(sx,0,sz)
 for(const b of blocks){
  const dx=b.position.x-player.x,dz=b.position.z-player.z
  const side=abs(dx*cos(view)-dz*sin(view)),ahead=-dx*sin(view)-dz*cos(view)
  const far=b.userData.h>16?174:b.userData.h?113:70
  b.visible=ahead>-29&&hypot(dx,dz)<far*(detail===1?1:.77)&&(side<28||ahead>side*.58)
 }
 for(let {model,pos} of vehicles)model.visible=distance(pos,player)<101
}
function drawMap(full=false){
 const x=player.x,z=player.z
 route=[[x,z],...pathTo(x,z,target.x,target.z),[target.x,target.z]]
 const c=$(full?'map':'mini').getContext('2d'),r=c.canvas.width/2,s=full?r/193:r/69
 c.save();c.fillStyle='#101924';c.fillRect(0,0,r*2,r*2)
 c.translate(r,r)
 if(!full)c.rotate(view)
 c.scale(s,s)
 if(!full)c.translate(-x,-z)
 function path(points){
  c.beginPath();for(const [u,v] of points)c.lineTo(u,v)
 }
 c.fillStyle='#424653';c.fillRect(-X,-Z,2*X,2*Z)
 path(green);c.fillStyle='#42735e';c.fill()
 c.lineJoin=c.lineCap='round'
 for(const line of rivers){
  c.strokeStyle='#297794';c.lineWidth=line===rivers[0]?14:8;path(line);c.stroke()
 }
 for(const o of lots){
  c.save();c.translate(o.x,o.z);c.rotate(-o.a)
  c.fillStyle=['#252d37','#302525','#202d36','#2f2825'][o.kind]
  c.fillRect(-o.w,-o.d,o.w*2,o.d*2);c.restore()
 }
 for(let j=0;j<2;j++)for(const e of roads){
  path([nodes[e.a],nodes[e.b]])
  c.lineWidth=e.width*(j?.73:1);c.strokeStyle=j?'#999b9d':'#363b44';c.stroke()
 }
 for(const obj of collect)if(obj.visible){c.fillStyle='#ffa854';c.fillRect(obj.position.x-1.73,obj.position.z-1.73,3.46,3.46)}
 for(const {obj,active} of life.cops)if(active){c.fillStyle='#ff4d4a';c.beginPath();c.arc(obj.position.x,obj.position.z,2.73,0,tau);c.fill()}
 c.strokeStyle='#171827';c.lineWidth=4.97;c.lineJoin='round';c.lineCap='round'
 path(route);c.stroke()
 c.strokeStyle='#ffcc22';c.lineWidth=3.23;c.stroke()
 for(let a of vehicles){
  if(a===driver||distance(a.pos,player)<5)continue
  c.fillStyle='#64efff';c.strokeStyle='#131827';c.lineWidth=.85;c.beginPath();c.arc(a.pos.x,a.pos.z,full?2.87:1.91,0,tau);c.fill();c.stroke()
 }
 if(full){
  journal.locations.forEach((p,i)=>{
   if(journal.stamped(i))return
   c.strokeStyle='#fff';c.lineWidth=1.4;c.beginPath();c.arc(p.x,p.z,4.6,0,tau);c.stroke()
  })
  c.font='bold 9px Stats';c.textAlign='center'
  for(const [x,z,name] of [[-148,-91,'BANDRA EAST'],[39,-106,'BKC'],[22,-7,'NATURE PARK'],[108,87,'SION'],[-41,89,'DHARAVI'],[139,-36,'KURLA'],[-39,4,'MITHI']]){
   c.strokeStyle='#172533';c.lineWidth=2.3;c.strokeText(name,x,z);c.fillStyle='#fff';c.fillText(name,x,z)
  }
 }
 const scale=full?1:Math.min(1,58/distance(player,target))
 c.save();c.translate(player.x+(target.x-player.x)*scale,player.z+(target.z-player.z)*scale);c.rotate(pi/4-(full?0:view))
 c.fillStyle='#ffcd14';c.strokeStyle='#171423';c.lineWidth=1.49;c.fillRect(-4.3,-4.3,8.6,8.6);c.strokeRect(-4.3,-4.3,8.6,8.6);c.restore()
 c.translate(player.x,player.z);c.rotate(-(driver?yaw:view))
 c.fillStyle='white';c.strokeStyle='#121123';c.lineWidth=1.38
 c.beginPath();c.moveTo(0,-8.22);c.lineTo(6.31,6.39);c.lineTo(0,3.86);c.lineTo(-6.31,6.39);c.closePath();c.fill();c.stroke()
 c.restore()
 const nx=full?r:r+r*.866*sin(view),ny=full?59:r-r*.866*cos(view)
 c.fillStyle='#141724';c.beginPath();c.arc(nx,ny,22,0,tau);c.fill()
 c.font='bold 27px Arial';c.textAlign='center';c.fillStyle='white';c.fillText('N',nx,ny+10)
}
function hud(){
 journal.show(!driver);life.ui()
 nearby=driver||nearest()
 let action=$('action')
 action.hidden=!nearby
 $('race').hidden=nearby?.kind!=='auto'
 let txt=driver?'落車':nearby?.a?'接管':'上車'
 if(action.dataset.mode!==txt){action.dataset.mode=txt;action.innerHTML='<kbd>F</kbd>'+txt}
 let time=((evening?21:17)*60+30+Math.floor(elapsed/12))%1440
 $('clock').textContent=String(Math.floor(time/60)).padStart(2,'0')+':'+String(time%60).padStart(2,'0')
 $('speed').innerHTML=driver?round(abs(speed)*3.6)+' <small>KM/H</small>':''
 const local=survey(player.x,player.z)
 const zone=district(local.x,local.z)
 $('zone').textContent=zone
 const pos=target.clone();pos.y=2.32+sin(elapsed*2.71)*.16;pos.project(cam)
 const dist=distance(player,target),pin=$('marker')
 let mx=(pos.x+1)*.5,my=(1-pos.y)*.5
 if(pos.z>1||pos.z<0){mx=pos.x>0?.048:.952;my=.5}
 pin.style.left=clamp(mx,.049,.951)*100+'%';pin.style.top=clamp(my,.299,.686)*100+'%'
 $('meters').textContent=Math.ceil(dist)+' m'
 drawMap()
}
function pause(mode){
 paused=!!mode;keys.clear();drag=null
 $('overlay').hidden=!paused;$('mapMenu').hidden=mode!=='map';$('pauseMenu').hidden=mode!=='menu'
 if(paused){
  journal.stats();hub();if(mode==='map')drawMap(true)
  if(gain)gain.gain.setTargetAtTime(0,audio.currentTime,.03)
 }else{last=performance.now();startAudio()}
}
function travel(which){
 if(busy())return
 if(timer!==null){timer=null;stage=0;objective()}
 if(driver){driver.model.rotation.z=0;driver.tip=0}
 driver=null;hero.visible=true;rider.visible=false;pitch=.068;speed=manual=0
 if(which==='center'){
  const v=vehicles[0]
  place(v.model,...v.home);v.heading=0;v.model.rotation.z=0;v.tip=0
  street(-2.42,68,player);view=0
 }else{
  const east=which==='east'
  street(...nodes[east?'fort':'bkc'],player);view=east?-.48:-pi/2
 }
 walker.reset(view);refreshKeys();pause(false)
 message(district(player.x,player.z))
}
let challenge=null
function openChallenge(){
 if(challenge||busy())return
 pause('menu')
 $('overlay').hidden=true
 challenge=document.createElement('iframe')
 challenge.id='survival'
 challenge.title='嘟嘟車突圍'
 challenge.srcdoc=new TextDecoder().decode(Uint8Array.from(atob($('traffic-data').textContent),c=>c.charCodeAt(0)))
 challenge.onload=()=>challenge?.contentWindow.focus()
 document.body.appendChild(challenge)
 challenge.focus()
}
addEventListener('message',e=>{
 if(!challenge||e.source!==challenge.contentWindow||e.data?.type!=='return-traffic')return
 journal.result(e.data);challenge.remove();challenge=null
 window.focus();pause(false)
 message('嘟嘟車突圍　'+Math.floor(e.data.time)+' 秒　·　'+e.data.score+' 分　／　最佳 '+e.data.best)
})
function bind(){
 $('chai').onclick=journal.tea
 $('race').onclick=$('challenge').onclick=openChallenge
 window.addEventListener('resize',resize)
 window.addEventListener('keydown',e=>{
  if(e.ctrlKey||e.metaKey||e.altKey)return
  if(e.code==='Space'||e.code.startsWith('Arrow'))e.preventDefault()
  if(e.repeat)return
  if(challenge)return
  if(activity){eventKey(e.code);return}
  if(drone&&['KeyJ','KeyM','KeyB','Escape'].includes(e.code)){drone=false;$('hud').hidden=false;marker.visible=true}
  if(e.code==='KeyJ'){pause(paused?false:'menu');return}
  if(e.code==='KeyB'){openChallenge();return}
  if(e.code==='Escape'){pause(paused?false:'menu');return}
  if(e.code==='KeyM'){pause(paused?false:'map');return}
  if(paused)return
  keys.add(e.code);startAudio()
  if(life.w.lock>0)return
  if(e.code==='KeyY'){life.settle(speed,record);storeProgress()}
  if(e.code==='KeyR'){station=(station+1)%3;beat=nextBeat=0;message(['電台關閉','Monsoon FM','Gully After Dark'][station]);$('dj').textContent=''}
  if(e.code==='KeyU'&&driver)upgrade()
  if(e.code==='Space'&&story?.id===1&&story.ready){onBeat();return}
  if(e.code==='KeyT'&&!driver)journal.tea()
  if(e.code==='KeyV')toggleSound()
  if(e.code==='KeyN'){evening=!evening;message(evening?'孟買夜景':'午後陽光')}
  if(e.code==='KeyG'){
   drone=!drone;$('hud').hidden=drone;marker.visible=!drone
  }
  if(e.code==='KeyP'){$('hud').hidden=!$('hud').hidden;marker.visible=!$('hud').hidden}
  if(e.code==='KeyF')toggleVehicle()
  if(e.code==='Space'&&!driver)walker.jump()
  if(e.code==='KeyC'&&!driver){stroll=!stroll;refreshKeys();message(stroll?'慢行':'小跑')}
  if(e.code==='KeyH'&&driver)life.honk(driver)
 })
 window.addEventListener('keyup',e=>keys.delete(e.code))
 window.addEventListener('blur',()=>{keys.clear();drag=null})
 document.addEventListener('visibilitychange',()=>{if(document.hidden&&!paused&&!activity)pause('menu')})
 screen.onwheel=e=>{
  if(!paused&&drone){e.preventDefault();alt=clamp(alt*Math.exp(.00093*e.deltaY),9,96);return}
  if(!paused&&!driver){e.preventDefault();walkCam=clamp(walkCam*Math.exp(.00093*e.deltaY),1.29,5.92)}
 }
 screen.onpointerdown=e=>{drag=[e.clientX,e.clientY];screen.setPointerCapture(e.pointerId);startAudio()}
 screen.onpointerup=screen.onpointercancel=()=>drag=null
 screen.onpointermove=e=>{
  if(paused||!drag)return
  view=wrap(view-(e.clientX-drag[0])*.0055);pitch=clamp(pitch+.003*(e.clientY-drag[1]),-.07,.58)
  drag=[e.clientX,e.clientY];manual=1.7
 }
 $('pause').onclick=()=>pause('menu')
 $('radar').onclick=$('showMap').onclick=()=>pause('map')
 $('audio').onclick=toggleSound
 $('continue').onclick=$('closeMap').onclick=()=>pause(false)
 $('respawn').onclick=()=>travel('center')
 for(let id of ['west','center','east'])$(id).onclick=()=>travel(id)
 $('action').onclick=()=>{startAudio();toggleVehicle()}
}
let walkCam=3.47,drone=false,alt=54
function aerial(){
 const high=alt>50,dist=alt*1.06
 const x=player.x+sin(view)*dist,z=player.z+cos(view)*dist
 cam.position.set(x,alt,z)
 cam.lookAt(player.x-sin(view)*17,0,player.z-cos(view)*17)
 cam.updateMatrixWorld();sky.position.copy(cam.position)
 scene.fog.density=high?.0031:.0045
 sun.position.set(player.x-11,51,player.z-129);sun.target.position.copy(player)
 const box=sun.shadow.camera
 const bound=Math.max(41,alt*1.67)
 Object.assign(box,{left:-bound,right:bound,top:bound,bottom:-bound,far:350});box.updateProjectionMatrix()
 for(const b of blocks)b.visible=distance(b.position,player)<alt+132
 for(const v of vehicles)v.model.visible=true
}
let last=0
function frame(now){
 requestAnimationFrame(frame)
 if(activity){eventFrame(now);return}
 if(paused)return
 if(frames++>4&&(speed||key('KeyW','KeyA','KeyS','KeyD'))){
  slow=now-last>58?slow+1:Math.max(0,slow-1)
  if(slow>=7&&detail===1){
   detail=.7;resize()
   sun.shadow.mapSize.set(1024,1024)
   sun.shadow.map.dispose();sun.shadow.map=null
  }
 }
 let dt=clamp((now-last)/1000,0,.125)
 last=now;elapsed+=dt;manual-=dt;notice-=dt
 if(notice<=0)$('toast').style.opacity=0
 const steps=Math.max(1,Math.ceil(dt*60))
 for(let i=0;i<steps;i++)move(dt/steps)
 daylight(dt);camera();hud();draw(scene,cam,detail===1)
}
async function boot(){
 try{
  await Promise.all(['Hindi','Sign','Title','Stats'].map(f=>document.fonts.load('36px '+f)))
  init();frame(performance.now())
  $('hud').hidden=false;$('loading').hidden=true
 }catch(err){$('status').textContent='載入失敗，請使用支援 WebGL 2 嘅 Chrome 或 Edge，並開啟硬件加速。';console.error(err)}
}
boot()

function busy(){
 if(life.w.level||life.w.lock||story){
  pause(false);message(story?'完成或放棄當前主線先可以轉行程':'通緝或拘留期間未能轉行程')
  return true
 }
 return false
}
function garage(kind){
 if(busy())return false
 const v=vehicles.find(v=>v.kind===kind&&v.home)
 if(timer!==null){timer=null;stage=0;objective()}
 driver=null
 // Use an unoccupied bay so a previously parked car cannot trap the new one.
 let bay
 for(const z of [66.64,59,49,73,81])for(const x of [-.314,3.2,-3.2]){
  if(!bay&&vehicles.every(p=>p===v||Math.hypot(p.pos.x-x,p.pos.z-z)>fleet[p.kind].l+fleet[kind].l+.1))bay=[x,z,0]
 }
 place(v.model,...(bay||v.home));v.tip=0;v.model.rotation.z=0;v.heading=v.model.rotation.y
 player.copy(v.pos);view=v.heading;manual=0;getIn(v);boarding=0;refreshKeys();pause(false)
 message(fleet[kind].name+'　·　U 改裝　·　R 電台')
 return true
}
function upgrade(){
 const f=fleet[driver.kind]
 if(!driver.tuned){record.mods[driver.kind]=true;journal.reward(f.price);storeProgress();tune(driver);chime([390,522,784])}
 message(f.mod+'　·　'+f.benefit+'　·　₹'+f.price+'　餘額 ∞')
}
function hub(){
 const p=journal.read(),medals=Number(p.record>=30)+Number(p.score>=500)+Number(p.record>=60)
 const h=$('hub');h.replaceChildren()
 function add(tag,text){const b=document.createElement(tag);b.textContent=text;h.appendChild(b);return b}
 function btn(name,fn,done=false,tip=''){
  const b=add('button',(done?'✓　':'')+name);b.onclick=fn;b.title=tip;if(done)b.className='done'
 }
 add('small','美國旅客　·　主線 '+round(count(record.stories&7)/3*100)+'%　·　挑戰 '+round((count(record.events)+medals/3)*20)+'%　·　膠卷 '+count(record.reels)+' / 10　·　被捕 '+life.w.caught+' 次')
 add('h4','01　電影任務　／　真人騷')
 chapters.forEach((m,i)=>btn(m.title,()=>beginChapter(i),record.stories&(1<<i),m.intro))
 if(story)btn('放棄任務',()=>{story=null;objective();pause(false);message('已返回自由探索')})
 add('h4','02　小遊戲　／　挑戰紀錄')
 btn('嘟嘟車突圍　B',openChallenge,medals===3)
 Object.entries(events).forEach(([k,e],i)=>btn(e.title+(record.best[k]?'　'+record.best[k]+'s':''),()=>openEvent(k),record.events&(1<<i),e.hint))
 add('h4','03　市集車房　／　選車出發，駕駛時按 U 改裝')
 for(const [k,v] of Object.entries(fleet))btn(v.name,()=>garage(k),record.mods[k],v.mod+' ₹'+v.price+' · '+v.benefit)
 add('small','通緝上限三碟咖哩飯　·　巡邏車 → 人力三輪 → 黑衣追捕員及路障')
}
function beginChapter(i){
 const m=chapters[i]
 if(!garage(m.kind))return
 story=startStory(i);objective()
 if(i===3)life.crime(3,'全城逃走中')
 message(m.intro);notice=5.8
}
function nextStop(){
 const q=story
 if(++q.stage>=chapters[q.id].stops.length){
  record.stories|=1<<q.id;storeProgress();journal.reward(0,0,0,24,100)
  message(['首映成功！原來導演要用咖哩拍海嘯。','一鏡到底！全場舞蹈員同你謝幕。',record.deal?'大銀幕播出私下交易，誠信獎落空。':'膠卷準時送達，勇奪誠信獎！','成功逃走！直播收視破紀錄。'][q.id])
  story=null;chime([392,494,587,784])
 }else{q.hits=0;q.ready=false;chime([392,523])}
 objective()
}
function onBeat(){
 const q=story
 if(q.delay>0)return
 const hit=abs(q.beat-.5)<.178
 q.delay=.22
 if(!hit){q.time-=2;q.miss++;tone(117);message('失拍　−2 秒');return}
 if(!driver)dance=.86
 q.hits++;tone(748)
 if(q.stage<3||q.hits>=3)nextStop()
}
function chapterTick(dt){
 const q=story,m=chapters[q.id],i=q.stage
 updateStory(q,dt,speed,(speed-oldSpeed)/Math.max(.001,dt),wrap(yaw-oldYaw)/Math.max(.001,dt),driver?.kind==='truck'&&driver.tuned)
 if(q.time<=0||q.soup<80){
  message(q.time<=0?'超時　·　J 重新挑戰':'咖哩灑出超過兩成　·　J 再試')
  story=null;objective();return
 }
 let task=m.stops[i][2]+'　'+Math.ceil(q.time)+'s'
 if(q.id===0)task+='　咖哩 '+round(q.soup)+'%'
 const close=distance(player,target)<5.6
 q.ready=close&&abs(speed)<1.3&&(i===3?!driver:!!driver)
 if(q.id===1&&close){
  if(!q.ready)task=i===3?'按 F 落車，跟節奏跳舞':'停車等候拍子'
  else{
   const hit=abs(q.beat-.5)<.178
   if(hit&&!q.lit)tone(523,.09)
   q.lit=hit
   task=(hit?'🟡　即刻按 Space':'○　等金色節拍')+(i===3?'　'+q.hits+' / 3':'')
  }
 }
 $('task').textContent=task
 if(!close||q.id===1||!driver)return
 if(q.id===2&&i===1){q.boarding=true;openEvent('train',true);return}
 nextStop()
}
function music(dt){
 if(!sound||!audio)return
 if(elapsed>=ambience){
  ambience=elapsed+2.7+rng()*4
  const urban=player.z>0
  if(urban){
   tone(843,.086,0,'sine',.017);tone(1120,.14,.11,'sine',.012)
   tone(276,.29,.72,'triangle',.018)
  }else{
   tone(1332,.16,0,'sine',.011);tone(1730,.12,.14,'sine',.012)
  }
 }
 if(!station)return
 nextBeat-=dt
 if(nextBeat>0)return
 const mono=station===1
 nextBeat+=mono?.215:.158
 const k=beat++%16
 if(beat%64===1)$('dj').textContent=mono?'87.9　Monsoon FM　·　Meera「過咗一首歌，架貨車終於郁咗半個車位！」':'103.4　Gully After Dark　·　Kabir「門口排隊係買薄餅，唔係等我簽名？」'
 if(beat%64===27)$('dj').textContent=''
 const melody=mono?[294,330,370,440,392,370,330,247]:[147,147,220,175,165,220,147,131]
 if(k%2===0)tone(melody[k/2],.218,0,mono?'sine':'triangle')
 if(k%4===0)tone(mono?74:55,.15,0,'triangle')
 if(k%4===3)tone(mono?740:880,.046)
}
const views={}
function openEvent(mode,part=false){
 if(!part&&busy())return
 pause(false);keys.clear();activity=makeRound(mode)
 activity.part=part;activity.rest=1.35;activity.charged=0
 if(gain)gain.gain.value=0
 if(!views[mode])views[mode]=eventView(mode,sky)
 $('event').hidden=false;$('hud').hidden=true;$('end').hidden=true
 $('etag').textContent=events[mode].tag
 $('etitle').textContent=events[mode].title
 $('ehelp').textContent=events[mode].hint+'　·　Esc 離開'
 $('gauge').hidden=mode!=='food'
 $('again').onclick=()=>eventKey('KeyR');$('back').onclick=()=>eventKey('Enter')
 last=performance.now()
}
function eventKey(code){
 const r=activity
 if(!r)return
 if(code==='Escape'||r.end&&code==='Enter'){
  activity=null;$('event').hidden=true;$('hud').hidden=false
  if(r.part&&story){
   if(r.won)nextStop()
   else{story=null;objective();message('列車挑戰中止　·　返回自由探索')}
  }
  pause(false);return
 }
 if(r.end){if(code==='KeyR')openEvent(r.mode,r.part);return}
 keys.add(code)
 if(r.rest>0)return
 gamePress(r,code)
 if(r.paid>r.charged){journal.reward(r.paid-r.charged,0,5);r.charged=r.paid;tone(612)}
 if(r.mode==='swim')tone(163,.082)
}
function eventFrame(now){
 const r=activity,k=r.mode
 let dt=document.hidden?0:clamp((now-last)*.001,0,.125);last=now
 r.rest-=dt
 if(r.rest<=0&&!r.end){
  r.gas=key('KeyW','ArrowUp');r.brake=key('KeyS','ArrowDown')
  r.steer=Number(key('ArrowRight')||k==='jet'&&key('KeyD'))-Number(key('ArrowLeft')||k==='jet'&&key('KeyA'))
  const steps=Math.max(1,Math.ceil(dt*60))
  for(let j=0;j<steps;j++)gameStep(r,r.steer,dt/steps)
 }
 if(r.end&&!r.saved){
  r.saved=true
  if(r.won){
   record.events|=1<<Object.keys(events).indexOf(k)
   record.best[k]=Math.min(record.best[k]||999,+r.time.toFixed(2));storeProgress();chime([392,494,587,784])
  }else tone(149,.4)
  journal.reward(0,r.won?10:-8,0,r.won?8:-6)
  $('end').hidden=false;$('eresult').textContent=r.won?'挑戰成功':'未能完成'
  $('edesc').textContent=r.notice+'　·　'+r.time.toFixed(2)+' 秒　·　'+r.score+' 分'
 }
 const life='生命 '+Math.max(0,round(r.life)),time=r.time.toFixed(1)+'s'
 let text=Math.floor(r.distance)+' / '+r.goal+' m　'+time+'　'+life+'　耐力 '+round(r.stamina)
 if(k==='jet')text=round(r.v*3.6)+' km/h　'+time+'　過門 '+r.progress+' / 8'
 if(k==='food'){
  text=(dishes[r.progress]||'完成')+'　'+r.progress+'/8　'+life+'　腸胃 '+round(r.load)+'　'+time
  $('gauge').firstElementChild.style.left=r.bar*100+'%'
 }
 $('edata').textContent=text
 $('track').firstElementChild.style.width=Math.min(100,100*(k==='food'?r.progress/8:r.distance/r.goal))+'%'
 $('enote').textContent=r.rest>0?'準備　'+Math.ceil(r.rest):r.end?'':r.sign>0?r.notice:k==='swim'?(r.side>0?'A　左手':'D　右手'):''
 const v=views[k];v.update(r,dt)
 v.camera.aspect=innerWidth/innerHeight;v.camera.updateProjectionMatrix()
 draw(v.scene,v.camera,detail===1)
}
