extends RefCounted
const Fleet=preload("fleet.gd")
const Motion=preload("motion.gd")
const NAMES=["train","food","swim","jet","dance","rush"]
const DISHES=["香脆水球","炸薯餃","青醬薄餅","香辣薯堡","奶油咖哩","鷹嘴豆餅","香料燴飯","玫瑰奶球"]
const HELP=["A / D　換邊或上車頂　　 空白鍵　跳低欄","空白鍵　綠區食一啖　　 W　飲乳酪降溫","A / D　交替划水　　← →　轉向避紅區　　藍色浮標補水","W　加速　　A / D　轉向　　S　減速　　過八道門","方向鍵 / WASD　順序輸入　　第 5 拍按空白　　[ ]　校準","W / S　加減速　　A / D　轉向　　空白鍵　聲波喇叭"]
var g
var root
var mode=-1
var scene
var hero
var rival
var ring
var pieces=[]
var objects=[]
var waves=[]
var crowd=[]
var d={}
var beat=0.
var phrase=0
var keys=[]
var typed=[]
var judged=false
var combo=0
var dialogue=""
var world_p
var previous
var dance_time=0.
var clock=0.
var pts=0
var other=0
var wins=0
var losses=0
var saved_combo=0

func _init(game):g=game

func add(k):
 return g.a.make(root,k)

