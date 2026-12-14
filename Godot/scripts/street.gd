extends RefCounted
const Wardrobe=preload("wardrobe.gd")
const Motion=preload("motion.gd")
const FLEET=["auto","taxi","truck","bike","cycle"]
const NAMES=["嘟嘟車","的士","彩繪貨車","電單車","人力三輪"]
const MODS=["闊輪距","隔音玻璃","氣壓懸掛","側箱","短齒比"]
const SIZE=[.78,.99,1.22,.43,.62]
const TOP=[22.,31.,19.,35.,13.]
var g
var cars=[]
var people=[]
var local_cast=[]
var cops=[]
var cattle=[]
var market=[]
var driver
var speed=0.
var lean=0.
var horn=0.
var plates=0
var heat=0.
var arrest=0.
var caught=0
var siren=0.
var injuries=0
var deaths=0
var waves=[]
var crates=[]
var collision=0.
var seated=0.
var origin=Vector2.ZERO
var flee=0.
var passing=0
var stall=0.
var last_deal=false

func _init(game):
 g=game
 for role in Wardrobe.LOCALS:
  var actor=g.a.make(g.city,"man"+str(role[0]))
  actor.position=g.a.at(g.atlas.point(role[1])+Vector2(role[2],role[3]))
  actor.rotation.y=(-PI*.5 if role[0]==5 else PI*.5) if role[0] in [5,8] else PI
  local_cast.append([actor,role[4]])
 for patrol in [[23,"post"],[27,"station"]]:
  var point=g.atlas.point(patrol[1])
  walker(point+Vector2(3.7,-3.2),point+Vector2(3.7,3.2),patrol[0])
 var clinic=g.a.at(g.atlas.point("sion")+Vector2(4.83,-1.63))
 g.a.box(g.city,clinic+Vector3(0,1.1,0),Vector3(.066,2.2,.066),"2f4a50")
 g.a.box(g.city,clinic+Vector3(0,2.25,0),Vector3(1.66,.42,.07),"1b574f")
 var sign=Label3D.new()
 sign.text="SION   •   CLINIC"
 sign.font_size=48
 sign.pixel_size=.0036
 sign.position=clinic+Vector3(0,2.25,.085)
 sign.double_sided=true
 sign.modulate=Color("f0efdd")
 sign.outline_size=0
 g.city.add_child(sign)
 for cart in g.carts:
  var actor=g.a.make(g.city,"man9")
  actor.position=cart.position+cart.basis.z*.87
  actor.rotation.y=cart.rotation.y
  local_cast.append([actor,"serve"])
 for i in 47:
  var e=g.a.plan.roads.pick_random()
  car(i%5,Vector2(e.x,e.z).lerp(Vector2(e.u,e.v),randf_range(.1,.86)),e.b)
 car(0,Vector2(-.31,66.64))
 car(1,Vector2(3.2,51.6),"gate")
 car(3,Vector2(-1.2,47.3),"post")
 for i in 90:
  var e=g.a.plan.roads.pick_random()
  var s=Vector2(e.x,e.z)
  var t=Vector2(e.u,e.v)
  var side=Vector2(e.dz,-e.dx)*(e.width*.5-.36)*[-1,1].pick_random()
  var cross=i%4==0
  var mid=s.lerp(t,randf_range(.14,.85))
  walker(mid-side if cross else s+side,mid+side if cross else t+side)
 for j in 8:walker(Vector2(-5.4,58-j*4),Vector2(5.4,58-j*4))
 for i in Wardrobe.KALA.size():
  var ob=g.a.make(g.city,"man"+str(Wardrobe.KALA[i]))
  var theta=i*.99+.73
  var v=g.atlas.point("kala")+Vector2(cos(theta),-sin(theta))*3.4
  ob.position=g.a.at(v)
  ob.rotation.y=PI*.5-theta
  market.append(ob)
 for k in ["gate","post","d","film","park","mill","tea","kor"]:
  var ob=g.a.make(g.city,"cow")
  var q=g.atlas.point(k)
  ob.position=g.a.at(q)
  cattle.append({"home":q,"p":q,"ob":ob,"timer":randf()*22,"hit":0.})
 for i in 3:waves.append(g.a.ring(g.city,Vector3.ZERO,1.,"ffbf57"))
 for w in waves:w.visible=false

