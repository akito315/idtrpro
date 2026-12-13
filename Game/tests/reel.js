// Deterministic in-engine camera pass. Inputs and animation use the gameplay step.
function replay(){
 const fps=24
 let tick=0
 marker.visible=false
 sun.shadow.mapSize.set(1024,1024)
 const ease=t=>{t=clamp(t);return t*t*(3-2*t)}
 const start=()=>{player.copy(street(-2.42,68));walker.reset(-.171)}
 start()
 window.capturePose=()=>{
  for(let k=0;k<5;k++){
   const time=(5*tick+k)/(5*fps)
   if(tick===88&&k===0)walker.jump()
   stroll=time<1.79
   keys.clear()
   if(time>.24&&time<5.04)keys.add('KeyW')
   if(time>2.89&&time<4.7)keys.add('ShiftLeft')
   if(time>5.42&&time<6.34)keys.add('KeyA')
   view=0
   move(1/(5*fps))
  }
  const t=tick/fps
  view=-.19-1.19*ease((t-.5)/2.98)+1.42*ease((t-4.66)/2.03)
  walkCam=3.08+.499*ease((t-1.2)/2.5)
  pitch=.096
  camera()
  daylight(1/fps)
  draw(scene,cam,true)
  tick++
  return screen.toDataURL('image/jpeg',.952).split(',')[1]
 }
}
