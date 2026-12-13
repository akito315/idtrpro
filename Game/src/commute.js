import {group,scene,pi,rng,pick,clamp,sin,cos} from './art'
import {roads,net,along} from './atlas.mjs'
import {fleet} from './cityRules.mjs'
import {truck,bike,pedal,taxiPaint,seat} from './fleet'
import {auto,car} from './models'
import {human} from './people'
export function build(kind,i=0){
 const a=group(scene)
 if(kind==='auto')auto(a)
 if(kind==='taxi'){car(a,0x151821);taxiPaint(a)}
 if(kind==='truck')truck(a,i%4)
 if(kind==='bike')bike(a,i%4,false)
 if(kind==='cycle')pedal(a)
 return a
}
export function commute(traffic,player,life,tone){
 for(let j=0;j<55;j++){
  const kind=['auto','taxi','bike','auto','bike','truck'][j%6]
  const r=roads[j%roads.length]
  if(r.width<8&&kind==='truck'||r.a==='gate'&&r.b==='bazaar')continue
  const a=build(kind,j)
  if(kind==='bike'){
   const biker=human(a,1+j%8);seat(biker,'bike',0);biker.position.y=-.04;a.userData.biker=biker
  }
  traffic.push({a,r,kind,s:r.len*(.23+.48*rng()),rate:fleet[kind].limit*(.31+rng()*.14),dir:j%2?1:-1,lane:0,v:3,slow:0})
 }
 return function update(dt){
  for(const t of traffic){
   let {r,s,dir,kind,a}=t
   const f=fleet[kind],p=a.position
   let rate=t.rate,side=0
   function brake(q,w,l){
    const dx=q.x-p.x,dz=q.z-p.z
    const gap=dir*(dx*r.dx+dz*r.dz),lat=(dz*r.dx-dx*r.dz)
    if(gap<=0||gap>f.l+l+6||Math.abs(lat)>w+f.w+.16)return
    if(kind==='bike'||kind==='auto')side=Math.sign(-lat||dir)*1.8
    rate=Math.min(rate,Math.max(0,1.72*(gap-f.l-l-.66)))
   }
   brake(player,.72,1.14)
   for(const v of traffic)if(v!==t)brake(v.a.position,fleet[v.kind].w,fleet[v.kind].l)
   for(const cow of life.animals)brake(cow.obj.position,.69,1.17)
   for(const b of life.barriers)if(b.visible)brake(b.position,1.46,.24)
   t.slow=rate<.35?t.slow+dt:0
   if(t.slow>3.5){t.dir=dir=-dir;t.slow=0;if(p.distanceTo(player)<24)tone(286,.19)}
   if(t.yielding>0){t.yielding-=dt;side=t.veer*1.99}
   const edge=r.width/2-f.w-.39
   const desired=clamp(-dir*r.width*.219+side,-edge,edge)
   t.lane+=(desired-t.lane)*dt*3.5
   t.v+=clamp(rate-t.v,-dt*12,dt*3.65)
   t.s+=dt*t.v*dir
   if(t.s<0||t.s>r.len){
    const end=dir>0?r.b:r.a,choices=net[end].filter(e=>e.r!==r&&e.r.width>=(kind==='truck'?8:5))
    t.r=choices.length?pick(choices).r:r
    t.dir=t.r.a===end?1:-1;t.s=t.dir>0?0:t.r.len;t.lane=0
   }
   const [x,z]=along(r,t.s,t.lane)
   p.set(x,0,z)
   const heading=Math.atan2(r.dx,r.dz)+(dir===1?pi:0)
   a.rotation.y+=Math.atan2(sin(heading-a.rotation.y),cos(heading-a.rotation.y))*(dt?clamp(dt*8):1)
   a.visible=p.distanceTo(player)<96
  }
 }
}