func walker(s,t,assignment=-1):
 var roles=Wardrobe.roles(g.atlas.nearest((s+t)*.5))
 var role=roles.pick_random() if assignment<0 else assignment
 var ob=g.a.make(g.city,"man"+str(role))
 var q=s.lerp(t,randf())
 ob.position=g.a.at(q)
 people.append({"s":s,"t":t,"p":q,"ob":ob,"speed":(2.8 if role==3 else randf_range(.85,1.54)),"phase":randf()*6,"down":0.,"run":0.,"away":Vector2.ZERO,"dead":false,"pause":0.})

func car(i,q,target=""):
 var ob=g.a.make(g.city,FLEET[i])
 var d={"i":i,"ob":ob,"p":q,"target":target,"prev":"","speed":0.,"yaw":0.,"health":100.,"duck":0.,"wait":0.,"limit":TOP[i]*randf_range(.31,.63),"side":0.}
 ob.position=g.a.at(q)
 cars.append(d)
 return d

func close_car():
 var best=null
 var distance=3.6
 for d in cars:
  var r=d.p.distance_to(g.p)
  if r<distance and d.speed<6:
   best=d
   distance=r
 return best

func board(d):
 if d==null:
  g.note("行近停低或慢駛嘅車，再按 F")
  return
 if d.target!="":wanted(1)
 d.target=""
 origin=g.p
 seated=.37
 driver=d
 g.p=d.p
 g.yaw=d.yaw
 speed=d.speed
 lean=0.
 g.jump=0.
 g.note(NAMES[d.i]+"　W 加速　S 煞車／倒後　H 響號　U 改裝")
 g.music.motor(true)

func garage(i):
 if driver:
  driver.ob.queue_free()
  cars.erase(driver)
 var q=g.p
 if g.atlas.solid(q,SIZE[i]):q=g.atlas.point(g.atlas.nearest(q))
 var d=car(i,q)
 d.yaw=g.yaw
 board(d)

func leave():
 if not driver:return
 if abs(speed)>4:
  g.note("減速到 14 km/h 以下再落車")
  return
 for a in [PI*.5,-PI*.5,PI,0.]:
  var v=g.p+g.forward(g.yaw+a)*(SIZE[driver.i]+.67 if abs(a)<2 and a!=0. else 3.14)
  if g.atlas.solid(v):continue
  g.p=v
  driver.speed=0.
  driver.ob.rotation=Vector3(0,g.yaw,0)
  driver=null
  speed=0.
  g.player.visible=true
  g.music.motor(false)
  break

func mod_car():
 if not driver:return
 var k=FLEET[driver.i]
 g.data.mods[k]=not upgraded()
 g.pay(1800 if upgraded() else 0)
 g.note(MODS[driver.i]+("　已安裝　−₹1,800" if upgraded() else "　已卸下"))
 driver.ob.scale.x=1.078 if upgraded() else 1.

func upgraded():return driver!=null and bool(g.data.mods.get(FLEET[driver.i],false))

func wanted(amount):
 plates=mini(3,plates+amount)
 heat=14.+plates*7
 g.music.fx("alert")
 g.note("通緝升至 %d 碟咖哩飯　　逃離追捕或停車按 Y"%plates)

func clear_heat():
 plates=0
 heat=0.
 arrest=0.
 for d in cops:d.ob.queue_free()
 cops.clear()

func settle():
 if not plates:return
 if abs(speed)>1.:g.note("停低先可以交罰款");return
 var pay=plates*(700 if plates==1 else 1450)
 if plates>1:g.data.deal=true
 g.pay(pay)
 g.note(("交罰款" if plates==1 else "私下交易")+"　−₹%d"%pay)
 clear_heat()

