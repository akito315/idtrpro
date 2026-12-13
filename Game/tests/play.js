// Runs against the live city, input listeners and simulation in the test build.
function runTests(){
 $('hud').hidden=false
 const results=[]
 function check(result,label){
  if(!result)throw new Error(label+' at '+JSON.stringify(player))
  results.push(label)
 }
 const press=code=>window.dispatchEvent(new KeyboardEvent('keydown',{code}))
 const up=code=>window.dispatchEvent(new KeyboardEvent('keyup',{code}))
 const advance=(ticks)=>{for(let i=0;i<ticks;i++)move(1/60)}
 const tap=k=>{press(k);up(k)}
 try{
  check(nearest()===vehicles[0],'starting vehicle')
  tap('KeyP');check($('hud').hidden&&!marker.visible,'clean view')
  tap('KeyP');check(!$('hud').hidden&&marker.visible,'restore HUD')
  const fails=[]
  for(const r of roads)for(let i=0;i<=r.len;i+=.35){
   const [x,z]=along(r,i)
   if(blocked(x,z,1.27)){fails.push(r.a+'-'+r.b);break}
  }
  check(!fails.length,'all '+roads.length+' road centrelines (2.54m) '+fails)
  check(lots.length>110&&lots.every(o=>blocked(o.x,o.z,.25)),'registered buildings '+lots.length)
  check(journal.locations.every(o=>!blocked(o.x,o.z,.35))&&collect.every(o=>!blocked(o.position.x,o.position.z,.35)),'landmarks and collectibles')
  // Sample actual gaps along all four sides. A point is passable whenever
  // neither its radius nor a visible prop overlaps the rendered footprints.
  let checked=0
  for(const o of lots)for(const i of [-1,1])for(const j of [-1,1]){
   const a=o.x+o.c*(o.w+.69)*i+o.s*(o.d*.84)*j
   const b=o.z-o.s*(o.w+.69)*i+o.c*(o.d*.84)*j
   if(solids.some(v=>abs((a-v.x)*v.c-(b-v.z)*v.s)<v.w+.34&&abs((a-v.x)*v.s+(b-v.z)*v.c)<v.d+.34))continue
   if(blocked(a,b,.315))throw new Error('false alley collision')
   checked++
  }
  check(checked>450,'open points by facades '+checked)
  tap('KeyG');camera();check(drone&&cam.position.y===54,'drone view')
  tap('KeyG');camera();check(!drone&&cam.position.y<3,'return on foot')
  tap('KeyF')
  press('KeyW');advance(130);up('KeyW')
  life.ui()
  check(driver&&life.w.deaths>=1&&people.some(n=>n.down&&n.fatal),'drive into crossing NPC, fatal')
  check(life.w.level===3&&$('wanted').querySelectorAll('svg').length===3&&life.cops.filter(c=>c.active).length===4,'three curry plates and pursuit')
  press('Space');advance(560);up('Space')
  check(life.w.caught>=1&&life.w.level===0,'arrest and reset')
  advance(190)
  travel('center');tap('KeyF')
  const n=people.find(n=>!n.down)
  n.a.visible=true;n.a.position.copy(player);n.a.position.z-=1.56
  life.collide(driver,player,4)
  check(n.down&&!n.fatal&&life.w.injured>0&&life.w.level===1,'slower nonfatal collision')
  life.update(.2,driver)
  check(n.a.rotation.x>.1,'fall animation')
  tap('KeyY')
  check(!life.w.level&&life.w.lock>0,'ticket')
  advance(749)
  check(!n.down,'injured pedestrian recovers')
  speed=0;tap('KeyF');check(!driver&&hero.visible,'exit')
  for(const section of ['east','west']){
   tap('KeyM');check(paused&&$('mapMenu').hidden===false,'map '+section)
   $(section).click();check(!paused&&!blocked(player.x,player.z,.33),'travel '+section)
  }
  for(const kind in fleet){
   garage(kind);tap('KeyU')
   check(driver.kind===kind&&driver.tuned,'garage and upgrade '+kind)
  }
  garage('auto')
  job=stage=lap=0;cash=1250;timer=null;objective()
  function checkpoint(){player.copy(target);speed=0;progress(1/60)}
  for(let i=0;i<3;i++)checkpoint()
  check(job===1&&cash===1900&&JSON.parse(localStorage.rushSave1).cash===1900,'delivery reward and save')
  for(let i=0;i<3;i++)checkpoint()
  check(job===2&&cash===2800,'taxi reward')
  checkpoint();check(timer===60,'start race')
  progress(61);check(timer===null&&stage===0,'race timeout')
  for(let i=0;i<5;i++)checkpoint()
  check(job===0&&lap===1&&cash===4300,'race reward and replay')
  tap('KeyJ');check(paused&&$('hub').children.length>=17,'travel journal');$('continue').click()
  check(!paused,'resume')
  beginChapter(0);for(let i=0;i<4;i++)checkpoint()
  check(!story&&record.stories===1,'curry delivered')
  beginChapter(1)
  for(let i=0;i<6;i++){
   if(i===3)driver=null
   checkpoint();story.beat=.5;story.delay=0;tap('Space')
  }
  check(!story&&record.stories===3,'dance delivered')
  beginChapter(2);checkpoint();checkpoint()
  check(activity?.mode==='train'&&activity.part,'train in story')
  activity.end=activity.won=true;eventKey('Enter');checkpoint()
  check(!story&&record.stories===7,'film delivered')
  beginChapter(3);check(life.w.level===3,'live pursuit started')
  for(let i=0;i<5;i++)checkpoint()
  check(!story&&record.stories===15,'live pursuit completed')
  window.testResult=results
 }catch(error){window.testResult={results,error:error.stack}}
}
