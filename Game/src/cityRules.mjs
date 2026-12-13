export const fleet={
 auto:{name:'黃黑嘟嘟車',limit:19,acc:9.5,turn:2.17,w:.76,l:1.34,mod:'闊輪距',benefit:'減少側傾，車身加闊',price:920},
 taxi:{name:'黑黃的士',limit:25,acc:9.7,turn:1.99,w:.96,l:2.21,mod:'隔音玻璃',benefit:'減少撞擊造成嘅理智消耗',price:1650},
 truck:{name:'彩繪貨車',limit:16,acc:5.6,turn:1.17,w:1.22,l:3.24,mod:'氣壓懸掛',benefit:'減震防灑，煞車距離加長',price:2800},
 bike:{name:'經典電單車',limit:32,acc:13.2,turn:2.35,w:.35,l:.98,mod:'旅行側箱',benefit:'收藏感應距離加倍，車身加闊',price:660},
 cycle:{name:'人力三輪車',limit:8.2,acc:3.7,turn:2.69,w:.69,l:1.25,mod:'短齒比',benefit:'起步更快，極速略降',price:210}
}
export function wanted(){return {level:0,clock:0,capture:0,spawn:0,offences:0,injured:0,deaths:0,caught:0,lock:0}}
export function report(w,amount){
 w.level=Math.min(3,w.level+amount);w.clock=18+6*w.level;w.offences++
}
export function tickWanted(w,dt,danger){
 w.lock=Math.max(0,w.lock-dt)
 if(!w.level)return ''
 w.clock=danger?18+6*w.level:Math.max(0,w.clock-dt)
 w.capture=Math.max(0,w.capture+dt*(danger?1:-1.3))
 if(w.capture>=2.45){
  w.level=w.capture=w.clock=0;w.caught++;w.lock=3
  return 'caught'
 }
 if(!w.clock){
  w.level--;w.clock=w.level?13+w.level*4:0
  return w.level?'lower':'free'
 }
 return ''
}
// Swept oriented vehicle footprint in the game's local ground plane.
export function contact(kind,heading,from,to,p,r=.27,extra=0){
 const car=fleet[kind],c=Math.cos(heading),s=Math.sin(heading)
 const dx=p.x-from.x,dz=p.z-from.z,mx=to.x-from.x,mz=to.z-from.z
 let lo=0,hi=1
 for(const [x,v,h] of [[dx*c-dz*s,mx*c-mz*s,car.w+r+extra],[dx*s+dz*c,mx*s+mz*c,car.l+r]]){
  if(Math.abs(v)<.000001){if(Math.abs(x)>h)return false;continue}
  const a=(x-h)/v,b=(x+h)/v
  lo=Math.max(lo,Math.min(a,b));hi=Math.min(hi,Math.max(a,b))
  if(lo>hi)return false
 }
 return true
}
export function pedestrianHit(w,n,speed){
 if(n.down||Math.abs(speed)<.72)return ''
 n.down=true;n.age=0;n.fatal=Math.abs(speed)>=13.2
 n.fatal?w.deaths++:w.injured++
 report(w,n.fatal?3:1)
 return n.fatal?'fatal':'injury'
}
