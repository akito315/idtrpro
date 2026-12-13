// Fixed-step simulation. Units are metres and seconds. No browser dependency.
export const WIDTH=7.1, COOLDOWN=1.15
const bounds={bike:[.36,.89],truck:[1.18,3.25],cow:[1.10,.427],walker:[.29,.27]}
const clamp=(a,l,r)=>Math.max(l,Math.min(r,a))
const sign=a=>a<0?-1:1
export function create(random=Math.random){
 const s={random,time:0,score:0,dishes:0,hp:3,x:0,vx:0,distance:0,speed:12,age:0,next:6,
  entities:[],serial:0,horn:0,flash:0,immune:0,chain:0,combo:0,events:[],over:false}
 // The opening scene has four readable silhouettes and a clear gap down the middle.
 add(s,'bike',-2.5,7,8)
 add(s,'truck',3.86,14,4.5)
 add(s,'cow',-4.8,17,0)
 add(s,'walker',6.54,9,0)
 add(s,'bike',1.31,26,6.4)
 add(s,'truck',-3.87,35,4.1)
 add(s,'walker',-7,41,0)
 add(s,'bike',3.42,49,6.1)
 return s
}
export function add(s,kind,x,d,speed){
 const r=s.random,[w,l]=bounds[kind]
 const a={id:s.serial++,kind,x,d,w,l,speed,home:x,vx:0,age:0,phase:r()*6.28,drift:r()*2.3,
  side:x<0?1:-1,pass:Infinity,done:false,hit:false,flee:0,step:1.1+r()*1.2,
  stop:kind==='cow'?r()*1.52+.47:0,paint:Math.floor(r()*4)}
 s.entities.push(a);return a
}
function spawn(s){
 const r=s.random,level=Math.min(1,s.time/85)
 const n=r(),kind=n<.4?'bike':n<.64?'truck':n<.82?'cow':'walker'
 const d=53+r()*7,edge=r()<.5?-1:1
 let x=kind==='walker'?edge*7.48:kind==='truck'?edge*(1.6+r()*3.8):(r()-.5)*11.5
 if(!s.entities.some(b=>Math.abs(d-b.d)<b.l+4&&Math.abs(x-b.x)<b.w+1.69)){
  add(s,kind,x,d,kind==='bike'?4.5+r()*3.7:kind==='truck'?2.1+r()*2.74:0)
 }
 s.next=5+r()*6-2.74*level
}
export function honk(s){
 if(s.over||s.horn>0)return false
 s.horn=COOLDOWN
 let count=0
 for(const a of s.entities){
  if(a.hit||a.done||a.d<=0||a.d>20||Math.abs(a.x-s.x)>1.68+.23*a.d)continue
  if(a.kind!=='bike'&&a.kind!=='walker')continue
  a.escape=sign(a.x-s.x||a.vx||1)
  a.flee=1.1;count++
 }
 s.events.push({type:'horn',count})
 return true
}
function impact(s,a){
 a.hit=true;a.done=true
 s.chain=s.combo=0
 const star=a.kind==='cow'||a.kind==='walker'
 if(star)s.dishes=Math.min(3,s.dishes+1)
 else if(s.immune<=0){s.hp--;s.immune=1.24}
 else return
 s.speed=Math.max(6,s.speed*.66);s.flash=.42
 s.events.push({type:'impact',kind:a.kind,star})
 if(!s.hp||s.dishes>=3)s.over=true
}
function tick(s,k,dt){
 const level=Math.min(1,s.time/90)
 s.time+=dt
 for(const name of ['horn','flash','immune','combo'])s[name]=Math.max(0,s[name]-dt)
 if(!s.combo)s.chain=0
 const pace=(k.brake?8.6:k.gas?20.5:12.3)+level*4
 s.speed+=(pace-s.speed)*(1-Math.exp(-(k.brake?5.4:2.47)*dt))
 s.vx+=(k.steer*7.87-s.vx)*(1-Math.exp(-11.3*dt))
 s.x=clamp(s.x+s.vx*dt,-WIDTH,WIDTH)
 if(s.x*s.vx>0&&Math.abs(s.x)>=WIDTH)s.vx=0
 const move=s.speed*dt
 s.distance+=move;s.next-=move
 if(s.next<=0)spawn(s)
 for(const a of s.entities){
  a.age+=dt;a.flee=Math.max(0,a.flee-dt)
  let vx=0
  if(a.kind==='bike'){
   if(a.age>a.drift){
    a.drift=a.age+1.3+s.random()*1.9
    a.home=clamp(a.home+(s.random()-.5)*6,-6.38,6.38)
   }
   vx=clamp((a.home+1.03*Math.sin(2.31*a.age+a.phase)-a.x)*2.2,-4.2,4.2)
  }
  if(a.kind==='cow')vx=a.age<a.stop?a.side*1.17:0
  if(a.kind==='walker')vx=a.side*a.step*(1+.24*Math.sin(4*a.age+a.phase))
  if(a.flee>0){
   vx=a.escape*(a.kind==='bike'?5.85:4.25)*Math.min(1,a.flee*5)
   if(a.kind==='bike')a.home=a.x
  }
  // Traffic yields to slower objects. Pedestrians can thread through gaps.
  let forward=a.speed
  for(const b of s.entities){
   if(b===a||b.done||b.hit)continue
   const gap=b.d-a.d,sep=a.w+b.w+.22
   if(Math.abs(a.x+vx*.17-b.x)>=sep)continue
   if(a.kind==='walker'&&a.flee===0&&Math.abs(gap)<a.l+b.l+.61&&vx*(b.x-a.x)>0)vx=0
   if(gap<=0||gap>a.l+b.l+4||a.kind==='walker'||a.kind==='cow')continue
   if(a.kind==='bike'&&!a.flee){
    const side=Math.abs(b.x)>5?-sign(b.x):sign(a.x-b.x)
    vx=side*3.4
   }
   forward=Math.min(forward,Math.max(0,(gap-a.l-b.l-.46)*2.1))
  }
  a.vx+=(vx-a.vx)*(1-Math.exp(-dt*(a.flee?15:9)))
  a.x=clamp(a.x+a.vx*dt,-(7.87-a.w),7.87-a.w)
  if(a.kind==='walker'&&Math.abs(a.x)>7.5)a.side=-sign(a.x)
  a.d+=(forward-s.speed)*dt
  if(a.done)continue
  const sideGap=Math.abs(a.x-s.x)-a.w-.71
  const ends=a.l+1.245
  const vehicle=a.kind==='bike'||a.kind==='truck'
  if(Math.abs(a.d)<ends){
   if(sideGap<(vehicle?-.1:0)){impact(s,a);if(s.over)break}
   else if(vehicle)a.pass=Math.min(a.pass,sideGap)
  }
  if(a.d < -ends&&!a.done){
   a.done=true
   if(vehicle&&a.pass<=.71){
    s.chain=Math.min(5,s.chain+1);s.combo=3.5
    const points=(a.kind==='truck'?150:100)*s.chain
    s.score+=points
    s.events.push({type:'graze',points,chain:s.chain})
   }
  }
 }
 s.entities=s.entities.filter(a=>a.d>-11)
}
export function advance(s,k,seconds){
 // Substeps prevent fast riders crossing a hitbox between rendered frames.
 while(seconds>1e-8&&!s.over){
  const dt=Math.min(seconds,1/90)
  tick(s,k,dt);seconds-=dt
 }
}
