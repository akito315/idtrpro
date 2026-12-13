import {create,advance,honk,add,WIDTH} from '../Traffic/src/traffic.mjs'
import assert from 'node:assert/strict'
const blank=()=>{const s=create(()=>.25);s.entities=[];s.next=1e7;return s}
const step=(s,n,steer=0,gas=false,brake=false)=>advance(s,{steer,gas,brake},n)
{
 const s=blank()
 const one=add(s,'bike',1,8,6),two=add(s,'walker',-1,12,0)
 const rest=[add(s,'truck',1,13,4),add(s,'cow',0,9,0),add(s,'bike',0,23,5),add(s,'walker',0,-2,0),add(s,'walker',7,6,0)]
 assert(honk(s));assert(!honk(s));assert.equal(s.events[0].count,2)
 step(s,.18);assert(one.x>1&&two.x< -1)
 assert(rest.every(o=>!o.flee));step(s,1.1);assert(honk(s))
}
{
 const s=blank()
 for(let i=1;i<=3;i++){
  add(s,'cow',0,2,0);step(s,.3);assert.equal(s.dishes,i)
 }
 assert.equal(s.hp,3);assert(s.over)
 const end=s.time;step(s,.3);assert.equal(end,s.time)
}
{
 const s=blank()
 add(s,'walker',0,.5,0);step(s,.2);assert.equal(s.dishes,1)
 for(let i=1;i<=3;i++){
  add(s,'truck',0,6,0);step(s,2.2);assert.equal(s.hp,3-i)
 }
 assert(s.over);assert(!honk(s))
}
{
 const s=blank()
 for(let i=0;i<6;i++){add(s,'truck',2.23,6,0);step(s,1)}
 assert.equal(s.score,3000);step(s,4)
 assert.equal(s.chain,0)
 add(s,'truck',4,6,0);step(s,1);assert.equal(s.score,3000)
}
{
 const s=blank()
 step(s,4,1,true);assert.equal(s.x,WIDTH);assert(s.speed>20)
 step(s,4,-1,false,true);assert.equal(s.x,-WIDTH);assert(s.speed<10)
 const cow=add(s,'cow',-4,42,0)
 step(s,1.5);const at=cow.x;step(s,.5);assert(Math.abs(cow.x-at)<.001)
}
let seed=1
for(let i=0;i<36;i++){
 const s=create(()=>((seed=Math.imul(1664525,seed)+1013904223)>>>0)/2**32)
 for(let t=0;t<1200&&!s.over;t++){
  step(s,1/24,Math.sin(t*.06),true)
  if(t%48===0)honk(s)
  assert(s.entities.every(e=>Number.isFinite(e.x+e.d)))
  assert(s.hp>=0&&s.dishes<=3&&s.entities.length<60)
 }
}
console.log('Horn cone, cooldown, plate and damage limits, end state, near misses, scoring, cow stop, steering, speed and 36 seeded runs passed')
