import {plates} from '../../Shared/curry'
import {create,honk,advance,COOLDOWN} from './traffic.mjs'
import {createView} from './street'
const $=id=>document.getElementById(id),keys=new Set()
const two=n=>String(n).padStart(2,'0')
function clock(t){return two(Math.floor(t/60))+':'+two(Math.floor(t)%60)+'.'+Math.floor(t*10)%10}
let s=create(),mode='loading',last=0,draw,ctx,motor,volume,best=0,longest=0,until=0,dirty=true
const embedded=parent!==window
$('back').hidden=!embedded
try{best=+localStorage.hornBest||0;longest=+localStorage.hornTime||0}catch{}
function audio(){
 try{
  if(!ctx){
   ctx=new AudioContext()
   motor=ctx.createOscillator();volume=ctx.createGain();volume.gain.value=0
   motor.type='triangle';motor.connect(volume);volume.connect(ctx.destination);motor.start()
  }
  ctx.resume()
 }catch{}
}
function tone(freq,dur,delay=0,type='sine'){
 if(!ctx)return
 const o=ctx.createOscillator(),g=ctx.createGain(),t=ctx.currentTime+delay
 o.type=type;o.frequency.setValueAtTime(freq,t);o.frequency.exponentialRampToValueAtTime(freq*.93,t+dur)
 o.connect(g);g.connect(ctx.destination);g.gain.setValueAtTime(.08,t)
 g.gain.exponentialRampToValueAtTime(.00001,t+dur);o.start(t);o.stop(t+dur)
}
function events(){
 for(const e of s.events.splice(0)){
  if(e.type==='horn'){
   for(let hz of [396,502]){tone(hz,.45,0,'sawtooth');tone(hz,.38,.166,'sawtooth')}
   if(e.count)popup('響號　·　'+e.count+' 個讓路')
  }
  if(e.type==='impact'){tone(92,.57,0,'square');popup(e.star?'通緝　+1 碟咖哩飯':'車身受損')}
  if(e.type==='graze'){tone(603,.3);tone(902,.4,.066);popup('擦身　×'+e.chain+'　+'+e.points)}
 }
}
function popup(t){$('popup').textContent=t;until=s.time+1.05}
function hud(){
 $('clock').textContent=clock(s.time)
 $('points').textContent=String(s.score).padStart(6,'0')
 plates($('dishes'),s.dishes)
 $('km').textContent=mode==='ready'?0:Math.round(s.speed*3.6)
 $('ready').textContent=s.horn?s.horn.toFixed(1)+' s':'可用'
 $('fill').style.transform='scaleX('+(1-s.horn/COOLDOWN)+')'
 $('tint').style.boxShadow='inset 0 0 12vw rgba(255,42,16,'+s.flash*1.88+')'
 if(s.time>=until)$('popup').textContent=''
 if($('life').dataset.hp!=s.hp){
  $('life').dataset.hp=s.hp
  $('life').innerHTML='<i></i>'.repeat(s.hp)+'<i style="background:#362825"></i>'.repeat(3-s.hp)
 }
}
function save(){
 best=Math.max(best,s.score);longest=Math.max(longest,s.time)
 try{localStorage.hornBest=best;localStorage.hornTime=longest}catch{}
}
function show(next){
 mode=next;keys.clear();dirty=true
 if(volume)volume.gain.setTargetAtTime(0,ctx.currentTime,.055)
 $('panel').hidden=false;$('popup').textContent='';$('go').disabled=false
 $('title').textContent=next==='ready'?'嘟嘟車突圍':next==='paused'?'暫停':s.dishes===3?'三碟咖哩飯　·　被捕':'車身損毀'
 $('go').textContent=next==='ready'?'W　出發':next==='paused'?'Esc　繼續':'R　再玩'
 if(next==='over'){
  save()
  $('help').innerHTML='今次　'+clock(s.time)+'　／　'+s.score+' 分<br>個人紀錄　'+clock(longest)+'　／　'+best+' 分'
 }else if(next==='paused'){
  $('help').innerHTML='響號會令前方嘅行人同機車閃避。<br>貨車同牛唔會讓路，記得提早轉向。'
 }
}
function start(){
 if(mode==='loading'||mode==='running')return
 if(mode==='over'){s=create();until=0}
 $('go').blur();$('panel').hidden=true;mode='running';last=performance.now();audio()
}
function back(){
 if(!embedded)return
 save()
 if(ctx)ctx.close()
 parent.postMessage({type:'return-traffic',score:s.score,time:s.time,best,longest},'*')
}
function frame(now){
 requestAnimationFrame(frame)
 if(mode!=='running'&&!dirty)return
 const dt=mode==='running'?Math.max(0,Math.min((now-last)*.001,.12)):0
 last=now;dirty=false
 if(dt){
  const held=(a,b)=>keys.has(a)||keys.has(b)
  advance(s,{gas:held('KeyW','ArrowUp'),brake:held('KeyS','ArrowDown'),
   steer:+held('KeyD','ArrowRight')-held('KeyA','ArrowLeft')},dt)
  if(motor){motor.frequency.value=49+2.9*s.speed;volume.gain.setTargetAtTime(.044,ctx.currentTime,.063)}
  events()
  if(s.over)show('over')
 }
 hud();draw(s,dt)
}
$('go').onclick=start;$('back').onclick=back
addEventListener('keydown',e=>{
 if(e.ctrlKey||e.metaKey||e.altKey||e.repeat)return
 if(e.code==='KeyB'){back();return}
 if(mode==='loading')return
 if(e.code==='Escape'){if(mode==='running')show('paused');else if(mode==='paused')start();return}
 if(e.code==='Enter'||(e.code==='KeyR'&&mode==='over')){start();return}
 if(mode==='ready'&&['KeyW','ArrowUp'].includes(e.code))start()
 if(mode!=='running')return
 keys.add(e.code)
 if(e.code==='Space'){e.preventDefault();honk(s)}
})
addEventListener('keyup',e=>keys.delete(e.code))
addEventListener('blur',()=>{if(mode==='running')show('paused')})
addEventListener('resize',()=>{dirty=true})
async function init(){
 try{
  await Promise.all(['Hindi','Sign','Title','Stats'].map(f=>document.fonts.load('36px '+f)))
  draw=createView($('play'));show('ready');frame(performance.now())
 }catch(e){$('title').textContent='載入失敗';$('help').textContent='請開啟 WebGL 2 硬件加速。';console.error(e)}
}
init()