func start(id):
 mode=id
 previous=g.night
 world_p=g.p
 g.city.visible=false
 g.river.visible=false
 g.player.visible=false
 g.aim.visible=false
 g.music.motor(false)
 root=Node3D.new()
 g.add_child(root)
 d={"x":0.,"time":0.,"v":0.,"dist":0.,"jump":0.,"lane":-1,"life":100.,"stamina":100.,"load":0.,"delay":0.,"bar":.5,"sign":0.,"status":"","score":0,"n":0,"side":1,"last":-2.,"hit":0.,"horn":0.,"plates":0,"end":false,"won":false}
 d.turn=0.
 d.streak=0
 d.stroke=0.
 g.change_time(mode==4)
 if mode!=4:
  for lamp in g.lamps:lamp.visible=false
 hero=add("man0") if mode!=5 else add("auto")
 if mode==5:d.rider=Fleet.occupant(g.a,hero,0,0)
 for ripple in g.wake:ripple.visible=false
 match mode:
  0:
   scene=add("coach")
   Fleet.occupant(g.a,scene,7,10)
   for i in 7:pieces.append(add("tracks"+str(i)))
   d.x=-1.
   for i in 23:
    var safe=0 if i==0 else randi_range(-1,1)
    for lane in [-1,0,1]:
     if lane==safe:continue
     var h=.58 if i%3==1 else 1.9
     var ob=Node3D.new()
     root.add_child(ob)
     var w=1.24 if lane else 1.88
     g.a.box(ob,Vector3(0,h*.5,0),Vector3(w,h,.16),"702b2c")
     for k in 4:g.a.box(ob,Vector3((k-1.5)*w*.25,h*.5,.1),Vector3(.166,h*.89,.05),"ff6431",.64).rotation.z=-.36
     ob.position=Vector3(lane*1.926,1.02 if lane else 3.48,0)
     objects.append({"x":lane,"z":32+i*20,"ob":ob,"low":h<1,"done":false})
  1:
   add("snack")
   hero.position=Vector3(.26,0,-1.17)
   hero.rotation.y=PI
   hero.visible=true
   hero.position.x=-.495
   rival=add("man9")
   rival.position.x=.49
   rival.rotation.y=PI
   rival.position=Vector3(.49,0,-1.17)
   ring=g.a.ring(root,Vector3.ZERO,.246,"ffb53e")
  2,3:
   for i in 8:pieces.append(add("ghat"+str(i)))
   add("palace")
   var water=MeshInstance3D.new()
   water.mesh=g.a.unit("surface")
   water.scale=Vector3(144,1,265)
   water.position.z=-78.
   water.material_override=g.a.mat("ganges" if mode==2 else "water")
   root.add_child(water)
   if mode==2:rival=add("man3")
   if mode==3:
    scene=add("jet")
    Fleet.sit(hero,5,0.)
   for i in (16 if mode==2 else 10):
    var ob=Node3D.new()
    root.add_child(ob)
    var n=i>>1
    var x=sin(n*2.48)*2.56
    var water_drop=i%2==1
    var z=10+n*11+3*(i%2)
    if mode==3:
     z=28+i*30
     x=sin(i*1.62)*3.4
     for side in [-1,1]:
      g.a.box(ob,Vector3(side*2.27,1.21,0),Vector3(.42,2.56,.4),"fa5728" if side>0 else "26c098")
      g.a.box(ob,Vector3(side*2.27,1.84,0),Vector3(.45,.32,.44),"fff3c9",.45)
    elif water_drop:
     x=-1.8 if x>0 else 2.
     g.a.box(ob,Vector3(0,.38,0),Vector3(.47,.82,.47),"228ff5",.77)
    else:
     g.a.shape(ob,g.a.unit("pole"),Vector3.ZERO,"b22b25").scale=Vector3(1.65,.056,1.65)
    objects.append({"ob":ob,"z":z,"x":x,"water":water_drop,"done":false})
  4:
   g.city.visible=true
   g.p=g.atlas.point("kala")
   g.place_lights()
   for ob in g.street.market:ob.visible=false
   for car in g.street.cars+g.street.cattle+g.street.people:
    if car.p.distance_to(g.p)<7:car.ob.visible=false
   rival=add("man5")
   for pair in g.street.local_cast:pair[0].visible=false
   for i in g.Wardrobe.KALA.size():
    var q=g.p+Vector2(-cos(i*.57),-sin(i*.57))*3.02
    var m=add("man"+str(g.Wardrobe.KALA[i]))
    m.position=g.a.at(q)
    m.rotation.y=g.angle(q.direction_to(g.p))
    crowd.append(m)
   for i in [-1,1]:
    var l=OmniLight3D.new()
    l.light_color=Color("ff9c52" if i>0 else "60baff")
    l.position=g.a.at(g.p+Vector2(2*i,1.6),2.)
    l.omni_range=6.
    l.light_energy=4.2
    root.add_child(l)
   wins=0
   losses=0
   combo=0
   saved_combo=0
   reset_round()
   g.music.tune(true)
   clock=0.
   beat=0.
  5:
   d.v=10.
   for i in 7:
    var strip=Node3D.new()
    root.add_child(strip)
    g.a.box(strip,Vector3(0,-.12,0),Vector3(21,.23,22.01),"55524c")
    for s in [-1,1]:
     for j in [-8,-3,2,7]:g.a.box(strip,Vector3(s*2.4,.005,j),Vector3(.124,.009,2.53),"d4ceaf")
     g.a.box(strip,Vector3(s*7.5,.1,0),Vector3(.39,.32,22.),"bbaf91")
    var block=add("tracks"+str(i))
    block.reparent(strip)
    block.position.y=-.293
    pieces.append(strip)
   for i in 3:waves.append(g.a.ring(root,Vector3.ZERO,1.,"ffc35e"))
   for i in 10:
    var k=["cow","man2","bike","truck","man4","bike","truck","cow","man20","bike"][i]
    var item={"ob":add(k),"kind":k,"z":0.,"x":0.,"v":0.,"duck":0.,"pass":false}
    if k in ["bike","truck"]:Fleet.occupant(g.a,item.ob,3 if k=="bike" else 2)
    objects.append(item)
    spawn(item,18+i*15)
 tick(0.)

func spawn(o,z):
 o.z=z
 o.x=randf_range(-5.8,5.8)
 o.pass=false
 o.duck=0.
 o.v=randf_range(1.9,4.5) if o.kind=="truck" else (randf_range(4.,8.) if o.kind=="bike" else 0.)
 o.dx=randf_range(1.,3.)*[-1.,1.].pick_random() if o.kind!="truck" else 0.
 o.stop=randf_range(1.,3.1)

func leave(retrying=false):
 var train=g.job==2 and mode==0
 var win=d.won
 if mode==4:
  for ob in g.street.market:ob.visible=true
  for pair in g.street.local_cast:pair[0].visible=true
  for c in g.street.cars+g.street.cattle+g.street.people:
   if not c.get("dead",false):c.ob.visible=true
  g.music.tune()
 mode=-1
 root.queue_free()
 pieces.clear()
 waves.clear()
 objects.clear()
 crowd.clear()
 g.p=world_p
 g.city.visible=not g.east
 g.river.visible=g.east
 g.player.visible=true
 g.music.motor(g.street.driver!=null)
 g.change_time(previous)
 g.update_city()
 g.follow(0)
 if train and not retrying:
  if win:g.advance()
  else:g.end_task(false,"列車挑戰失敗")

