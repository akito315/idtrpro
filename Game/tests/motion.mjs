import {build} from 'esbuild'
import assert from 'node:assert/strict'
import {createRequire} from 'node:module'
global.document={createElement:()=>({getContext:()=>new Proxy({},{get:(t,k)=>k==='canvas'?{}:()=>({addColorStop(){}})})})}
const bundled=await build({stdin:{contents:"export {human} from './people';export {V,T} from './art'; export {onFoot} from './locomotion';export * from './peninsula'",resolveDir:process.cwd()+'/src'},bundle:true,platform:'node',format:'cjs',write:false})
const mod={exports:{}}
Function('module','exports','require',bundled.outputFiles[0].text)(mod,mod.exports,createRequire(import.meta.url))
const {human,V,T,onFoot,street,survey}=mod.exports
const root=new T.Group(),hero=human(root)
const shoes=[]
hero.traverse(n=>{if(n.name.endsWith('shoe'))shoes.push(n.parent)})
assert.equal(shoes.length,2)
for(const ft of shoes)assert.equal(ft.parent.parent.parent,hero.children[0])
const p=V()
let wall=false
const motor=onFoot(hero,p,()=>!wall,()=>0)
function run(name,dt){
 motor.reset(0);p.set(0,0,0);let min=1,slip=0,checks=0,worst=0
 const prev=[V(),V()]
 let speed=0
 for(let frame=0;frame<Math.round(5/dt);frame++){
  speed=motor.step(dt,1,0,0,name==='sprint',name==='walk')
  hero.updateMatrixWorld()
  shoes.forEach((ankle,index)=>{
   const bottom=ankle.localToWorld(V(0,-.1095,0))
   const heel=ankle.localToWorld(V(0,-.1095,.094))
   const toe=ankle.localToWorld(V(0,-.1095,-.172))
   min=Math.min(min,heel.y,toe.y)
   if(frame*dt>1){
    const dd=bottom.distanceTo(prev[index])
    worst=Math.max(worst,dd/dt)
    if(Math.abs(bottom.y)<.0001&&Math.abs(prev[index].y)<.0001){slip=Math.max(slip,dd);checks++}
   }
   prev[index]=bottom
  })
 }
 console.log(name,Math.round(1/dt),'Hz, speed',speed,'ground minimum',min,'plant slip',slip,'samples',checks,'fastest swing',worst)
 assert.ok(checks>5&&min>-.002&&slip<.003)
}
for(const rate of [30,60,120])for(const mode of ['walk','jog','sprint'])run(mode,1/rate)
motor.jump()
let apex=0
for(let j=0;j<72;j++){
 motor.step(1/60,0,0,0,false,false)
 apex=Math.max(apex,motor.height)
}
assert.ok(apex>.35&&motor.height===0)
wall=true
assert.equal(motor.step(1/60,1,0,0,false,false),0)
for(let x=-138;x<138;x+=5)for(let z=-138;z<138;z+=5){
 const a=street(x,z),b=survey(a.x,a.z)
 assert.ok(V(x,0,z).distanceTo(b)<1e-6)
}
console.log('Landing, blocked movement and map inversion passed.')
wall=false
motor.reset(0)
const pose=()=>shoes.map(ankle=>ankle.localToWorld(V()))
let before=pose(),lastYaw=hero.rotation.y,drift=0,top=0
for(let j=0;j<222;j++){
 const f=j<36?1:j<81?-1:0,l=j>=81&&j<145?-1:0
 const speed=motor.step(1/60,f,l,0,j<75,false)
 const feet=pose()
 if(!j)assert.ok(speed>0&&speed<.5)
 if(j>191)assert.equal(speed,0)
 const change=hero.rotation.y-lastYaw
 const turn=Math.abs(Math.atan2(Math.sin(change),Math.cos(change)))
 assert.ok(turn<.22)
 for(let k=0;k<2;k++)drift=Math.max(drift,feet[k].distanceTo(before[k]))
 top=Math.max(top,speed);before=feet;lastYaw=hero.rotation.y
}
console.log('Start, pivot, stop, peak speed',top,'max ankle displacement per frame',drift)
assert.ok(top>8&&drift<.44)
