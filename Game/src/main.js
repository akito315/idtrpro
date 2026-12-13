import {passport} from './passport'
import {night} from './finish'
import {graphic} from './art'
import {kiosks} from './market'
import {onFoot} from './locomotion'
import {street,survey,place,ground,park,gardenHit,gardens} from './peninsula'
import {cinema} from './cinema'
import {T,scene,group,shadow,pi,tau,V,sin,cos,abs,hypot,clamp,round,rng,pick} from './art.js'
import {city,blocks} from './city.js'
import {human} from './people'
import {auto,car} from './models.js'
const $=id=>document.getElementById(id), screen=$('world')
const distance=(a,b)=>hypot(a.x-b.x,a.z-b.z),wrap=a=>Math.atan2(sin(a),cos(a))
const keys=new Set(),key=(...names)=>names.some(x=>keys.has(x))
const player=street(-2.42,37),vehicles=[],traffic=[],people=[]
let draw,renderer,sky,sun,hero,marker,driver=null,nearby=null,paused=false,elapsed=0,speed=0,yaw=0,view=0,pitch=.068,walker,stroll=false,drag=null,manual=0,notice=0,sound=true
const cam=new T.PerspectiveCamera(55,1,.06,460)
const jobs=[
 {name:'市集速遞',pay:650,stops:[[-3,-16,'去市集攞貨'],[96,-32,'行入達拉維巷仔送貨'],[-96,32,'行入海旁豪宅區送貨']]},
 {name:'的士生意',pay:900,stops:[[-128,64,'揸車去碼頭接客'],[0,64,'車乘客去茶餐廳'],[64,0,'車乘客去車站']]},
 {name:'環城挑戰',pay:1500,stops:[[128,0,'揸車去起點'],[128,-128,'沿海旁向北行'],[0,-128,'去海灘檢查站'],[0,-64,'穿過孟買拱門'],[0,36,'返去科拉巴']]},
]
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
 const mission=jobs[job],stop=mission.stops[stage]
 street(stop[0],stop[1],target)
 marker.position.copy(target);if(abs(stop[0])===96)marker.position.y=.153
 $('mission').textContent=mission.name+'　'+(stage+1)+' / '+mission.stops.length
 $('task').textContent=stop[2]
 $('amount').textContent='∞'
}
function progress(dt){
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
  message(job===0?(stage===1?'攞到貨！下一站係達拉維':'最後一站，去海旁豪宅區！'):job===1?(stage===1?'乘客已經上車':'到咗！再送埋下一位'):'環城挑戰　'+Math.ceil(timer)+' 秒')
  chime([523,659])
 }
 objective();save()
}
let audio,motor,gain
function startAudio(){
 if(!sound||!window.AudioContext)return
 if(!audio){
  audio=new AudioContext()
  motor=audio.createOscillator();gain=audio.createGain();motor.type='triangle';gain.gain.value=0
  motor.connect(gain);gain.connect(audio.destination);motor.start()
 }
 if(audio.state==='suspended')audio.resume()
}
function tone(f,d=.13,delay=0,type='sine'){
 if(!sound||!audio)return
 const o=audio.createOscillator(),g=audio.createGain(),t=audio.currentTime+delay
 o.type=type;o.frequency.value=f;o.connect(g);g.connect(audio.destination)
 g.gain.setValueAtTime(.12,t);g.gain.exponentialRampToValueAtTime(.0001,t+d);o.start(t);o.stop(t+d)
}
function chime(notes){notes.forEach((n,i)=>tone(n,.45,i*.093))}
function toggleSound(){
 sound=!sound;$('speaker').setAttribute('href',sound?'#sound':'#mute')
 if(!sound&&gain)gain.gain.value=0
 if(sound){startAudio();tone(676)}
}
let evening=false,ambient
const lampPoints=[],lamps=[]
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
 for(let i=-2;i<2;i++)for(let j=-2;j<2;j++)for(let side=0;side<4;side++){
  if(i===0&&j===-1)continue
  for(let lane of [-1,1]){
   const p=V(16.2*lane,0,25.61).applyAxisAngle(V(0,1,0),side*pi/2)
   const m=street(i*64+32+p.x,j*64+32+p.z);m.y=5.87;lampPoints.push(m)
  }
 }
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
 const parked=(model,x,z,heading,kind)=>{
  place(model,x,z,heading);heading=model.rotation.y;vehicles.push({model,pos:model.position,kind,heading})
 }
 parked(auto(scene),-.314,35.763,.236,'auto')
 parked(car(scene,0x10121d),-6.679,14.25,-.027,'taxi')
 for(let i=-2;i<=2;i++)for(let j=-2;j<2;j++){
  if(i===0&&j===0)continue
  let type=(i+j)%2===0
  parked(type?auto(scene):car(scene,pick([0x10121d,0x12959c,0xce3749,0xfff4de])),64*i-6.45,64*j+34,0,type?'auto':'taxi')
 }
 for(let i=-2;i<=2;i++)for(let dir of [-1,1])for(let j=0;j<4;j++){
  const horizontal=j%2===0,big=false
  const a=(j===0||j===1)?auto(scene):car(scene,pick([0x10121d,0x3088be,0xf4edd4,0xe44826]))
  const lane=i*64-dir*(horizontal?-3.31:3.612)
  let pos=j<2?-65+rng()*106:55+rng()*64
  if(i===0&&!horizontal&&j===1)pos=dir===1?1.7:9.76
  if(i===0&&horizontal)pos=-dir*(18+j*22)
  a.position.set(horizontal?pos:lane,0,horizontal?lane:pos)
  a.rotation.y=(horizontal?pi/2:0)+(dir>0?0:pi)
  traffic.push({a,surveyPos:a.position.clone(),horizontal,dir,rate:5.8+rng()*3.7,big})
 }
 for(let i=-2;i<=2;i++)for(let j=-2;j<2;j++)for(let k=0;k<5;k++){
  const a=human(scene,pick([1,2]))
  const horizontal=k===0||k===3,dir=k%2?1:-1,base=64*j+32
  const lane=64*i+dir*7.981
  a.position.set(horizontal?base+rng()*38-19:lane,.011,horizontal?lane:base+rng()*38-19)
  if(i===0&&j===0&&!horizontal)a.position.set(dir*7.981,.011,k===1?26.92:k===2?23.85:13.43)
  a.scale.setScalar(.884+rng()*.102)
  people.push({a,surveyPos:a.position.clone(),dir,base,horizontal,rate:.8+rng()*.62})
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
function district(x,z){
 return x<=-55?'MALABAR HILL':x>=55?'DHARAVI':z<-100?'MARINE DRIVE':z>98?'NARIMAN POINT':z<-45?'FORT':'COLABA'
}
function streets(v){return abs(v-64*round(v/64))}
function blocked(wx,wz,margin){
 const {x,z}=survey(wx,wz)
 if(park(x,z))return gardenHit(x,z,margin)
 if(Math.max(abs(x),abs(z))>137-margin)return true
 if(abs(z+64)<3.45+margin&&abs(x)>4.79-margin&&abs(x)<11.56+margin)return true
 const dx=streets(x),dz=streets(z)
 const alley=x>64?31.03:x<-64?30.95:31.08
 if(margin<.6&&(dx>alley+margin||dz>alley+margin))return false
 const wall=x>64?8.11:x<-64?10.49:8.15
 return dx>wall-margin&&dz>wall-margin
}
function clear(x,z,r){
 if(blocked(x,z,r))return false
 for(const o of kiosks){
  const a=x-o.position.x,b=z-o.position.z
  if(abs(a)+abs(b)>6)continue
  const ang=o.rotation.y
  if(abs(a*cos(ang)-b*sin(ang))<1.02+r&&abs(a*sin(ang)+b*cos(ang))<.48+r)return false
 }
 for(const v of vehicles){
  if(v===driver)continue
  const dx=x-v.pos.x,dz=z-v.pos.z
  if(abs(dx)+abs(dz)>6)continue
  const c=cos(v.heading),s=sin(v.heading),small=v.kind==='auto'
  if(abs(dx*c-dz*s)<(small?.76:.96)+r&&abs(dx*s+dz*c)<(small?1.31:1.98)+r)return false
 }
 return true
}
function nearest(){
 let best=3.4,v=null
 for(let x of vehicles){const d=distance(player,x.pos);if(d<best){v=x;best=d}}
 return v
}
function toggleVehicle(){
 if(paused)return
 if(driver){
  if(abs(speed)>4){message('減速先可以落車');return}
  let exit
  for(let i of [-1,1])for(let len of [1.62,2.33]){
   let x=player.x+cos(yaw)*i*len,z=player.z-sin(yaw)*i*len
   if(!exit&&clear(x,z,.323)){exit=V(x,0,z);break}
  }
  if(!exit){message('揾個闊啲嘅位泊車');return}
  player.copy(exit);driver=null;hero.visible=true;speed=0;walker.reset(view)
 }else{
  driver=nearest()
  if(!driver){message('行近泊低咗嘅車再撳 F');return}
  hero.visible=false;player.copy(driver.pos);yaw=driver.heading;speed=0
 }
 manual=0;refreshKeys();tone(119,.21,0,'triangle')
}
function refreshKeys(){
 const rows=driver?[[['W','A','S','D'],'駕駛'],[['Space'],'手掣'],[['H'],'響號'],[['M'],'地圖']]:[[['W','A','S','D'],'移動'],[['Shift'],'跑步'],[['C'],stroll?'恢復小跑':'慢行'],[['Space'],'跳躍'],[['M'],'地圖']]
 $('keys').innerHTML=rows.map(([arr,desc])=>'<div>'+arr.map(k=>'<kbd>'+k+'</kbd>').join('')+'<span>'+desc+'</span></div>').join('')
}
function updateTraffic(dt){
 const local=survey(player.x,player.z)
 for(let t of traffic){
  const p=t.surveyPos,k=t.horizontal?'x':'z',gap=(p[k]-local[k])*t.dir
  const stop=gap>0&&gap<(t.big?6:4.8)&&abs(t.horizontal?p.z-local.z:p.x-local.x)<(driver?2.26:1.36)
  if(!stop)p[k]-=dt*t.rate*t.dir
  if(p[k]*t.dir<-136)p[k]=136*t.dir
  place(t.a,p.x,p.z,(t.horizontal?pi/2:0)+(t.dir>0?0:pi))
  t.a.visible=distance(t.a.position,player)<103
 }
 for(let t of people){
  const p=t.surveyPos,k=t.horizontal?'x':'z'
  t.a.visible=distance(p,local)<61
  if(!t.a.visible)continue
  p[k]+=dt*t.dir*t.rate
  if((p[k]-t.base)*t.dir>20)t.dir*=-1
  place(t.a,p.x,p.z,(t.horizontal?pi/2:0)+(t.dir>0?pi:0),.011)
  t.a.walk(dt,t.rate*1.86)
 }
}
function move(dt){
 let f=Number(key('KeyW','ArrowUp'))-Number(key('KeyS','ArrowDown'))
 let l=Number(key('KeyA','ArrowLeft'))-Number(key('KeyD','ArrowRight'))
 if(!driver)view=wrap(view+dt*(Number(key('KeyQ'))-Number(key('KeyE')))*2.124)
 const boost=key('ShiftLeft','ShiftRight')
 if(driver){
  let brake=key('Space'),max=(driver.kind==='auto'?19:25)*(boost?1.38:1)
  if(f&&!brake)speed+=f*dt*(speed*f<0?21:boost?14:9.5)
  else speed-=Math.sign(speed)*Math.min(abs(speed),dt*(brake?26:5.5))
  speed=clamp(speed,-8,max)
  const turn=clamp(speed/3,-1,1)*(2.17-.033*abs(speed))*(brake?1.52:1)
  if(!l&&abs(yaw)<.59&&abs(speed)>0.1&&abs(player.x)<2&&player.z>31&&player.z<38)yaw*=Math.exp(-dt*4)
  yaw=wrap(yaw+dt*l*turn)
  const x=player.x-sin(yaw)*speed*dt,z=player.z-cos(yaw)*speed*dt
  let hit=traffic.some(t=>{
   const p=t.a.position
   return abs(p.x-x)<(t.horizontal?(t.big?3.8:2.26):1.64)&&abs(p.z-z)<(!t.horizontal?(t.big?3.8:2.26):1.64)&&distance(player,p)>hypot(x-p.x,z-p.z)
  })
  if(clear(x,z,driver.kind==='auto'?1.03:1.35)&&!hit){player.x=x;player.z=z}
  else{if(abs(speed)>4){tone(67,.26,0,'triangle');journal.impact(abs(speed))}speed*=-.22}
  driver.heading=yaw;driver.pos.copy(player);driver.model.rotation.y=yaw
  if(!drag&&manual<=0)view+=wrap(yaw-view)*(1-Math.exp(-6*dt))
 }else{
  speed=walker.step(dt,f,l,view,boost&&journal.canRun(),stroll)
 }
 if(gain){
  gain.gain.setTargetAtTime(driver&&sound?.1:0,audio.currentTime,.05)
  motor.frequency.setTargetAtTime(46+abs(speed)*4.3,audio.currentTime,.04)
 }
 journal.tick(dt,!driver&&boost&&speed>5);updateTraffic(dt);progress(dt)
}
function camera(){
 const dist=driver?6.52:walkCam
 let offset=driver?0:Math.min(.58,.122*walkCam)
 let x=player.x+cos(view)*offset,z=player.z-sin(view)*offset
 if(blocked(x,z,.04)){x=player.x;z=player.z}
 let len=dist
 for(let i=.5;i<dist;i+=.175)if(blocked(x+i*sin(view),z+i*cos(view),.03)){len=i-.18;break}
 cam.position.set(x+sin(view)*len,(driver?1.968:1.374+walker.height)+len*Math.tan(pitch+(driver?.119:0)),z+cos(view)*len)
 cam.rotation.set(-pitch-(driver?.119:0),view,0,'YXZ')
 cam.updateMatrixWorld();sky.position.copy(cam.position)
 const sx=round(player.x/2)*2,sz=round(player.z/2)*2
 sun.position.set(sx-11,19,sz-53);sun.target.position.set(sx,0,sz)
 const here=survey(player.x,player.z),eye=survey(cam.position.x,cam.position.z)
 for(let b of blocks){
  const dx=b.position.x-here.x,dz=b.position.z-here.z
  const side=abs(dx*cos(view)-dz*sin(view)),ahead=-dx*sin(view)-dz*cos(view)
  b.visible=ahead>-59&&hypot(dx,dz)<(detail===1?125:101)&&(side<68||ahead>side*.43)
  if(!b.visible)continue
  for(const face of b.userData.fronts){
   const {normal,origin}=face.userData
   const a=eye.x-origin.x,c=eye.z-origin.z
   const front=a*normal.x+c*normal.z
   face.visible=front>-1.45&&(!face.userData.interior||front<7.51)
  }
  for(const item of b.userData.details){
   item.visible=distance(item.userData.origin,here)<(detail===1?59:39)
  }
 }
 for(let {model,pos} of vehicles)model.visible=distance(pos,player)<101
}
// Snap the route to a pair of streets meeting at a road junction.
function getRoute(){
 const {x,z}=survey(player.x,player.z),[u,v]=jobs[job].stops[stage]
 const ax=64*round(x/64),az=64*round(z/64),bx=64*round(u/64),bz=64*round(v/64)
 const vertical=abs(x-ax)<abs(z-az),endV=abs(u-bx)<=abs(v-bz)
 route=[[x,z]]
 if(park(x,z)&&abs(x+z)<9){
  if(u>=64&&v<=-32)route.push([64,-64],[u,-64],[u,v])
  else route.push([0,0],[u,0],[u,v])
  return
 }
 if(abs(u)===96){
  if(abs(z-v)<2||abs(x-u)<2){route.push([u,v]);return}
  let rx=Math.sign(u)*64,corner=az
  if(!vertical)corner=az
  else if(ax!==rx)route.push([ax,corner])
  if(ax!==rx||!vertical)route.push([rx,corner])
  route.push([rx,v],[u,v]);return
 }
 if(vertical&&endV&&ax===bx||!vertical&&!endV&&az===bz||distance(player,target)<9){
  route.push([u,v]);return
 }
 if(vertical){
  route.push([ax,z])
  if(endV)route.push([ax,az],[bx,az])
  else route.push([ax,bz])
 }else{
  route.push([x,az])
  if(endV)route.push([bx,az])
  else route.push([ax,az],[ax,bz])
 }
 route.push([u,v])
}
function drawMap(full=false){
 getRoute()
 const c=$(full?'map':'mini').getContext('2d'),r=c.canvas.width/2,s=full?r/172:r/77
 c.save();c.fillStyle='#20596f';c.fillRect(0,0,r*2,r*2)
 c.translate(r,r)
 if(!full)c.rotate(view)
 c.scale(s,s)
 if(!full)c.translate(-player.x,-player.z)
 // Project every edge of the mini-map, including turns between junctions.
 function path(points,close=false){
  c.beginPath()
  let prev=points[0]
  const start=street(...prev)
  c.moveTo(start.x,start.z)
  for(let k=1;k<points.length+(close?1:0);k++){
   const next=points[k%points.length]
   const count=Math.max(1,Math.ceil(hypot(next[0]-prev[0],next[1]-prev[1])/7))
   for(let j=1;j<=count;j++){
    const t=j/count,p=street(prev[0]*(1-t)+next[0]*t,prev[1]*(1-t)+next[1]*t)
    c.lineTo(p.x,p.z)
   }
   prev=next
  }
  if(close)c.closePath()
 }
 function slab(x,z,w,color){
  path([[x,z],[x+w,z],[x+w,z+w],[x,z+w]],true)
  c.fillStyle=color;c.fill()
 }
 slab(-138,-138,276,'#90909a')
 for(let i=-2;i<2;i++)for(let j=-2;j<2;j++){
  if(i===0&&j===-1)continue
  const x=i*64+7,z=j*64+7
  for(let n=0;n<2;n++)for(let m=0;m<2;m++){
   slab(x+26*n,z+26*m,24,i===1?'#493730':i===-2?'#1e3537':(n+m+i+j)%3?'#1f2633':'#31303f')
  }
 }
 for(const [u,v] of gardens){
  path(Array.from({length:32},(_,i)=>[u+9*cos(i*pi/16),v+9*sin(i*pi/16)]),true)
  c.fillStyle='#376853';c.fill()
 }
 path([[0,0],[64,-64]]);c.strokeStyle='#bbbdc2';c.lineWidth=9;c.stroke()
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
  c.fillStyle='#fff';c.font='9px Stats';c.textAlign='center'
  for(let [x,z] of [[0,-148],[0,-86],[0,49],[96,92],[-96,92],[96,-93],[-96,-93]]){const p=street(x,z);c.fillText(district(x,z),p.x,p.z)}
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
 journal.show(!driver)
 nearby=driver||nearest()
 let action=$('action')
 action.hidden=!nearby
 $('race').hidden=nearby?.kind!=='auto'
 let txt=driver?'落車':'上車'
 if(action.dataset.mode!==txt){action.dataset.mode=txt;action.innerHTML='<kbd>F</kbd>'+txt}
 let time=((evening?21:17)*60+30+Math.floor(elapsed/12))%1440
 $('clock').textContent=String(Math.floor(time/60)).padStart(2,'0')+':'+String(time%60).padStart(2,'0')
 $('speed').innerHTML=driver?round(abs(speed)*3.6)+' <small>KM/H</small>':''
 const local=survey(player.x,player.z)
 const zone=park(local.x,local.z)?"OVAL MAIDAN":district(local.x,local.z)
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
  journal.stats();if(mode==='map')drawMap(true)
  if(gain)gain.gain.setTargetAtTime(0,audio.currentTime,.03)
 }else{last=performance.now();startAudio()}
}
function travel(which){
 if(timer!==null){timer=null;stage=0;objective()}
 driver=null;hero.visible=true;pitch=.068;speed=manual=0
 if(which==='center'){
  const v=vehicles[0]
  place(v.model,-.314,35.763,.236);v.heading=v.model.rotation.y
  street(-2.42,37,player);view=0
 }else{
  const east=which==='east'
  street(east?72.47:-119.25,east?-32:32,player)
  const aim=street(east?96:-96,east?-32:32)
  view=Math.atan2(player.x-aim.x,player.z-aim.z)
 }
 walker.reset(view);refreshKeys();pause(false)
 message(which==='center'?'科拉巴市集　·　COLABA':which==='east'?'達拉維　·　DHARAVI':'馬拉巴山　·　MALABAR HILL')
}
let challenge=null
function openChallenge(){
 if(challenge)return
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
  if(e.code==='KeyB'){openChallenge();return}
  if(e.code==='Escape'){pause(paused?false:'menu');return}
  if(e.code==='KeyM'){pause(paused?false:'map');return}
  if(paused)return
  keys.add(e.code);startAudio()
  if(e.code==='KeyT'&&!driver)journal.tea()
  if(e.code==='KeyV')toggleSound()
  if(e.code==='KeyN'){evening=!evening;message(evening?'孟買夜景':'午後陽光')}
  if(e.code==='KeyP'){$('hud').hidden=!$('hud').hidden;marker.visible=!$('hud').hidden}
  if(e.code==='KeyF')toggleVehicle()
  if(e.code==='Space'&&!driver)walker.jump()
  if(e.code==='KeyC'&&!driver){stroll=!stroll;refreshKeys();message(stroll?'慢行':'小跑')}
  if(e.code==='KeyH'&&driver){tone(392,.48,0,'square');tone(493,.39,0,'triangle')}
 })
 window.addEventListener('keyup',e=>keys.delete(e.code))
 window.addEventListener('blur',()=>{keys.clear();drag=null})
 document.addEventListener('visibilitychange',()=>{if(document.hidden&&!paused)pause('menu')})
 screen.onwheel=e=>{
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
let walkCam=3.47
let last=0
function frame(now){
 requestAnimationFrame(frame)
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
