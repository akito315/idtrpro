import {nodes,stamps} from './atlas.mjs'
// A passport stamp is awarded on entering a landmark, regardless of transport.
export function passport({$,player,street,distance,kiosks,message}){
 const points=stamps.map(k=>nodes[k])
 const locations=points.map(([x,y])=>street(x,y))
 const clamp=x=>Math.max(0,Math.min(100,x))
 const state={stamps:0,paid:0,score:0,record:0}
 try{
  const data=JSON.parse(localStorage.getItem('its-passport'))
  for(const k of Object.keys(state))if(Number.isFinite(data?.[k]))state[k]=data[k]
 }catch{}
 let health=100,energy=100,hunger=8,mind=100,rest=false,shock=0
 function save(){try{localStorage.setItem('its-passport',JSON.stringify(state))}catch{}}
 function stats(){
  const n=locations.filter((p,i)=>state.stamps&(1<<i)).length
  const medals=Number(state.record>=30)+Number(state.score>=500)+Number(state.record>=60)
  $('book').innerHTML='探索 '+Math.round(100*n/points.length)+'%　·　地標 '+n+' / '+points.length+'　·　嘟嘟車挑戰 '+Math.round(medals*100/3)+'%<br>最佳 '+Math.floor(state.record)+' 秒　／　'+state.score+' 分　·　累計消費 ₹'+state.paid+'<br>目標　生存 30 秒、擦撞 500 分、生存 60 秒'
 }
 function result(r){
  state.score=Math.max(state.score,r.best,r.score)
  state.record=Math.max(state.record,r.time,r.longest)
  save()
 }
 function tea(){
  if(!kiosks.some(k=>k.visible&&distance(k.position,player)<4.6)){message('行近茶檔就可以買奶茶');return}
  health=clamp(health+18);mind=clamp(mind+30);energy=100;hunger=clamp(hunger-35)
  state.paid+=15;save();message('奶茶　− ₹15　·　耐力回滿　·　餘額 ₹∞')
 }
 function tick(dt,sprint){
  for(let i=0;i<locations.length;i++){
   if(state.stamps&(1<<i)||distance(player,locations[i])>10)continue
   state.stamps|=1<<i;save()
   if(i!==0)message('發現新地標　·　Esc 查看進度')
  }
  shock-=dt
  energy=clamp(energy+(sprint?-8:hunger>80?3:10)*dt)
  if(energy<=0)rest=true
  if(energy>=25)rest=false
  hunger=clamp(hunger+dt*(sprint?.44:.126))
  mind=clamp(mind+dt*(hunger>=87?-.55:.135))
  health=clamp(health-dt*((hunger>=100?1:0)+(mind<=0?.6:0)))
  if(health<=0){
   health=90;mind=80;energy=85;hunger=25
   state.paid+=350;save()
   message('診所急救　− ₹350　·　狀態恢復')
  }
 }
 function impact(speed){
  if(shock>0)return
  health=clamp(health-speed*.49);mind=clamp(mind-9);shock=1
 }
 function show(onFoot){
  const values=[health,energy,hunger,mind]
  for(let i=0;i<4;i++){
   const row=$('stat'+i),v=Math.round(values[i])
   if(row.dataset.v!=v){row.dataset.v=v;row.firstElementChild.style.width=v+'%';row.lastElementChild.textContent=v}
  }
  $('chai').hidden=!onFoot||!kiosks.some(k=>k.visible&&distance(k.position,player)<4.6)
 }
 function reward(cost,hp=0,food=0,sanity=0,stamina=0){
  state.paid+=cost;health=clamp(health+hp);hunger=clamp(hunger-food);mind=clamp(mind+sanity);energy=clamp(energy+stamina);save()
 }
 return {stats,result,tea,tick,impact,show,locations,reward,read:()=>({...state,health,energy,hunger,mind}),stamped:i=>!!(state.stamps&(1<<i)),canRun:()=>!rest&&mind>5}
}
