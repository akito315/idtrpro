const {app,BrowserWindow,Menu,screen,session,dialog}=require('electron')
const path=require('node:path')
app.setName('India Travel Simulator')
app.setAppUserModelId('IndiaTravelSimulator.Game')
let game

async function launch(){
 Menu.setApplicationMenu(null)
 const local=session.defaultSession
 local.setPermissionRequestHandler((_contents,_permission,reply)=>reply(false))
 local.setPermissionCheckHandler(()=>false)
 local.webRequest.onBeforeRequest({urls:['http://*/*','https://*/*']},(_details,reply)=>reply({cancel:true}))
 const {width,height}=screen.getPrimaryDisplay().workAreaSize
 game=new BrowserWindow({
  width:Math.min(1600,width),height:Math.min(950,height),minWidth:800,minHeight:450,
  title:'India Travel Simulator ｜ 印度旅行模擬器',backgroundColor:'#141622',autoHideMenuBar:true,
  icon:path.join(__dirname,'icon.png'),show:false,
  webPreferences:{sandbox:true,contextIsolation:true,nodeIntegration:false,webSecurity:true,devTools:false}
 })
 game.webContents.on('will-navigate',event=>event.preventDefault())
 game.webContents.setWindowOpenHandler(()=>({action:'deny'}))
 game.webContents.on('before-input-event',(event,key)=>{
  if(key.type==='keyDown'&&!key.isAutoRepeat&&(key.code==='F11'||(key.alt&&key.code==='Enter'))){
   event.preventDefault()
   game.setFullScreen(!game.isFullScreen())
  }
 })
 game.once('ready-to-show',()=>{game.maximize();game.show()})
 game.on('closed',()=>{game=null})
 await game.loadFile(path.join(__dirname,'index.html'))
}
app.whenReady().then(launch).catch(error=>{
 dialog.showErrorBox('India Travel Simulator','啟動失敗，請先解壓縮成個遊戲資料夾。\n'+error.message)
 app.quit()
})
app.on('window-all-closed',()=>app.quit())
