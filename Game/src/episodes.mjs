const clamp=(x,low=0,high=100)=>Math.max(low,Math.min(x,high))
export const events={
 train:{title:'外掛火車跑酷',tag:'WESTERN LINE',hint:'A / D 換邊，中央上車頂，兩側掛車外。紅色路障要避，矮欄可按空白鍵跳過。撐過 500 米。'},
 food:{title:'街頭小食挑戰',tag:'DHARAVI TASTING',hint:'游標喺綠色區時按空白鍵食一啖，W 飲乳酪。40 秒內完成八款小食，腸胃值到 100 即出局。'},
 swim:{title:'恒河 100 米',tag:'RIVER SPRINT',hint:'輪流按 A、D 划水，左右方向鍵避開紅色污染區。藍色浮標補水，65 秒內游完 100 米。'},
 jet:{title:'河上電單車',tag:'SUNSET CIRCUIT',hint:'按住 W 加速，A / D 轉向，S 減速。40 秒內通過 8 道浮標門，最多漏兩道。'}
}
export const dishes=['香脆水球','炸薯餃','青醬薄餅','香辣薯堡','奶油咖哩','鷹嘴豆餅','香料燴飯','玫瑰奶球']
export function round(mode,random=Math.random){
 const r={mode,time:0,x:0,v:0,distance:0,goal:mode==='train'?500:mode==='jet'?320:100,life:100,stamina:100,load:0,progress:0,paid:0,score:0,bar:.5,delay:0,combo:0,jump:0,lane:-1,stroke:0,last:-2,side:1,phase:0,hit:0,notice:'',sign:0,objects:[],end:false,won:false}
 if(mode==='train'){
  r.x=-1
  for(let n=0;n<23;n++){
   const safe=n===0?0:Math.floor(random()*3)-1
   for(let lane=-1;lane<=1;lane++)if(lane!==safe&&(lane===-1||random()>.29))r.objects.push({z:32+n*20,lane,low:n%3===1})
  }
 }
 if(mode==='swim'){
  for(let i=0;i<8;i++){
   const x=Math.sin(i*2.48)*2.56
   r.objects.push({z:10+i*11,x,radius:1.65},{z:13+i*11,x:x>0?-1.8:2,water:true})
  }
 }
 if(mode==='jet')for(let i=0;i<10;i++)r.objects.push({z:28+i*30,x:Math.sin(i*1.62)*3.4})
 return r
}
function note(r,msg){r.notice=msg;r.sign=1.18}
function finish(r,win,why){r.end=true;r.won=win;r.notice=why}
export function press(r,code){
 if(r.end)return
 if(r.mode==='train'){
  if(['KeyA','ArrowLeft'].includes(code))r.lane=Math.max(-1,r.lane-1)
  if(['KeyD','ArrowRight'].includes(code))r.lane=Math.min(1,r.lane+1)
  if(code==='Space'&&r.jump<=0&&r.stamina>=13){r.jump=.74;r.stamina-=13}
 }else if(r.mode==='food'&&r.delay<=0){
  if(code==='KeyW'){
   r.paid+=35;r.load=Math.max(0,r.load-32);r.life=clamp(r.life+6);r.delay=1.58;note(r,'凍乳酪　− ₹35')
  }else if(code==='Space'){
   const perfect=Math.abs(r.bar-.5)<.153
   r.paid+=25+r.progress*4;r.load+=perfect?12:36
   r.life=clamp(r.life+(perfect?6:-22));r.progress++;r.delay=.71;r.score+=perfect?125:25
   note(r,perfect?'火候啱啱好　+125':'太急！腸胃負荷 +36')
   if(r.load>=100||!r.life)finish(r,false,'腸胃超出負荷')
   else if(r.progress>=8)finish(r,true,'八款小食完成')
  }
 }else if(r.mode==='swim'&&(code==='KeyA'||code==='KeyD')){
  const hand=code==='KeyA'?-1:1,delta=r.time-r.last
  if(delta<.14)return
  if(hand!==r.side){
   r.side=hand;r.stroke+=1;r.combo=delta<.72?r.combo+1:1
   r.v=Math.min(3.9,r.v+.95+(delta>.28&&delta<.64?.37:0))
   r.last=r.time;r.stamina=clamp(r.stamina-(delta<.28?4.2:1.35))
  }else {r.combo=0;note(r,hand===1?'下一下按 A':'下一下按 D')}
 }
}
export function advance(r,k,dt){
 if(r.end)return
 r.time+=dt;r.sign-=dt;r.delay-=dt;r.hit=Math.max(0,r.hit-dt)
 if(r.mode==='train'){
  r.jump=Math.max(0,r.jump-dt)
  r.x+=clamp(r.lane-r.x,-dt*4.1,dt*4.1)
  r.stamina=clamp(r.stamina+dt*(Math.abs(r.x)<.3?11:-1.6))
  r.v=(13+r.distance*.013)*(r.stamina<5?.8:1)
 }else if(r.mode==='food'){
  r.phase+=dt*(2.65+.23*r.progress)
  r.bar=.5+.491*Math.sin(r.phase)
  r.load=Math.max(0,r.load-dt*1.31)
  r.life=clamp(r.life-dt*Math.max(0,r.load-62)*.12)
  if(r.time>40||r.life<=0)finish(r,false,r.life?'市集收檔':'生命值用盡')
  return
 }else if(r.mode==='swim'){
  r.stamina=clamp(r.stamina+dt*(r.time-r.last>.78?7:1.49))
  r.x=clamp(r.x+dt*3.68*k,-5,5)
  r.v=Math.max(.24,r.v*Math.exp(-dt*(r.stamina>10?.97:1.94)))
  const hot=r.objects.some(a=>!a.water&&Math.hypot(r.x-a.x,(r.distance-a.z)*.66)<a.radius)
  r.hot=hot;r.life-=dt*(hot?12.7:.84)
  if(hot){r.v*=Math.exp(-dt*.88);r.hit=.33;r.stamina=clamp(r.stamina-15*dt);note(r,'缺水　·　離開紅色區')}
  r.phase+=dt*(1.5+r.v*1.21)
  if(r.life<=0||r.time>65)finish(r,false,r.life<=0?'脫水退賽':'超出限時')
 }else{
  r.x=clamp(r.x+k*dt*5.88,-6,6)
  r.v+=(k===0?1:.8)*dt*((r.gas?14.5:r.brake?3:8)-r.v)
  if(r.time>40)finish(r,false,'超出限時')
 }
 if(r.end)return
 r.distance+=r.v*dt
 for(const a of r.objects){
  if(a.done||a.z>r.distance)continue
  a.done=true
  if(r.mode==='train'){
   if(Math.abs(a.lane-r.x)<.61&&(!a.low||r.jump<.12||r.jump>.62)&&!r.hit){
    r.hit=.72;r.life-=34;note(r,'撞到路障　−34')
   }else r.score+=25
  }else if(r.mode==='swim'){
   if(a.water&&Math.abs(a.x-r.x)<1.22){r.life=clamp(r.life+17);r.stamina=clamp(r.stamina+12);note(r,'補水　+17');a.taken=true}
  }else if(Math.abs(a.x-r.x)<2.26){r.progress++;r.score+=150;note(r,'過門　+150')}
  else{r.hit=.33;note(r,'漏咗一道門')}
 }
 if(r.life<=0)finish(r,false,'體力用盡')
 else if(r.distance>=r.goal){
  const won=r.mode!=='jet'||r.progress>=8
  finish(r,won,won?'挑戰成功':'通過少於八道門')
 }
}
export const chapters=[
 {title:'咖哩唔可以郁',kind:'auto',intro:'90 秒內送到首映禮。急煞急轉會灑出咖哩，最少保留 80%。',stops:[[0,39,'帶咖哩穿越市集'],[-77,65,'繞過工場上橋'],[-124,-3,'過河去 Bandra'],[-71,-18,'將咖哩交畀導演']]},
 {title:'臨時男主角',kind:'taxi',intro:'三個路口停車對拍。到金色區按空白鍵，最後落車跳舞三拍。',stops:[[0,39,'市集開鏡'],[0,14,'自然公園'],[92,48,'山丘堡壘'],[118,-3,'車站換位　·　落車對拍三次']]},
 {title:'直播最後一班車',kind:'auto',intro:'帶膠卷去車站，完成火車跑酷，再趕去河岸放映。',stops:[[45,70,'載住膠卷去 Sion'],[118,-3,'登上片場列車'],[59,-64,'趕去河岸放映']]},
 {title:'全城逃走中',kind:'bike',intro:'黑衣追捕員加入直播。100 秒內經過四個檢查點，再返市集。',stops:[[0,14,'自然公園'],[92,48,'穿越 Sion'],[80,99,'轉入車站'],[0,86,'達拉維南口'],[0,39,'返到市集完成直播']]}
]
export function startStory(id){return {id,stage:0,time:[90,165,140,100][id],soup:100,wave:0,beat:0,hits:0,miss:0,delay:0,ready:false,boarding:false}}
export function updateStory(q,dt,speed,change,turn,soft){
 q.time-=dt;q.beat=(q.beat+dt*1.6)%1;q.delay-=dt
 if(q.id!==0)return
 const lateral=speed*turn
 q.wave+=(.44*Math.abs(change)+.011*Math.abs(lateral)-q.wave*2.7)*dt
 q.soup=Math.max(0,q.soup-dt*Math.max(0,q.wave-.84)*(soft?1.38:2.35))
}
