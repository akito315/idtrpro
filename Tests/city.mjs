import assert from 'node:assert/strict'
import {nodes,roads,pathTo,along,closest,park,river,rect,register,blocked,intersects,stamps,films} from '../Game/src/atlas.mjs'
import {contact,report,tickWanted,wanted,fleet,pedestrianHit} from '../Game/src/cityRules.mjs'
import {round,advance,press,updateStory,startStory} from '../Game/src/episodes.mjs'
for(const k of Object.keys(nodes)){
 for(const key of stamps.concat(films)){
  const path=pathTo(...nodes[k],...nodes[key])
  assert.deepEqual(path[0].map(Math.round),nodes[k])
  assert.deepEqual(path.at(-1).map(Math.round),nodes[key])
  for(let j=1;j<path.length;j++){
   const a=path[j-1],b=path[j]
   assert(closest((a[0]+b[0])/2,(a[1]+b[1])/2).d<.001)
  }
 }
}
for(const r of roads)assert(closest(...along(r,r.len*.33)).d<.001)
assert(park(14,-3)&&river(39,-38)<0)
const angle=.63,c=Math.cos(angle),s=Math.sin(angle)
for(const i of [-1,1])register(rect(3.7*c*i,-3.7*s*i,6,12,angle,'building'))
for(let u=-6;u<6;u+=.1){
 assert(!blocked(u*s,u*c,.31));assert(blocked(u*s,u*c,.76))
}
assert(!intersects(rect(0,0,2,2,.2),rect(5,0,2,2,.2)))
for(const k in fleet){
 const p={x:0,z:0}
 assert(contact(k,.1,p,{x:-1,z:-10},{x:-.5,z:-5}))
 assert(!contact(k,0,p,{x:0,z:-10},{x:3.3,z:-5}))
}
const w=wanted(),n={}
assert.equal(pedestrianHit(w,n,8),'injury');assert.equal(pedestrianHit(w,n,16),'')
assert.equal(w.level,1);report(w,5);assert.equal(w.level,3)
assert.equal(tickWanted(w,40,false),'lower');assert.equal(w.level,2)
assert.equal(tickWanted(w,3,true),'caught')
for(const mode of ['train','food','swim','jet']){
 for(const play of [false,true]){
  const r=round(mode,()=>.39)
  for(let i=0;i<5100&&!r.end;i++){
   let k=0
   if(play){
    if(mode==='train'){
     const first=r.objects.find(a=>!a.done)
     if(first&&first.z-r.distance<16){
      const safe=[0,-1,1].find(lane=>!r.objects.some(a=>a.z===first.z&&a.lane===lane))
      if(r.lane!==safe)press(r,r.lane>safe?'KeyA':'KeyD')
     }
    }else if(mode==='food'){
     if(Math.abs(r.bar-.5)<.13)press(r,'Space')
    }else if(mode==='swim'){
     if(i%24===0)press(r,i%48===0?'KeyA':'KeyD')
     k=Math.sign(-4.37-r.x)
    }else{
     r.gas=true
     const next=r.objects.find(a=>!a.done)
     k=next?Math.sign(next.x-r.x):0
    }
   }else if(mode==='food')press(r,'Space')
   advance(r,k,1/60)
  }
  console.log(mode,play,r.won,r.notice,r.distance.toFixed(1))
  assert(r.end&&r.won===play)
 }
}
const soup=startStory(0)
for(let i=0;i<600;i++)updateStory(soup,1/60,20,20,1,false)
assert(soup.soup<80)
console.log('Routing, angled alley clearances, traffic contacts, wanted, missions and all four challenges passed')
