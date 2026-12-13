// Run from the project root under Electron with the extracted resources/app directory.
const {app}=require('electron')
const path=require('node:path')
const payload=path.resolve(process.argv.at(-1))
app.once('browser-window-created',(_event,window)=>{
 const wc=window.webContents
 wc.on('render-process-gone',(_,why)=>{console.error('Renderer exited',why);app.exit(2)})
 wc.once('did-finish-load',async()=>{
  try{
   const test=await wc.executeJavaScript(`(async()=>{
    for(let n=0;n<160&&document.querySelector('#hud').hidden;n++)await new Promise(resolve=>setTimeout(resolve,200))
    if(document.querySelector('#hud').hidden)throw Error(document.querySelector('#status').innerText)
    for(const code of ['KeyC','KeyN','KeyF','KeyM'])window.dispatchEvent(new KeyboardEvent('keydown',{code}))
    const showMap=!document.querySelector('#mapMenu').hidden;
    const send=(target,code)=>target.dispatchEvent(new KeyboardEvent('keydown',{code}));
    send(window,'KeyB')
    const child=document.getElementById('survival').contentWindow
    for(let n=0;n<160&&child.document.getElementById('go')?.disabled!==false;n++)await new Promise(resolve=>setTimeout(resolve,200))
    if(child.document.getElementById('go')?.disabled!==false)throw Error('Challenge failed')
    send(child,'KeyW')
    send(child,'Space')
    await new Promise(resolve=>setTimeout(resolve,500))
    const inGame=child.document.getElementById('panel').hidden
    send(child,'KeyB')
    for(let i=0;i<40&&document.getElementById('survival');i++)await new Promise(resolve=>setTimeout(resolve,100))
    if(!inGame||document.getElementById('survival'))throw Error('Return to city')
    return {challenge:inGame,title:document.title,mission:document.querySelector('#mission').innerText,map:showMap,platform:navigator.platform}
   })()`)
   console.log('Packaged game test',JSON.stringify(test))
   app.exit(test.map&&test.mission?0:3)
  }catch(err){console.error(err);app.exit(4)}
 })
})
require(path.join(payload,'main.cjs'))