func sound():
 horn=1.
 g.music.fx("horn")
 for d in people+cars:
  var diff=d.p-g.p
  if diff.length()>14 or diff.normalized().dot(g.forward(g.yaw))<.18:continue
  if d.has("run"):scatter(d,g.p)
  elif d.i==3:d.duck=1.6

func scatter(d,q):
 d.run=1.76
 d.away=(d.p-q).normalized().rotated(.85 if d.p.x>q.x else -.85)

func chase(dt):
 if not plates:return
 heat-=dt
 siren-=dt
 if siren<0:
  g.music.fx("alert")
  siren=4.
 var number=[0,1,2,5][plates]
 if cops.size()<number:
  var j=cops.size()
  var kind=["police","cycle","man7","police","block"][j]
  var ob
  if j==4:
   ob=Node3D.new()
   g.city.add_child(ob)
   for k in 8:g.a.box(ob,Vector3(k*.42-1.48,.52,0),Vector3(.42,.85,.32),"f37423" if k%2 else "e6d9ba")
  else:ob=g.a.make(g.city,kind)
  var q=g.atlas.point(g.atlas.nearest(g.p+g.forward(g.yaw)*(26. if j==4 else -21.)))
  if q.distance_to(g.p)<10:q=g.atlas.point(g.atlas.net[g.atlas.nearest(q)].pick_random())
  cops.append({"ob":ob,"p":q,"i":j,"step":0.})
 var close=false
 for d in cops:
  var dist=d.p.distance_to(g.p)
  if d.i!=4:
   var aim=g.p
   if dist>21:
    var path=g.atlas.route(d.p,g.atlas.nearest(g.p))
    if path.size()>2:aim=path[1]
   var move=d.p.direction_to(aim)
   var run=[15.,10.,8.7,18.][d.i]
   for c in cattle:
    if c.p.distance_to(d.p)<2.7:run=.8
   d.p=g.atlas.slide(d.p,move*run*dt,.51)
   d.ob.rotation.y=g.angle(move)
   d.step+=dt*13
   if d.i==2:Motion.pose(d.ob,g.time,1.85,"walk",d.step)
  elif dist<2.45:speed=move_toward(speed,0,98*dt)
  d.ob.position=g.a.at(d.p)
  if dist<2.6:close=true
 arrest=clampf(arrest+(dt if close else -dt*2),0.,3.)
 if arrest>2.45:
  caught+=1
  speed=0.
  g.pay(2200)
  clear_heat()
  g.end_task(false,"被捕　罰款 ₹2,200")
 elif heat<=0 and g.job!=3:
  clear_heat()
  g.note("逃離追捕成功")

func traffic(dt):
 for d in cars:
  if d==driver or d.target=="":continue
  var q=g.atlas.point(d.target)
  if q.distance_to(d.p)<3:
   var options=g.atlas.net[d.target].duplicate()
   if options.size()>1:options.erase(d.prev)
   d.prev=d.target
   d.target=options.pick_random()
   q=g.atlas.point(d.target)
  var f=d.p.direction_to(q)
  var right=Vector2(-f.y,f.x)
  var limit=d.limit
  d.duck=maxf(0.,d.duck-dt)
  var sidestep=2.8 if d.duck>0 else 0.
  if d.p.distance_to(g.p)<65:
   for o in cars+cattle:
    if d==o:continue
    var gap=o.p-d.p
    var ahead=gap.dot(f)
    if ahead<0 or ahead>8. or absf(gap.dot(right))>1.8:continue
    if d.i in [0,3,4] and ahead>2.5 and not g.atlas.solid(d.p+f*4+right*2.25,SIZE[d.i]):sidestep=2.25
    else:limit=minf(limit,maxf(0,(ahead-3.45)*1.38))
   for o in people:
    var gap=o.p-d.p
    if gap.length_squared()<21 and gap.dot(f)>0 and absf(gap.dot(right))<1.34:limit=0
  d.wait=(d.wait+dt if limit<.9 else 0.)
  if d.wait>3:
   if d.p.distance_to(g.p)<16:g.music.fx("beep")
   var back=d.prev
   d.prev=d.target
   d.target=back if back!="" else g.atlas.net[d.target].pick_random()
   d.wait=0
  d.side=move_toward(d.side,sidestep,dt*3.)
  d.speed=move_toward(d.speed,limit,dt*(12 if limit<d.speed else 4.))
  d.yaw=lerp_angle(d.yaw,g.angle((f+right*d.side*.37).normalized()),minf(1,dt*5.4))
  d.p=g.atlas.slide(d.p,g.forward(d.yaw)*dt*d.speed,SIZE[d.i])
  d.ob.position=g.a.at(d.p)
  d.ob.rotation.y=d.yaw