func flash(text):
 d.status=text
 d.sign=1.18

func finish(won,why):
 if d.end:return
 d.end=true
 d.won=won
 flash(why)
 if mode==4:
  g.data.combo=maxi(saved_combo,g.data.combo)
  g.data.best.dance=maxi(d.score,g.data.best.get("dance",0))
 if mode==5:
  g.data.record=maxf(d.time,g.data.record)
  g.data.score=maxi(g.data.score,d.score)
 elif won:
  g.data.events|=1<<mode
  if mode!=4:g.data.best[NAMES[mode]]=minf(d.time,g.data.best.get(NAMES[mode],999.))
 if won:g.music.fx("chime")
 g.pay(0)

func reset_round():
 pts=0
 other=0
 phrase=0
 new_phrase()

func new_phrase():
 keys.clear()
 typed.clear()
 dialogue=""
 judged=false
 for k in 3+wins+losses:keys.append(randi_range(0,3))

func judge(diff):
 if judged:return
 judged=true
 if typed!=keys or absf(diff)>.385:
  combo=0
  dialogue="MISS"
  return
 var perfect=absf(diff)<=.16
 combo+=1
 saved_combo=maxi(saved_combo,combo)
 var score=100 if perfect else 65
 pts+=score
 d.score+=score
 dialogue="PERFECT" if perfect else "GOOD"
 if combo>=2 and perfect:g.music.fx("clap")

func next_phrase():
 other+=75
 phrase+=1
 if phrase>=4 and pts!=other:
  if pts>other:wins+=1
  else:losses+=1
  if wins==2 or losses==2:
   finish(wins==2,"舞王誕生" if wins==2 else "對手勝出")
   return
  reset_round()
 else:new_phrase()

func press(k):
 if d.end:
  if k in [KEY_ENTER,KEY_SPACE,KEY_Q]:leave()
  elif k==KEY_R:
   var id=mode
   leave(true)
   start(id)
  return
 if k==KEY_Q:leave();return
 match mode:
  0:
   if k in [KEY_A,KEY_LEFT]:d.lane=maxi(-1,d.lane-1)
   if k in [KEY_D,KEY_RIGHT]:d.lane=mini(1,d.lane+1)
   if k==KEY_SPACE and d.jump<=0 and d.stamina>=13:
    d.jump=.74
    d.stamina-=13
  1:
   if d.delay>0:return
   if k==KEY_W:
    d.streak=0
    g.pay(35)
    d.load=maxf(0,d.load-32)
    d.life=minf(100,d.life+6)
    d.delay=1.58
    flash("凍乳酪　− ₹35")
   if k==KEY_SPACE:
    var ok=absf(d.bar-.5)<.153
    g.pay(25+d.n*4)
    var spice=[8,14,7,20,13,11,17,9][d.n]
    d.load+=spice if ok else 24+spice
    g.vitals[2]=maxf(0.,g.vitals[2]-spice*.52)
    if not ok:g.vitals[0]=maxf(1.,g.vitals[0]-3.)
    d.life=minf(100,d.life+(6 if ok else -22))
    d.n+=1
    d.delay=.71
    d.streak=d.streak+1 if ok else 0
    d.score+=125 if ok else 25
    if d.streak>=3:
     d.load=maxf(0.,d.load-9.)
     flash("連續 %d 口啱拍　腸胃 −9"%d.streak)
    else:flash("好味道！" if ok else "太急　腸胃 +%d"%(24+spice))
    if d.load>=100 or d.life<=0:finish(false,"腸胃超出負荷")
    elif d.n==8:finish(true,"八款小食完成")
  2:
   var hand=-1 if k==KEY_A else (1 if k==KEY_D else 0)
   var delta=d.time-d.last
   if hand and delta>=.14 and d.side!=hand:
    d.side=hand
    d.v=minf(3.9,d.v+.95+(.37 if delta>.28 and delta<.64 else 0.))
    d.last=d.time
    d.stamina-=4.2 if delta<.28 else 1.35
  4:
   if k in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
    g.data.offset=clampi(g.data.offset+(10 if k==KEY_BRACKETRIGHT else -10),-250,250)
    g.pay(0)
   for i in 4:
    if k in [[KEY_LEFT,KEY_A],[KEY_UP,KEY_W],[KEY_RIGHT,KEY_D],[KEY_DOWN,KEY_S]][i] and beat<4.31 and not judged:typed.append(i)
   if k==KEY_SPACE:judge(beat-4.)
  5:
   if k==KEY_SPACE:
    g.music.fx("horn")
    d.horn=.72
    for o in objects:
     if o.kind not in ["cow","truck"] and o.z>0 and o.z<20 and absf(o.x-d.x)<3.2:o.duck=1.25

