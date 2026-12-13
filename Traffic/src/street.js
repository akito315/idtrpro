import {T,scene,group,Batch,road,pi,sin} from './art'
import {skyline,palm} from './landscape'
import {shop} from './colaba'
import {market} from './market'
import {auto} from './models'
import {make} from './actors'
import {cinema} from './cinema'
import {COOLDOWN} from './traffic.mjs'
export function createView(canvas){
 const renderer=new T.WebGLRenderer({canvas,antialias:true,powerPreference:'high-performance'})
 renderer.shadowMap.enabled=true
 renderer.shadowMap.type=T.PCFShadowMap
 const draw=cinema(renderer),cam=new T.PerspectiveCamera(54,1,.06,460)
 const {sky,distant}=skyline()
 scene.fog=new T.FogExp2(0xe9ccb1,.014)
 const sun=new T.DirectionalLight(0xffdcaa,4.34)
 sun.castShadow=true
 Object.assign(sun.shadow.camera,{left:-25,right:25,bottom:-21,top:21,near:1,far:113})
 sun.shadow.mapSize.set(2048,2048);sun.shadow.normalBias=.028;sun.shadow.bias=-.00014
 scene.add(sun,sun.target,new T.HemisphereLight(0xc7deff,0xffcf9c,1.51))
 const length=21,N=7,loop=length*N,blocks=[],cart=market()
 const shops=Array.from({length:12},(_,i)=>{
  const f=new T.Group();shop(f,length/2,i);return f
 })
 const street=new Batch(road)
 street.box(0x686465,0,-.11,-loop,16.2,.22,loop*2+68)
 street.finish(scene)
 for(let i=0;i<N;i++){
  const cell=group(scene),b=new Batch()
  blocks.push(cell)
  for(const side of [-1,1]){
   const x=side*8.36
   b.box(0xb49f87,side*10,.085,0,4,.17,length)
   for(let j=0;j<30;j++)b.box(j%2?0x342f29:0xe1ad3c,side*8,.104,(j-14.5)*.7,.184,.208,.694)
   for(let j=0;j<2;j++){
    const id=(i*5+j*3+(side===1?2:0))%12
    group(cell,side*11.72,.167,(j-.5)*10.5,-side*pi/2).add(shops[id].clone())
   }
   b.box(0x927966,side*15.5,3.68,0,4.43,7.36,length)
   b.box(0xe9d399,side*7.48,.009,0,.094,.012,length)
   for(let j=-1;j<=1;j++)b.box(0xdcd2bf,side*2.62,.008,7*j,.11,.009,2.74)
   b.tube(0x433c33,x,3.65,3,.083,7.3,9)
   b.line(0x474238,[x,6.335,3],[x-1.76*side,6.96,3],.058)
   b.box(0x342e28,x-1.96*side,6.936,3,.72,.144,.34)
   b.box(0xfff8da,x-1.96*side,6.842,3,.53,.046,.28)
   for(let n=0;n<3;n++){
    const wire=k=>[x+.16*n,5.9+n*.36-(.92+n*.16)*sin(pi*k/12),3-21*k/12]
    for(let k=0;k<12;k++)b.line(0x282526,wire(k),wire(k+1),.018,4)
   }
   if((i+side+2)%3!==0)palm(cell,x+side*.29,-4,8+i%4)
   if((i+side+2)%2)group(cell,x+side*.54,.17,8,-side*pi/2).add(cart.clone())
  }
  if(i%2===0){
   for(let n=0;n<24;n++){
    const p=j=>[(j/12-1)*8.36,6.83-1.05*sin(pi*j/24),3]
    const [x,y,z]=p(n+.5)
    b.line(0x574036,p(n),p(n+1),.017,4)
    b.box([0xc05329,0xf2ce80,0x33635a][n%3],x,y-.164,z,.314,.335,.02,0,.13,.1*sin(n))
   }
  }
  b.finish(cell)
 }
 const root=group(scene),rickshaw=auto(root),wave=[]
 for(let j=0;j<3;j++){
  const m=new T.Mesh(new T.RingGeometry(1,1.035,60,1,pi*.5-.49,.98),new T.MeshBasicMaterial({
   color:j===1?0xffffff:0xffcc39,side:T.DoubleSide,transparent:true,depthWrite:false}))
  m.rotation.x=-pi/2;root.add(m);wave.push(m)
 }
 let fine=true
 function resize(){
  cam.aspect=innerWidth/innerHeight;cam.updateProjectionMatrix()
  renderer.setPixelRatio(Math.min(devicePixelRatio,1600/innerWidth)*(fine?1:.72))
  renderer.setSize(innerWidth,innerHeight,false)
 }
 resize();addEventListener('resize',resize)
 const actors=new Map(),pool=new Map()
 let prior,slow=0
 return (s,dt)=>{
  if(dt>0){slow=dt>.051?slow+1:Math.max(slow-1,0)}
  if(slow>=12&&fine){fine=false;resize()}
  const z=-s.distance%loop
  blocks.forEach((c,i)=>{
   let depth=-i*length
   if(depth>z+length)depth-=loop
   c.position.z=depth
  })
  root.position.z=z
  for(const [a,m] of actors)if(!s.entities.includes(a)){
   actors.delete(a);m.obj.visible=false
   pool.get(m.key).push(m)
  }
  for(const a of s.entities){
   if(!actors.has(a)){
    const key=a.kind+a.paint
    if(!pool.has(key))pool.set(key,[])
    const m=pool.get(key).pop()||make(root,a)
    m.key=key;m.obj.visible=true;actors.set(a,m)
   }
   actors.get(a).pose(a,dt)
  }
  rickshaw.position.set(s.x,.012*sin(s.distance*3),0)
  rickshaw.rotation.set(-s.flash*.071,-s.vx*.032,s.vx*.013+s.flash*sin(s.time*34)*.1)
  wave.forEach((m,i)=>{
   const u=(COOLDOWN-s.horn-.095*i)/.73
   m.visible=s.horn>0&&u>0&&u<1
   if(m.visible){
    m.position.set(s.x,.12,-1.19)
    m.scale.setScalar(1+u*18);m.material.opacity=Math.min(1,1.7*(1-u))
   }
  })
  cam.position.set(s.x*.77+s.flash*sin(s.time*41)*.22,4.53+s.flash*.32,7.32+(s.speed-12)*.042+z)
  cam.rotation.set(-.309,-s.vx*.006,-s.vx*.003,'YXZ')
  cam.updateMatrixWorld()
  sky.position.copy(cam.position);distant.position.z=z
  sun.position.set(-16,25,z-46);sun.target.position.set(0,0,z-9)
  draw(scene,cam,fine)
 }
}
