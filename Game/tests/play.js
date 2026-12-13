// Appended to the unbundled entry by the test build only.
function runTests(){
 $('hud').hidden=false
 const results=[]
 function check(result,label){
  if(!result)throw new Error(label+' failed at '+JSON.stringify(player))
  results.push(label)
 }
 const press=(k)=>window.dispatchEvent(new KeyboardEvent('keydown',{code:k}))
 const up=(k)=>window.dispatchEvent(new KeyboardEvent('keyup',{code:k}))
 const advance=(ticks)=>{for(let i=0;i<ticks;i++)move(1/60)}
 const forward=(ticks)=>{press('KeyW');advance(ticks);up('KeyW')}
 try{
  check(nearest()===vehicles[0],'starting vehicle')
  press('KeyP');up('KeyP')
  check($('hud').hidden&&!marker.visible,'clean view')
  press('KeyP');up('KeyP')
  check(!$('hud').hidden&&marker.visible,'restore HUD')
  press('KeyF');up('KeyF');forward(227)
  check(driver&&speed>0&&player.z<-10&&stage===1,'first pickup by road')
  press('Space');advance(66);up('Space');press('KeyF');up('KeyF')
  check(!driver&&hero.visible,'brake and exit')
  for(const section of ['east','west']){
   press('KeyM');up('KeyM');check(paused&&$('mapMenu').hidden===false,'map '+section)
   $(section).click();forward(333)
   check(distance(player,street(section==='east'?96:-96,section==='east'?-32:32))<2,'walk alley '+section)
  }
  check(job===1&&cash===1900&&JSON.parse(localStorage.rushSave1).cash===1900,'delivery reward and save')
  travel('center')
  press('KeyF');up('KeyF');check(driver!==null,'re-enter')
  // Verify the remaining mission checkpoints and timer state machine.
  function checkpoint(){player.copy(target);progress(1/60)}
  for(let i=0;i<3;i++)checkpoint()
  check(job===2&&cash===2800,'taxi reward')
  checkpoint();check(timer===60,'start race')
  progress(61);check(timer===null&&stage===0,'race timeout')
  for(let i=0;i<5;i++)checkpoint()
  check(job===0&&lap===1&&cash===4300,'race reward and replay')
  press('Escape');up('Escape');check(paused,'pause');$('continue').click()
  check(!paused,'resume')
  window.testResult=results
 }catch(error){window.testResult={results,error:error.stack}}
}