func tick(dt):
 if d.end:return
 d.time+=dt
 d.sign-=dt
 d.delay-=dt
 d.hit-=dt
 var axis=g.input_axis()
 match mode:
  0:
   if int(d.time*2.7)!=int((d.time-dt)*2.7):g.music.fx("clatter")
   Fleet.wheels(scene,1,d.dist/.38,0.)
   d.v=13.+d.dist*.013+1.75*sin(d.time*.71)
   if d.stamina<=0:finish(false,"耐力耗盡　上車頂回氣")
   d.dist+=dt*d.v
   d.x=move_toward(d.x,d.lane,dt*4.1)
   d.jump=maxf(0,d.jump-dt)
   d.stamina=clampf(d.stamina+dt*(11 if absf(d.x)<.3 else -1.6),0,100)
   for i in pieces.size():pieces[i].position.z=12-fposmod(i*18-d.dist,126)
   for o in objects:
    o.ob.position.z=d.dist-o.z
    if not o.done and o.z<=d.dist:
     o.done=true
     if absf(d.x-o.x)<.47 and not (o.low and d.jump>.07 and d.jump<.66):finish(false,"撞到路障")
   var roof=1.-abs(d.x)
   hero.position=Vector3(d.x*1.926,1.03+2.44*roof+sin(d.jump*PI/.74)*1.23,0)
   hero.rotation.y=d.x*PI*.5
   if d.jump>0.:Motion.pose(hero,d.time,1.,"jump",clampf(1.-d.jump/.74,0.,.999))
   else:Motion.pose(hero,d.time,1.3,"hang" if roof<.5 else "walk",d.time*10)
   var nearest=INF
   var danger=0
   var low_gate=false
   for gate in objects:
    if gate.done:continue
    var gap=gate.z-d.dist
    if gap>nearest:continue
    if gap<nearest:
     nearest=gap
     danger=0
    danger|=1<<(gate.x+1)
    low_gate=gate.low
   d.advice=""
   if nearest<d.v*1.43:
    var open_lane=["左邊","車頂","右邊"][[6,5,3].find(danger)]
    d.advice="前面低欄　跳起或轉去"+open_lane if low_gate else "安全位置　"+open_lane
   g.cam.look_at_from_position(Vector3(d.x*2.78,6.17,6.2),Vector3(d.x,3.37,-3.22))
   if d.dist>=500:finish(true,"列車抵站")
  1:
   var swing=(2.65+.117*d.n)
   d.bar=.5+.49*sin(d.time*swing+.16*sin(d.time*3.))
   d.load=maxf(0,d.load-dt*1.31)
   d.life-=dt*maxf(0,d.load-62)*.12
   Motion.pose(rival,d.time,0.,"serve")
   Motion.pose(hero,d.time,0.,"eat" if d.delay>0 else "idle",clampf(1.-d.delay/.71,0,.999))
   ring.position=Vector3((d.n%4-1.5)*.582,1.19,.307 if d.n<4 else -.291)
   g.cam.look_at_from_position(Vector3(.12,2.21,2.33),Vector3(0,1.27,-.38))
   if d.time>40 or d.life<=0:finish(false,"未能完成試食")
  2,3:
   var swim=mode==2
   if swim:
    d.v=move_toward(d.v,0,dt*1.71)
    d.stamina=minf(100,d.stamina+dt*1.5)
    var steer=int(g.key(KEY_RIGHT))-int(g.key(KEY_LEFT))
    var device=g.pad()
    var analog=Input.get_joy_axis(device,JOY_AXIS_LEFT_X) if device>=0 else 0.
    d.turn=(analog if steer==0 and absf(analog)>.18 else steer)*(1 if d.hit<0 else -.72)
    d.x+=dt*3.6*d.turn
   else:
    d.v=move_toward(d.v,7.-axis.y*(9. if axis.y<0 else 7.),dt*8.4)
    d.turn=lerpf(d.turn,float(axis.x),1.-exp(-dt*5.6))
    d.x+=d.turn*dt*(1.8+.405*d.v)
   d.x=clampf(d.x,-9,9)
   if swim:
    d.x+=dt*.42*sin(.26*d.dist+.4)
    if d.hit>0:g.vitals[3]=maxf(0.,g.vitals[3]-dt*1.81)
   else:d.x+=dt*.052*d.v*sin(d.time*1.4)
   d.dist+=dt*d.v
   for i in pieces.size():pieces[i].position.z=18-fposmod(i*20-d.dist,160)
   for o in objects:
    o.ob.position=Vector3(o.x,0,d.dist-o.z)
    if o.done or d.dist<o.z:continue
    o.done=true
    if not swim:
     if absf(d.x-o.x)<2.19:
      d.n+=1
      g.music.fx("chime")
     else:flash("漏門")
    elif o.water and absf(o.x-d.x)<1.15:
     d.stamina=minf(100,d.stamina+31)
     flash("補水")
    elif not o.water and absf(o.x-d.x)<1.65:
     d.life-=17
     d.stamina-=20
     d.hit=1.6
     flash("暈眩　方向倒轉")
   hero.position=Vector3(d.x,.047+.05*sin(d.time*5),0)
   if swim:
    var before=d.stroke
    d.stroke+=dt*(.48+d.v*.23)
    if int(2.*d.stroke)!=int(2.*before) and d.v>.7:g.music.fx("wash")
    var effort=smoothstep(.1,1.48,d.v)
    hero.get_meta("rig").swim_turn=d.turn*.56
    Motion.pose(hero,d.time,effort,"swim",d.stroke)
    hero.position-=hero.get_meta("rig").body.transform*Vector3(0.,lerpf(1.37,1.15,effort),0.)
    rival.position=Vector3(5.,.02,clampf(d.dist-d.time*2.62,-18.,6.))
    Motion.pose(rival,d.time,1.,"swim",d.time*1.03)
    rival.position-=rival.get_meta("rig").body.transform*Vector3(0.,1.15,0.)
   else:
    scene.position=hero.position
    scene.rotation.z=-d.turn*.26
    scene.rotation.y=-d.turn*.18
    scene.rotation.x=.035*sin(d.time*5.4)
    hero.position=scene.to_global(Fleet.anchor(hero,5))
    hero.rotation=scene.rotation
    Fleet.sit(hero,5,d.time,d.turn*.38)
    for j in g.wake.size():
     var u=fposmod(d.time*2.+j*.25,1.)
     var r=g.wake[j]
     r.visible=d.v>1.
     r.position=Vector3(d.x,.04,1.+u*3.8)
     r.scale=Vector3(1.+u,.09,1.+u)
     r.material_override.albedo_color=Color(.91,.94,.93,.71*(1.-u))
   g.cam.look_at_from_position(Vector3(d.x*.85,3.6,5.3),Vector3(d.x,.34,-4.6))
   if d.life<=0 or d.stamina<=0:finish(false,"脫水退賽")
   if d.time>(65 if swim else 40):finish(false,"超時")
   if swim and d.dist>=100:finish(true,("第 1 名" if d.time<=100./2.62 else "第 2 名")+"　%.1f 秒"%d.time)
   elif not swim and d.dist>=320:finish(d.n>=8,"衝線　%.1f 秒"%d.time)
  4:
   var transport=g.music.radio
   var t=transport.get_playback_position()+AudioServer.get_time_since_last_mix()-AudioServer.get_output_latency()
   dance_time=t if transport.playing and not g.in_test else d.time
   var next=fposmod((dance_time-g.data.offset*.001)*2.,8.)
   if d.time<.31 and next>6:next=0.
   if beat>6.5 and next<1.5:next_phrase()
   beat=next
   if beat>4.39 and not judged:judge(1.)
   for i in 2:
    var m=hero if i==0 else rival
    var active=(i==0 and beat>=4) or (i==1 and beat<4)
    m.position=g.a.at(g.p+Vector2(-.95 if i==0 else .95,0))
    m.rotation.y=PI+(.31 if i==0 else -.31)
    var move="dance" if active else ("cheer" if combo>2 else "idle")
    if active and ((i==0 and combo>=2) or (i==1 and phrase%2==1)):move="dance_break"
    Motion.pose(m,beat*.5 if move=="dance_break" else beat,0.,move)
    if active:
     var accent=sin(beat*PI*2.)
     m.position.y+=maxf(0.,accent)*.044
     m.rotation.y+=.074*accent+(.14 if i==0 else -.14)*sin(beat*PI)
   for i in crowd.size():Motion.pose(crowd[i],beat+i*.07,0.,"dance" if phrase>=3 or combo>1 else "walk")
   g.cam.look_at_from_position(g.a.at(g.p+Vector2(.36*sin(d.time),4.55),1.38),g.a.at(g.p,1.02))
  5:
   d.v=move_toward(d.v,14.-axis.y*(11. if axis.y<0 else 7.),dt*(10. if axis.y>0 else 7.))
   d.turn=move_toward(d.turn,axis.x,dt*6.7)
   d.x=clampf(d.x+d.turn*dt*7.76,-6.39,6.39)
   d.dist+=d.v*dt
   d.horn-=dt
   for i in pieces.size():pieces[i].position.z=12-fposmod(i*22-d.dist,154)
   for o in objects:
    o.z-=dt*maxf(2.,d.v-o.v)
    o.duck-=dt
    o.stop-=dt
    if o.kind=="cow" and o.stop<0:o.dx=0.
    var lateral=o.dx if o.duck<=0 else 6.*sign(o.x-d.x+.001)
    var previous_x=o.x
    o.x+=dt*lateral
    if absf(o.x)>6.46:
     o.x=clampf(o.x,-6.45,6.45)
     o.dx*=-1
    o.ob.position=Vector3(o.x,0,-o.z)
    if o.kind in ["bike","truck"]:Fleet.wheels(o.ob,3 if o.kind=="bike" else 2,d.time*o.v*3.,o.dx*.064)
    if o.kind.begins_with("man"):
     var sprint=o.duck>0.
     o.phase=o.get("phase",0.)+TAU*absf(o.x-previous_x)/(2.94 if sprint else 1.32)
     Motion.pose(o.ob,d.time,2. if sprint else 1.,"walk",o.phase)
     o.ob.rotation.y=-sign(lateral)*PI*.5
    var gap=absf(o.x-d.x)
    var hit=2.05 if o.kind=="truck" else (1.53 if o.kind=="cow" else 1.04)
    if not o.pass and o.z<1.64 and gap<hit:
     o.pass=true
     if d.hit<=0:
      d.hit=.66
      if o.kind=="cow":d.plates+=1
      else:d.life-=36
      g.music.fx("crash")
      flash("撞到牛　通緝 +1" if o.kind=="cow" else "車身損傷")
    if not o.pass and o.z<0:
     o.pass=true
     if gap<hit+1.23:
      d.score+=125
      flash("擦身 +125")
    if o.z< -9:spawn(o,randf_range(118,151))
   for i in 3:
    var s=.72-d.horn-i*.106
    waves[i].visible=d.horn>0 and s>0
    if waves[i].visible:
     waves[i].position=Vector3(d.x,1.24,-2.-s*13.)
     waves[i].scale=Vector3.ONE*(.67+s*2.8)
     waves[i].rotation.x=1.51
   Fleet.sit(d.rider,0,d.time,d.turn*.31)
   Fleet.wheels(hero,0,d.dist/.249,d.turn*.31)
   hero.position.x=d.x
   hero.rotation.z=-d.turn*(.05+.003*d.v)
   hero.rotation.y=-d.turn*.136
   g.cam.look_at_from_position(Vector3(d.x*.84,4.2,6.3),Vector3(d.x,.65,-6))
   if d.life<=0 or d.plates>=3:finish(false,"突圍結束")
   if d.time>=60 and d.score>=500:finish(true,"三枚獎章達成")
   if not d.end and (int(d.time)>g.data.record or d.score>g.data.score):
    g.data.record=maxf(g.data.record,int(d.time))
    g.data.score=maxi(g.data.score,d.score)
    g.pay(0)