func tick(dt):
 collision=maxf(0.,collision-dt)
 horn=maxf(0.,horn-dt*1.47)
 for i in 3:
  var w=waves[i]
  var s=1.-horn-i*.169
  w.visible=horn>0 and s>0
  if w.visible:
   w.position=g.a.at(g.p+g.forward(g.yaw)*s*6,.82)
   w.scale=Vector3.ONE*(1.+s*3.6)
   w.rotation=Vector3(1.4,g.yaw,0)
 for c in cattle:
  c.timer+=dt
  c.hit-=dt
  c.p=c.home+Vector2(clamp(sin(c.timer*.24)*4.8,-3.1,3.1),.61*cos(c.timer*.4))
  c.ob.position=g.a.at(c.p)
  c.ob.rotation.y=PI*.5*sign(cos(c.timer*.24))
 for pair in local_cast:
  var at=pair[0].position
  if pair[1]=="serve":pair[0].visible=g.carts[local_cast.find(pair)-Wardrobe.LOCALS.size()].visible
  if g.p.distance_squared_to(Vector2(at.x,at.z))<1600:
   Motion.pose(pair[0],g.time,0.,pair[1],fposmod(g.time*.48,1.))
 for i in market.size():Motion.pose(market[i],g.time+i,0.,"dance" if g.night else "walk")
 traffic(dt)
 var f=g.forward(g.yaw)
 for h in people:
  var gap=h.p-g.p
  if driver and abs(speed)>3.1 and h.down<=0 and absf(gap.cross(f))<SIZE[driver.i]+.27 and absf(gap.dot(f))<([1.47,2.15,2.85,1.23,1.6][driver.i]+.2):
   h.dead=abs(speed)>=13.2
   h.down=33. if h.dead else 6.
   h.away=f*sign(speed)
   h.run=.28
   deaths+=int(h.dead)
   injuries+=int(not h.dead)
   wanted(3 if h.dead else 1)
   g.note("嚴重事故　有人死亡" if h.dead else "撞倒行人　有人受傷")
   speed*=.74
   for other in people:
    if h.p.distance_to(other.p)<8 and other!=h:scatter(other,h.p)
  h.run-=dt
  h.down-=dt
  if h.down>0:
   if h.run>0:h.p=g.atlas.slide(h.p,h.away*dt*6,.3)
   Motion.pose(h.ob,g.time,0.,"recover" if h.down<.8 and not h.dead else "fall",1.-h.down/.8 if h.down<.8 and not h.dead else clampf(((33. if h.dead else 6.)-h.down)*1.7,0,.999))
   h.ob.position=g.a.at(h.p)
   continue
  if h.dead:
   h.ob.visible=false
   continue
  h.ob.visible=gap.length_squared()<60*60
  h.pause-=dt
  if h.run>0:h.pause=0.
  if h.pause>0:
   if h.ob.visible:Motion.pose(h.ob,g.time,0.,Wardrobe.idle(h.ob.get_meta("cast")))
   continue
  if h.p.distance_to(h.t)<.72:
   h.pause=randf_range(.8,2.8)
   var tmp=h.t
   h.t=h.s
   h.s=tmp
  var vel=h.away*4.5 if h.run>0 else h.p.direction_to(h.t)*h.speed
  h.p=g.atlas.slide(h.p,vel*dt,.25)
  if not h.ob.visible:continue
  h.ob.rotation.z=move_toward(h.ob.rotation.z,0,dt*2)
  h.ob.rotation.y=lerp_angle(h.ob.rotation.y,g.angle(vel),minf(1,dt*5))
  h.ob.position=g.a.at(h.p)
  h.phase+=dt*vel.length()*3.54
  Motion.pose(h.ob,g.time,vel.length()*.73,"shield" if h.run>1.48 and h.ob.get_meta("cast")==4 else ("dodge" if h.run>1.3 else "walk"),fposmod(h.phase,1.) if h.run>1.48 else h.phase)
 chase(dt)
 if not driver:return
 for o in cars+cattle:
  if o==driver or o.p.distance_to(g.p)>2.24 or collision>0 or abs(speed)<2.4:continue
  if absf((o.p-g.p).cross(f))>SIZE[driver.i]+.69:continue
  if o.has("hit"):wanted(1)
  damage()
 for c in g.carts:
  if c.visible and Vector2(c.position.x,c.position.z).distance_to(g.p)<1.67 and abs(speed)>6:
   c.visible=false
   wanted(1)
   for k in 9:
    var el=g.a.box(g.city,c.position+Vector3(0,1,0),Vector3(.42,.17,.34),"be6721" if k%2 else "296259")
    g.create_tween().tween_property(el,"position",g.a.at(g.p+Vector2.from_angle(k)*3,.12),.47)
    g.get_tree().create_timer(8.).timeout.connect(el.queue_free)

