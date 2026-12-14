extends Control
const FONT=preload("res://art/NotoHK.otf")
const Map=preload("map.gd")
const INK=Color("0a1821ef")
const BOX=Color("1a313c")
const PAPER=Color("fff6e6")
const MUTED=Color("a6bdc0")
const GOLD=Color("ffba5e")
const BLUE=Color("69dfc7")
const RED=Color("fc8068")
var g
var chart
var buttons=[]
var start
func _ready():
 chart=Map.new()
 chart.g=g
 chart.clip_contents=true
 add_child(chart)
func rect(x,y,w,h,c=INK):draw_rect(Rect2(x,y,w,h),c)
func word(x,y,s,n=18,c=PAPER):
 draw_string(FONT,Vector2(x,y),str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func center(x,y,s,n=19,c=PAPER):
 draw_string(FONT,Vector2(x-420,y),str(s),HORIZONTAL_ALIGNMENT_CENTER,840,n,c)
func button(x,y,w,h,s,action,c=PAPER):
 var r=Rect2(x,y,w,h)
 buttons.append([r,action])
 var on=r.has_point(get_local_mouse_position())
 draw_rect(r,GOLD if on else BOX)
 word(x+13,y+h*.5+7,s,18,INK if on else c)
func choose(pos):
 if g.panel=="map":
  for k in chart.marks:
   if pos.distance_to(chart.position+chart.marks[k])<15:
    direct(k)
    return
 for btn in buttons:
  if not btn[0].has_point(pos):continue
  var i=btn[1]
  if i==-1:g.toggle("")
  elif i==-2:g.get_tree().quit()
  elif i==-3:g.toggle("");g.trial.leave()
  elif i==-4:g.end_task(false,"已取消行程");g.toggle("")
  elif i==-6:g.toggle("map")
  elif i==-7:g.toggle("settings")
  elif i==-8:g.test_mode()
  elif i==-9:g.press(KEY_F11)
  elif i==-10:
   g.music.mute=not g.music.mute
   AudioServer.set_bus_mute(0,g.music.mute)
  elif i==-11:g.change_time(not g.night)
  elif i==-12:
   if g.street.plates>=3:g.street.clear_heat()
   else:g.street.wanted(1)
  elif i==-14:g.binding_brake=true
  elif i==-13:g.vitals=[100.,100.,0.,100.]
  elif i>=40:
   g.toggle("")
   g.warp(i-40)
  elif i>=20:
   g.toggle("")
   g.street.garage(i-20)
  elif g.panel=="map":direct(i)
  else:g.activate(i)
  return
func direct(k):
 g.street.favour.clear()
 if g.job>=0:g.end_task(false,"已更改路線")
 g.objective=k
 g.toggle("")
 g.note("導航　"+g.title(k)+"　　到埗按 E")
func _process(_dt):
 if g and g.panel!="":queue_redraw()
func show_map(big,x,y):
 chart.visible=true
 chart.position=Vector2(x,y)
 chart.large=big
 chart.size=Vector2(752,640) if big else Vector2(233,178)
 chart.queue_redraw()
func plates(x,y,n):
 for i in 3:
  var p=Vector2(x+i*43,y)
  var full=n>i
  draw_circle(p,17,Color("eee7d6") if full else Color("405865"),true,-1,true)
  draw_circle(p,14,Color("784021") if full else Color("223440"),true,-1,true)
  draw_circle(p+Vector2(3,1),10,Color("ee8527") if full else Color("354953"))
  for j in 5:draw_circle(p+Vector2(-6+sin(j)*2,j*3-6),4.7,PAPER if full else Color("658088"))
  for j in 3:draw_circle(p+Vector2(5+j%2*3,-5+j*5),2.2,Color("8a3f1d") if full else BOX)
func progress():
 var n=0
 for p in g.atlas.ids:n+=int(g.atlas.seen(g.atlas.point(p)))
 return "探索 %d%%　　挑戰 %d%%　　印章 %d / 12　　膠卷 %d / 10"%[roundi(100.*(n+g.atlas.count(g.data.gangaSeals))/(g.atlas.ids.size()+3)),g.atlas.progress(),g.atlas.count(g.data.stamps)+g.atlas.count(g.data.gangaSeals),g.atlas.count(g.data.reels)]
func option(i):
 var code="123456ABCDEFG↔"[i]
 return code+"　"+g.title(i)+("   ✓" if i<13 and g.atlas.completed(i) else "")
func menu():
 var x=start.x+90
 var y=start.y+37
 rect(0,0,size.x,size.y,Color("09151ecd"))
 rect(x,y,1260,736)
 rect(x,y,6,736,GOLD)
 word(x+32,y+51,"城市地圖"+("   ·   TEST" if g.author else "") if g.panel=="map" else "印度旅行模擬器",30)
 word(x+335,y+48,progress(),19,BLUE)
 button(x+1100,y+17,130,45,"Esc　返回",-1)
 if g.panel=="map":
  show_map(true,x+29,y+74)
  word(x+818,y+104,"瓦拉納西  /  GANGES" if g.east else "孟買  /  MUMBAI",23,GOLD)
  word(x+818,y+137,"工場 %d / 12　路人委託 %d"%( [g.atlas.count(g.data.workshops),g.data.favours] ),17,MUTED)
  var list=[2,13] if g.east else range(14)
  for j in list.size():
   var i=list[j]
   button(x+818,y+151+j*38,378,35,option(i),i,BLUE if i<6 else GOLD)
  word(x+818,y+711,"深色為未探索地區　　金點為收藏品",16,MUTED)
  return
 for j in 3:
  var xx=x+32+405*j
  word(xx,y+111,["01　小遊戲","02　故事與委託","03　召車"][j],22,GOLD)
  for k in [6,7,5][j]:
   var id=k+[0,6,20][j]
   if g.east and j>0:continue
   var caption=option(id) if j<2 else g.street.NAMES[k]+"　／　"+g.street.MODS[k]
   button(xx,y+128+k*48,378,44,caption,id)
 button(x+32,y+416,378,44,"↔　"+g.title(13)+"　　₹1,250",13,BLUE)
 if g.job>=0:button(x+842,y+374,378,44,"取消行程",-4,RED)
 word(x+437,y+454,g.story.journal(g),16,GOLD)
 word(x+32,y+506,"WASD　移動　　Shift　跑　　空白鍵　跳／響號　　F　上落車　　E　互動　　T　買奶茶　　1 至 6　動作",18)
 word(x+32,y+541,"滑鼠右鍵拖動　轉鏡頭　　G　鳥瞰　　N　日夜　　U　改車　　R　電台　　V　靜音　　F11　全螢幕",18,MUTED)
 word(x+32,y+610,"I　路人互動／工場服務　　 Delete　放棄路人委託　　 Backspace　扶正翻側車輛",16,MUTED)
 word(x+32,y+581,"累計消費 ₹%d　　突圍紀錄 %.1f 秒　　擦身 %d 分　　熱舞最高連擊 %d"%[g.data.paid,g.data.record,g.data.score,g.data.combo],18,BLUE)
 button(x+32,y+628,368,56,"設定　／　TEST MODE",-7,GOLD)
 button(x+437,y+628,368,56,"M　地圖與導航",-6,BLUE)
 button(x+842,y+628,368,56,"儲存及離開",-2)
func meter(x,y,w,val,tone):
 rect(x,y,w,7,Color("475764"))
 rect(x,y,w*clampf(val/100.,0.,1.),7,tone)
func event():
 var e=g.trial
 var d=e.d
 var i=e.mode
 var x=size.x*.5
 var y=size.y
 rect(30,26,330,74)
 word(48,58,g.title(i),22,GOLD)
 word(48,85,"Esc　暫停　　Q　返回城市",16,MUTED)
 rect(size.x-377,26,347,115)
 var h=size.x-355
 word(h,58,("生存 %.1f 秒" if i==5 else "時間 %.1f 秒")%d.time,20)
 match i:
  0:
   word(h,90,"%d / 500 m"%d.dist,22,BLUE)
   meter(h,112,302,d.stamina,BLUE)
   if d.get("advice","")!="":center(x,151,d.advice,24,GOLD)
  1:
   word(h,87,"%s　%d / 8　生命 %d"%[e.DISHES[mini(7,d.n)],d.n,d.life],18)
   word(h,119,"腸胃",16)
   meter(h+60,110,240,d.load,RED)
   rect(x-250,y-162,500,57)
   rect(x-225,y-139,450,10,BOX)
   rect(x-69,y-144,138,20,BLUE)
   rect(x-229+d.bar*450,y-151,8,34,PAPER)
  2,3:
   word(h,89,"%d / 100 m　生命 %d"%[d.dist,d.life] if i==2 else "%d / 320 m　門 %d / 8"%[d.dist,d.n],21,BLUE)
   if i==2:meter(h,114,300,d.stamina,BLUE)
  4:
   word(h,89,"回合 %d － %d　　 %d 連擊"%[e.wins,e.losses,e.combo],19)
   word(h,118,"你 %d　　對手 %d　　%+d ms"%[e.pts,e.other,g.data.offset],18,BLUE)
   rect(x-317,y-244,634,149)
   for j in e.keys.size():
    var active=j<e.typed.size()
    var pos=x+(j-e.keys.size()*.5)*71
    rect(pos+4,y-228,62,62,(BLUE if e.typed[j]==e.keys[j] else RED) if active else BOX)
    center(pos+35,y-184,["←","↑","→","↓"][e.keys[j]],36,INK if active else PAPER)
   rect(x-270,y-135,540,6,MUTED)
   rect(x-26,y-143,52,22,GOLD)
   draw_circle(Vector2(x-270+e.beat*67.5,y-132),10,PAPER)
   if e.dialogue!="":center(x,y-258,e.dialogue,32,GOLD)
  5:
   word(h,88,"擦身 %d　　%d km/h"%[d.score,d.v*3.6],20,BLUE)
   plates(h+17,116,d.plates)
   meter(h+155,112,145,d.life,RED)
 rect(x-424,y-80,848,52)
 center(x,y-46,e.HELP[i])
 if d.sign>0 and not d.end:
  rect(x-210,49,420,48)
  center(x,81,d.status,21,GOLD)
 if d.end or g.panel=="pause":
  rect(x-303,y*.5-106,606,212)
  center(x,y*.5-48,d.status if d.end else "暫停",28,GOLD)
  if d.end:center(x,y*.5+26,"R　再玩　　 Enter　返城市")
  else:
   button(x-262,y*.5+5,245,56,"Esc　繼續",-1)
   button(x+16,y*.5+5,245,56,"Q　返回城市",-3)
func _draw():
 if not g or not g.trial:return
 start=(size-Vector2(1440,810))*.5
 chart.visible=false
 if g.panel=="settings":settings();return
 if g.author and not g.hidden and g.panel=="":
  rect(size.x*.5-161,10,322,35)
  center(size.x*.5,34,"TEST MODE　全圖解鎖　不儲存",16,GOLD)
 if g.panel in ["map","book"]:menu();return
 if g.hidden and g.panel=="" and (g.trial.mode<0 or not g.trial.d.end):return
 if g.trial.mode>=0:event();return
 var w=size.x
 var h=size.y
 var a=g.atlas
 var st=g.street
 var zone="恒河河壇" if g.east else a.PLACES.get(a.nearest(g.p),("BKC 北區" if g.p.y<0 else "達拉維"))
 rect(30,h-253,249,223)
 word(44,h-225,zone,18)
 word(206,h-225,"M  地圖",15,BLUE)
 show_map(false,38,h-216)
 rect(w-259,28,229,56)
 plates(w-232,56,st.plates)
 word(w-114,64,"₹ ∞",25,BLUE)
 rect(w-238,h-157,208,127)
 for j in 4:
  word(w-224,h-130+j*27,["生命","耐力","飢餓","理智"][j],15)
  meter(w-172,h-141+j*27,126,g.vitals[j],[RED,BLUE,GOLD,Color("a9a2fe")][j])
 if st.driver:
  rect(w-238,h-210,208,49)
  word(w-223,h-178,"%s   %d km/h"%[st.NAMES[st.driver.i],abs(st.speed)*3.6],20)
 if st.plates:
  rect(w-259,89,229,37)
  word(w-245,114,"追捕  %.0f 秒　Y  交款"%maxf(0.,st.heat),17,RED)
 var hint="J　行程　　M　地圖　　K　截車　　L　季候雨"
 var near=g.near_activity()
 if g.doctor_near():hint="E　Sion 診站　₹350"
 elif near>=0:hint="E　"+g.title(near)
 elif not g.east and not st.driver and st.close_car():hint="F　上車　　 J　行程　　 M　地圖"
 if st.ride:hint="K　落車 / 取消截車"
 elif g.craft:hint="W / S　加減速　　A / D　轉向　　F　落水"
 elif not st.driver and g.near_boat():hint="F　上船"
 elif g.afloat:
  hint="踩水中　WASD 游泳　Shift 加速" if g.water_blend<.2 else "自由游泳　放開方向掣踩水"
  if g.dizzy>.22:hint="污染水域　盡快上岸"
 elif g.immersed:hint="涉水　進入深水自動游泳"
 elif st.driver:hint="F 落車　 C 鏡頭　 U 改裝　 空白鍵 響號　 "+OS.get_keycode_string(int(g.data.get("handbrake",KEY_CTRL)))+" 手煞"
 if not st.favour.is_empty():
  rect(30,28,419,89)
  word(50,62,("送返委託人" if st.favour.collected else st.favour.title)+"　%d m"%g.p.distance_to(st.favour.to),21,GOLD)
  word(50,95,"剩 %.0f 秒　I 交收　Delete 放棄"%st.favour.remaining,17)
 elif g.job<0 and st.nearby_person():hint="I　同路人互動　　 "+hint
 if st.favour.is_empty() and st.workshop()>=0:hint="I　維修車身　₹480" if st.driver else "I　工場飲茶休息　₹25"
 if g.stage==1 and g.job in [1,3,4,6] and not g.detour and not g.declined:hint=g.option_text()
 if g.story.remaining>0.:
  var left=w*.5
  rect(left-345,h-139,690,44,Color("111c29ec"))
  center(left,h-110,g.story.line,17,GOLD)
 if g.msg>0:hint=g.message
 rect(w*.5-307,h-84,614,50)
 center(w*.5,h-51,hint,19)
 if g.job>=0 or g.objective>=0:
  var id=g.job+6 if g.job>=0 else g.objective
  rect(30,28,419,89)
  word(50,62,g.title(id)+"　%d m"%g.p.distance_to(g.target()),21,GOLD)
  var sub="跟住金色路線，到埗按 E"
  if g.job>=0:
   sub="%d / %d　　 %.0f 秒"%[g.stage+1,g.itinerary.size(),g.timer]
   if g.job==0:sub+="　咖哩 %d%%"%g.soup
   if g.job==5:sub+="　舒適度 %d%%"%g.comfort
   if g.job==1:
    sub+="　入格按空白鍵"
    rect(30,117,419,29)
    rect(162,126,155,10,GOLD)
    draw_circle(Vector2(30+419*fposmod(g.timer+.5,1.),131),7,PAPER)
   if g.job==2 and g.stage==3:sub+="　Y 導演　X 製片"
  word(50,95,sub,17)

func settings():
 var x=size.x*.5-504
 var y=size.y*.5-324
 rect(0,0,size.x,size.y,Color("09151ed1"))
 rect(x,y,1008,648)
 rect(x,y,1008,5,GOLD)
 word(x+41,y+64,"設定",32)
 button(x+813,y+26,150,50,"Esc　返回",-1)
 word(x+42,y+122,"顯示及聲音",19,MUTED)
 button(x+42,y+142,444,50,"F11　切換全螢幕",-9)
 button(x+503,y+142,455,50,"V　聲音　"+("關" if g.music.mute else "開"),-10)
 word(x+42,y+251,"作者測試",20,GOLD)
 button(x+42,y+272,444,57,"TEST MODE　　 "+("ON   /   關閉測試" if g.author else "OFF   /   開啟測試"),-8,BLUE if g.author else PAPER)
 word(x+504,y+296,"兩區大地圖、小地圖即時除霧",17)
 word(x+504,y+323,"測試期間不儲存進度，關閉會還原探索紀錄",17,MUTED)
 if g.author:
  for i in g.Wardrobe.LABELS.size():
   button(x+42+i%3*310,y+348+floori(i/3.)*47,295,41,g.Wardrobe.LABELS[i],40+i,BLUE)
  button(x+42,y+544,295,48,"切換日夜",-11)
  if not g.east:button(x+352,y+544,295,48,"切換通緝　%d / 3"%g.street.plates,-12,RED)
  button(x+662,y+544,295,48,"回復四項數值",-13)
 else:
  word(x+42,y+411,"開啟後可快速前往 12 個地點、切換日夜及通緝，或回復身體狀態。",20,MUTED)
  word(x+42,y+454,"測試期間按 J 返回設定。重新啟動會自動關閉測試。",18,MUTED)

  button(x+42,y+481,395,53,"按新掣，Esc 取消" if g.binding_brake else "手煞車　"+OS.get_keycode_string(int(g.data.get("handbrake",KEY_CTRL)))+"　按此更改",-14,BLUE)
  word(x+460,y+517,"Ctrl　Alt　Shift　，　。　/　；",17,MUTED)
  word(x+42,y+584,"手掣　左桿轉向　RT 加速　LT 煞車　B 手煞　Y 上落車　按左桿響號　按右桿轉鏡",17)