func damage():
 if collision>0:return
 collision=.68
 g.music.fx("crash")
 driver.health-=abs(speed)*.82
 g.vitals[0]-=abs(speed)*.28
 speed*=-.22
 if driver.health<=0:
  driver.health=100.
  speed=0.
  g.pay(2750)
  g.note("緊急維修　−₹2,750")

func drive(dt,axis):
 var i=driver.i
 var modded=upgraded()
 var turn=axis.x
 var accel=[8.,9.,5.,12.,5.][i]+(2 if i==4 and modded else 0)
 var target=TOP[i] if axis.y<0 else (-7. if axis.y>0 else 0.)
 speed=move_toward(speed,target,dt*(accel if axis.y<0 else (15. if axis.y>0 else 4.9)))
 var angular=turn*minf(abs(speed)*.41,[2.33,2.01,1.51,2.59,2.21][i])/(1.+abs(speed)*.043)*sign(speed)
 g.yaw-=angular*dt
 lean=lerpf(lean,angular*speed*.014,dt*5.3)
 if i==0 and abs(lean)>(.409 if modded else .324):
  g.note("單邊輪離地　減速穩住車身")
  speed*=.61
  lean*=1.94
  driver.health-=8
 var f=g.forward(g.yaw)
 var q=g.p+f*speed*dt
 if not g.atlas.solid(q,SIZE[i]):g.p=q
 elif abs(speed)>4.4:damage()
 else:g.p=g.atlas.slide(g.p,f*speed*dt,SIZE[i])
 driver.p=g.p
 driver.yaw=g.yaw
 var incline=g.a.ground(g.p+f)-g.a.ground(g.p)
 driver.ob.rotation=Vector3(incline,g.yaw,lean*(-.93 if i==3 else .81))
 driver.ob.position=g.a.at(g.p,.07*abs(lean))
 seated=maxf(0.,seated-dt)
 if seated>0:
  g.player.visible=true
  g.player.position=g.a.at(origin.lerp(g.p,1.-seated/.37))
  Motion.pose(g.player,g.time,1.,"walk",g.time*11)
 else:
  g.player.visible=i in [3,4]
  g.player.position=g.a.at(g.p,.16)
  g.player.rotation=driver.ob.rotation
  Motion.pose(g.player,g.time,0.,"seat")
 g.music.engine.pitch_scale=.7+abs(speed)*.055
