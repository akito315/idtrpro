extends RefCounted
const Fleet=preload("fleet.gd")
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
var exiting=0.
var parked
var cabin=false
var anim_time=0.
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
 for pair in local_cast:resident(pair[0],pair[1])
 for ob in market:resident(ob,"plaza")
 for i in 3:waves.append(g.a.ring(g.city,Vector3.ZERO,1.,"ffbf57"))
 for w in waves:w.visible=false

func walker(s,t,assignment=-1):
 var roles=Wardrobe.roles(g.atlas.nearest((s+t)*.5))
 var role=roles.pick_random() if assignment<0 else assignment
 var ob=g.a.make(g.city,"man"+str(role))
 var q=s.lerp(t,randf())
 if g.atlas.depth(q)>.36:q=s
 ob.position=g.a.at(q)
 people.append({"s":s,"t":t,"p":q,"ob":ob,"speed":(2.8 if role==3 else randf_range(.85,1.54)),"phase":randf()*6,"down":0.,"run":0.,"away":Vector2.ZERO,"dead":false,"pause":0.})

func car(i,q,target=""):
 var ob=g.a.make(g.city,FLEET[i])
 var d={"i":i,"ob":ob,"p":q,"target":target,"prev":"","speed":0.,"yaw":0.,"health":100.,"duck":0.,"wait":0.,"limit":TOP[i]*randf_range(.31,.63),"side":0.}
 ob.position=g.a.at(q)
 Fleet.init_car(g,d)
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
 if g.afloat or g.craft or ride:return
 if d==null:
  g.note("行近停低或慢駛嘅車，再按 F")
  return
 if exiting>0:return
 if d.person:
  wanted(1)
  release_driver(d,false)
 d.speed=0.
 d.target=""
 origin=g.p
 seated=.97
 driver=d
 g.p=d.p
 g.yaw=d.yaw
 speed=d.speed
 lean=0.
 g.jump=0.
 g.velocity=Vector2.ZERO
 g.note(NAMES[d.i]+"　W 加速　S 煞車／倒後　C 車內視角　U 改裝")
 g.music.motor(true)

func garage(i):
 if g.east or g.craft or g.afloat:
  g.note("返到孟買陸地先可以召車")
  return
 stop_ride()
 exiting=0.
 parked=null
 if driver:
  driver.ob.queue_free()
  cars.erase(driver)
 var q=g.p
 if g.atlas.solid(q,SIZE[i]):q=g.atlas.point(g.atlas.nearest(q))
 var d=car(i,q)
 d.yaw=g.yaw
 board(d)

func leave(instant=false):
 if not driver:return
 if abs(speed)>4:
  g.note("減速到 14 km/h 以下再落車")
  return
 for a in [-PI*.5,PI*.5,PI,0.]:
  var v=g.p+g.forward(g.yaw+a)*(SIZE[driver.i]+.67 if abs(a)<2 and a!=0. else 3.14)
  if g.atlas.solid(v) or g.atlas.depth(v)>.35:continue
  parked=driver
  if parked.has("beam"):parked.beam.visible=false
  exiting=0. if instant else .76
  origin=g.player.position
  seated=0.
  cabin=false
  Fleet.door(parked.ob,0.)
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
  elif d!=driver:
   if d.i==3:d.duck=1.6
   if d.temper==2 and diff.length()<6 and d.person:
    d.anger+=1.
    if d.anger>=3:release_driver(d,true)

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
  if j in [0,1,3]:Fleet.occupant(g.a,ob,4 if j==1 else 1,27 if j==3 else 23)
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
   if d.i in [0,1,3]:Fleet.wheels(d.ob,4 if d.i==1 else 1,d.step*3.,0.)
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
  if d==driver or d.target=="" or not d.person:continue
  var nearby=d.p.distance_squared_to(g.p)
  d.ob.visible=nearby<160.*160.
  if d.has("beam"):d.beam.visible=g.night and nearby<260. and d.health>68.
  d.person.visible=nearby<65.*65.
  if d.guest and d.guest!=g.player:d.guest.visible=nearby<56.*56.
  d.anger=maxf(0.,d.anger-.11*dt)
  var q=g.atlas.point(d.target)
  if q.distance_to(d.p)<3:
   var options=g.atlas.net[d.target].duplicate()
   if options.size()>1:options.erase(d.prev)
   d.prev=d.target
   d.target=options.pick_random()
   q=g.atlas.point(d.target)
  var f=d.p.direction_to(q)
  var right=Vector2(-f.y,f.x)
  var limit=d.limit*(.81 if g.raining and d.temper!=1 else 1.)
  d.duck=maxf(0.,d.duck-dt)
  var sidestep=2.8 if d.duck>0 else (1.47*sin(g.time*1.67+d.limit) if d.temper==1 else -.64)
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
    if o.dead or o.get("onboard",false):continue
    if gap.length_squared()<(9 if d.temper==1 else 25) and gap.dot(f)>0 and absf(gap.dot(right))<1.34:
     limit=0.
     if d.speed>3 and o.run<=0 and o.down<=0:scatter(o,d.p)
   if d!=ride and not driver and not g.afloat:
    var gap=g.p-d.p
    if gap.length_squared()<(6. if d.temper==1 else 18.) and gap.dot(f)>0 and absf(gap.dot(right))<1.34:limit=0.
   if limit<1. and d.speed>5. and d.p.distance_squared_to(g.p)<170 and randf()<dt*.64:g.music.fx("beep")
  if d==ride and (stopping or travel<.83):limit=0.
  d.wait=(d.wait+dt if limit<.9 and d!=ride else 0.)
  if d.wait>3:
   if d.p.distance_to(g.p)<16:g.music.fx("beep")
   var back=d.prev
   d.prev=d.target
   d.target=back if back!="" else g.atlas.net[d.target].pick_random()
   d.wait=0
  d.side=move_toward(d.side,sidestep,dt*3.)
  d.speed=move_toward(d.speed,limit,dt*(12 if limit<d.speed else 4.))
  d.yaw=lerp_angle(d.yaw,g.angle((f+right*d.side*.37).normalized()),minf(1,dt*5.4))
  if d!=ride and d.temper==1 and not driver and not g.afloat and not g.craft and g.knocked<=0 and g.jump<.39 and d.speed>4.2:
   var gap=g.p-d.p
   var heading=g.forward(d.yaw)
   if absf(gap.cross(heading))<SIZE[d.i] and absf(gap.dot(heading))<Fleet.LENGTH[d.i]:
    g.knocked=1.83
    g.vitals[0]=maxf(1.,g.vitals[0]-d.speed*1.27)
    g.music.fx("crash")
    d.speed=0.
    d.duck=1.61
  var next=g.atlas.slide(d.p,g.forward(d.yaw)*dt*d.speed,SIZE[d.i])
  if g.atlas.depth(next)<.3:d.p=next
  else:
   d.speed=0.
   d.target=g.atlas.nearest(d.p)
  d.ob.position=g.a.at(d.p)
  d.ob.rotation.y=d.yaw
  d.spin=fposmod(d.spin+dt*d.speed/Fleet.RADIUS[d.i],TAU)
  if d.p.distance_squared_to(g.p)<1400:
   Fleet.wheels(d.ob,d.i,d.spin,d.side*.1)
   if d.i==4:Fleet.sit(d.person,d.i,g.time,0.,d.spin*.41)
   if d!=ride and d.speed<.24 and d.wait>1.6 and d.temper==4 and d.person:release_driver(d,false,true)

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
 if exiting>0 and parked:
  exiting=maxf(0.,exiting-dt)
  var u=1.-exiting/.76
  Fleet.door(parked.ob,sin(u*PI))
  g.player.position=origin.lerp(g.a.at(g.p),smoothstep(.14,.93,u))+Vector3.UP*(.23*sin(PI*u))
  Fleet.sit(g.player,parked.i,g.time,0.,0.,false,1.-u)
 traffic(dt)
 ride_tick(dt)
 var f=g.forward(g.yaw)
 for h in people:
  if h.get("onboard",false):continue
  if h.dead and h.down<=0:
   h.ob.visible=false
   continue
  if h.get("job","")=="serve" and h.down<=0 and not h.stand.visible:
   h.ob.visible=false
   continue
  var gap=h.p-g.p
  if driver and not h.dead and abs(speed)>3.1 and h.down<=0 and absf(gap.cross(f))<SIZE[driver.i]+.27 and absf(gap.dot(f))<([1.47,2.15,2.85,1.23,1.6][driver.i]+.2):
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
  if not h.has("ride") and h.get("job","")=="" and h.run<=0 and h.pause>0 and h.ob.visible:
   var licenses={12:[0,4],24:[3],4:[2],18:[1],16:[4]}
   var types=licenses.get(h.ob.get_meta("cast"),[])
   if not types.is_empty() and randf()<dt*.82:
    for car in cars:
     if car==driver or car==parked or car.person or car.i not in types or car.p.distance_to(h.p)>7. or car.p.distance_to(g.p)<5.:continue
     if car.get("reserved",false):continue
     car.reserved=true
     car.route=g.atlas.nearest(car.p)
     h.ride=car
     h.cool=0.
     h.transfer=0.
     h.angry=false
     h.rejoin=true
     h.pause=0.
     break
  if h.has("ride") and handle_driver(h,dt):continue
  if h.get("job","")!="" and h.run<=0:
   if h.p.distance_to(h.s)<.42:
    if h.ob.visible:
     var activity=h.job
     if activity=="plaza":activity="dance" if g.night else Wardrobe.idle(h.ob.get_meta("cast"))
     Motion.pose(h.ob,g.time+h.phase,0.,activity,fposmod(g.time*.48,1.))
    continue
   h.t=h.s
  h.pause-=dt
  if h.run>0:h.pause=0.
  if h.pause>0:
   if h.ob.visible:
    var style=h.get("activity",Wardrobe.idle(h.ob.get_meta("cast")))
    var beat=fposmod(g.time*.45+h.phase,1.)
    Motion.pose(h.ob,g.time,0.,style,beat)
   continue
  if h.p.distance_to(h.t)<.72:
   h.pause=randf_range(1.1,3.6)
   var activity=Wardrobe.idle(h.ob.get_meta("cast"))
   h.activity=[activity,activity,"idle","phone","stretch","bow","wave","eat","point"].pick_random()
   if h.ob.get_meta("cast") in [23,27]:h.activity=["idle","point","guard","phone"].pick_random()
   if g.raining:h.activity="shield"
   var next=g.atlas.nearest(h.t)
   var options=g.atlas.net[next]
   var role=h.ob.get_meta("cast")
   if role in [23,27] or randf()<.26:
    var tmp=h.t
    h.t=h.s
    h.s=tmp
   else:
    h.s=h.p
    var dest=options.pick_random()
    if role in [18,19,24] and randf()<.68:
     var path=g.atlas.route(h.p,"station" if g.night else ("school" if role==24 else "one"))
     if path.size()>1:dest=g.atlas.nearest(path[1])
    var route=g.atlas.point(dest)-g.atlas.point(next)
    h.t=g.atlas.point(dest)+route.normalized().orthogonal()*randf_range(1.4,3.4)*[-1,1].pick_random()
  var vel=h.away*4.5 if h.run>0 else h.p.direction_to(h.t)*h.speed
  var next_pos=g.atlas.slide(h.p,vel*dt,.25)
  if next_pos.distance_squared_to(h.p)<.0000001 or g.atlas.depth(next_pos)>.27:
   next_pos=g.atlas.slide(h.p,vel.orthogonal()*dt,.25)
   if h.get("job","")=="" and randf()<dt*2.:h.t=g.atlas.point(g.atlas.nearest(h.p))
  if g.atlas.depth(next_pos)<.38:h.p=next_pos
  if not h.ob.visible:continue
  h.ob.rotation.z=move_toward(h.ob.rotation.z,0,dt*2)
  h.ob.rotation.y=lerp_angle(h.ob.rotation.y,g.angle(vel),minf(1,dt*5))
  h.ob.position=g.a.at(h.p)
  h.phase+=dt*vel.length()*3.54
  Motion.pose(h.ob,g.time,vel.length()*.73,"shield" if h.run>1.48 and h.ob.get_meta("cast")==4 else ("dodge" if h.run>1.3 else "walk"),fposmod(h.phase,1.) if h.run>1.48 else h.phase)
 chase(dt)
 if not driver:return
 for o in cars+cattle:
  if o==driver or collision>0 or abs(speed)<2.4:continue
  if o.has("hit"):
   var sep=o.p-g.p
   if absf(sep.cross(f))>SIZE[driver.i]+.48 or absf(sep.dot(f))>Fleet.LENGTH[driver.i]+.58 or o.hit>0:continue
   o.hit=2.
   wanted(1)
  else:
   if not Fleet.contact(driver,o):continue
   var impulse=absf(speed-o.speed*f.dot(g.forward(o.yaw)))*Fleet.MASS[driver.i]/(Fleet.MASS[o.i]+Fleet.MASS[driver.i])
   o.health-=impulse*1.42
   o.p=g.atlas.slide(o.p,f*signf(speed)*minf(1.24,impulse*.14),SIZE[o.i])
   o.ob.position=g.a.at(o.p)
   o.speed*=.17
   if impulse>1.:Fleet.dent(g,o)
   if impulse>8.:wanted(1)
   if o!=ride and o.person and o.temper in [1,2] and impulse>1.3:release_driver(o,true)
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
 driver.health-=abs(speed)*1.38
 Fleet.dent(g,driver)
 g.vitals[0]-=abs(speed)*.28
 speed*=-.22
 if driver.health<=0:
  driver.health=100.
  speed=0.
  g.pay(2750)
  g.note("緊急維修　−₹2,750")

func resident(actor,job):
 var p=Vector2(actor.position.x,actor.position.z)
 var h={"ob":actor,"s":p,"t":p,"p":p,"speed":1.38,"job":job,"down":0.,"run":0.,"phase":randf()*TAU,"pause":0.,"away":Vector2.ZERO,"dead":false}
 if job=="serve":
  for i in range(Wardrobe.LOCALS.size(),local_cast.size()):
   if local_cast[i][0]==actor:
    h.stand=g.carts[i-Wardrobe.LOCALS.size()]
    break
 people.append(h)
 return h

func release_driver(d,angry,rest=false):
 var person=d.person
 if not person:return
 d.route=d.target
 d.target=""
 d.speed=0.
 d.person=null
 if d.has("beam"):d.beam.visible=false
 person.reparent(g.city)
 var h=resident(person,"")
 h.ride=d
 h.from_seat=person.position
 h.s=d.p+g.forward(d.yaw-PI*.5)*(SIZE[d.i]+.56)
 h.p=h.s
 h.t=h.s
 h.cool=randf_range(6.,10.) if angry else (5. if rest else 0.)
 h.angry=angry
 h.transfer=.78
 h.swing=1.
 h.rejoin=rest or angry
 if angry:
  g.note("司機落車追你　拉開距離或按 2 還擊")
  for other in people:
   if other!=h and other.p.distance_squared_to(h.p)<30:scatter(other,h.p)

func handle_driver(h,dt):
 var d=h.ride
 if h.transfer>0:
  h.transfer=maxf(0.,h.transfer-dt)
  var u=1.-h.transfer/.78
  if driver!=d:Fleet.door(d.ob,sin(PI*u))
  h.ob.position=h.from_seat.lerp(g.a.at(h.s),smoothstep(.08,.96,u))+Vector3.UP*(.19*sin(PI*u))
  Fleet.sit(h.ob,d.i,g.time,0.,0.,false,1.-u)
  return true
 if not h.rejoin or d==driver or not is_instance_valid(d.ob) or d.person:
  h.erase("ride")
  h.t=g.atlas.point(g.atlas.nearest(h.p))
  return false
 h.cool-=dt
 if h.cool>0 and h.angry and h.p.distance_to(g.p)<13:
  var dir=h.p.direction_to(g.p)
  h.ob.rotation.y=g.angle(dir)
  if h.p.distance_to(g.p)<1.49:
   Motion.pose(h.ob,g.time,1.,"spar")
   h.swing-=dt
   if g.gesture=="spar" and g.length>0:
    h.cool=0.
    h.run=1.4
    h.away=-dir
    wanted(1)
   elif h.swing<=0 and not driver:
    if g.key(KEY_Z):
     h.swing=1.2
     h.cool-=1.3
     Motion.pose(g.player,g.time,0.,"guard")
     return true
    g.vitals[0]-=6.
    if h.cool<3.1 and g.knocked<=0:g.knocked=1.83
    g.vitals[3]-=9.
    h.swing=1.21
    g.music.fx("clap")
  else:
   h.p=g.atlas.slide(h.p,dir*dt*3.9,.25)
   h.phase+=dt*12
   Motion.pose(h.ob,g.time,1.8,"walk",h.phase)
  h.ob.position=g.a.at(h.p)
  return true
 if h.cool>0:
  Motion.pose(h.ob,g.time,0.,"phone")
  return true
 if h.run>0:return false
 var dest=d.p+g.forward(d.yaw-PI*.5)*(SIZE[d.i]+.56)
 if h.p.distance_to(dest)>.52:
  h.p=g.atlas.slide(h.p,h.p.direction_to(dest)*2.1*dt,.27)
  h.phase+=dt*7
  h.ob.position=g.a.at(h.p)
  h.ob.rotation.y=g.angle(h.p.direction_to(dest))
  Motion.pose(h.ob,g.time,1.,"walk",h.phase)
  return true
 h["boarding"]=minf(1.,h.get("boarding",0.)+dt*1.54)
 var u=h.boarding
 Fleet.door(d.ob,sin(PI*u))
 h.ob.position=g.a.at(dest).lerp(d.ob.to_global(Fleet.anchor(h.ob,d.i)),u)
 h.ob.rotation.y=d.yaw
 Fleet.sit(h.ob,d.i,g.time,0.,0.,false,u)
 if u>=1.:
  h.ob.reparent(d.ob)
  h.ob.position=Fleet.anchor(h.ob,d.i)
  h.ob.rotation=Vector3.ZERO
  d.person=h.ob
  d.reserved=false
  d.target=d.route
  d.anger=0.
  d.wait=0.
  h.onboard=true
  g.get_tree().process_frame.connect(forget_walker.bind(h),CONNECT_ONE_SHOT)
 return true

func forget_walker(h):
 people.erase(h)

func drive(dt,axis):
 var d=driver
 var i=d.i
 if d.has("beam"):d.beam.visible=(g.night or g.raining) and d.health>=68.
 var modded=upgraded()
 var before=speed
 var m=Fleet.MASS[i]
 var throttle=-axis.y if seated<=0 else 0.
 var push=[3570.,9410.,22900.,3180.,557.][i]
 if i==4:push*=(1.26 if modded else 1.)*(.89+absf(sin(d.spin*.41))*.22)
 var brake=signf(throttle)*signf(speed)<0
 var grip=Fleet.TIRES[i]*(.67 if g.raining else 1.)
 var force=throttle*(m*grip*10.4 if brake else push*(1.-.51*pow(absf(speed)/TOP[i],2.)))
 if throttle==0.:speed=move_toward(speed,0.,dt*(1.4+speed*speed*.0051))
 else:speed=clampf(speed+dt*force/m,-minf(7.,TOP[i]*.42),TOP[i])
 var steering=axis.x*(.58 if i!=2 else .49)/(1.+absf(speed)*.062)
 d.steer=move_toward(d.steer,steering,dt*(1.93 if i!=2 else 1.11))
 var rate=speed*tan(d.steer)/Fleet.WHEELBASE[i]
 var maxrate=grip*10.7/maxf(absf(speed),1.)
 d.rate=lerpf(d.rate,clampf(rate,-maxrate,maxrate),1.-exp(-dt*(7.4 if i!=2 else 4.1)))
 g.yaw-=d.rate*dt
 var lat=d.rate*speed
 d.slip=move_toward(d.slip,clampf((rate-d.rate)*speed*.15,-4.,4.),dt*6.)
 var f=g.forward(g.yaw)
 var delta=(f*speed-Vector2(-f.y,f.x)*d.slip)*dt
 var q=g.p+delta
 var end=q+f*signf(speed)*(Fleet.LENGTH[i]-SIZE[i]*.74)
 if g.atlas.depth(end)>.31 or g.atlas.depth(q)>.28:
  speed=0.
  g.note("前面係河道　按 F 落車游水")
 elif g.atlas.solid(end,SIZE[i]) or g.atlas.solid(q,SIZE[i]):
  if absf(speed)>3.7:damage()
  else:
   g.p=g.atlas.slide(g.p,delta*.34,SIZE[i])
   speed*=.82
 else:g.p=q
 d.p=g.p
 d.yaw=g.yaw
 d.speed=speed
 Fleet.suspend(g,d,dt,(speed-before)/dt,lat,modded)
 lean=d.roll
 seated=maxf(0.,seated-dt)
 var u=1.-seated/.97
 var anchor=d.ob.to_global(Fleet.anchor(g.player,i))
 g.player.visible=true
 g.player.rotation=d.ob.rotation
 if seated>0:
  Fleet.door(d.ob,sin(PI*u))
  var step_out=g.a.at(g.p+g.forward(g.yaw-PI*.5)*(SIZE[i]+.48))
  var amount=smoothstep(.41,.92,u)
  g.player.position=g.a.at(origin).lerp(step_out,smoothstep(0.,.44,u)).lerp(anchor,amount)+Vector3.UP*(sin(amount*PI)*.17)
  if u<.41:Motion.pose(g.player,g.time,1.,"walk",g.time*11)
  else:Fleet.sit(g.player,i,g.time,0.,0.,false,amount)
 else:
  Fleet.door(d.ob,0.)
  g.player.position=anchor
  Fleet.sit(g.player,i,g.time,d.steer,d.spin*.41)
 g.music.engine.pitch_scale=.7+absf(speed)*.055


# Hire an occupied street vehicle without taking the wheel.
var ride
var travel=0.
var stopping=false
var pickup_time=0.
func hail():
 if ride:
  stopping=true
  g.note("司機靠邊停車")
  return
 if g.east or driver or g.craft or g.afloat or g.job>=0 or exiting>0:return
 var nearest=24.
 for d in cars:
  if d.i not in [0,1,4] or not d.person or d.guest or d==parked:continue
  if d.p.distance_to(g.p)<nearest:
   ride=d
   nearest=d.p.distance_to(g.p)
 if not ride:
  g.note("附近未有空座　去路口再按 K")
  return
 pickup_time=0.
 stopping=false
 travel=0.
 g.note("截車中　行近車邊上車　K 取消")

func ride_tick(dt):
 if not ride:return
 if not ride.person or g.afloat or g.craft or driver:
  stop_ride()
  return
 if not ride.guest:
  pickup_time+=dt
  if stopping or pickup_time>16:
   stop_ride()
   return
  if ride.p.distance_to(g.p)>3.6 or ride.speed>.6:return
  ride.guest=g.player
  origin=g.p
  g.pay(120)
  g.note("搭緊"+NAMES[ride.i]+"　−₹120　K 或 F 落車")
 travel+=dt
 var u=smoothstep(.0,.83,travel)
 g.p=ride.p
 g.yaw=ride.yaw
 g.velocity=Vector2.ZERO
 g.player.position=g.a.at(origin).lerp(ride.ob.to_global(Fleet.anchor(g.player,ride.i,true)),u)
 g.player.rotation=ride.ob.rotation
 Fleet.sit(g.player,ride.i,g.time,0.,0.,true,u)
 if stopping and ride.speed<.4:stop_ride()

func stop_ride():
 if not ride:return
 if ride.guest==g.player:
  ride.guest=null
  for side in [1,-1]:
   var drop=ride.p+g.forward(ride.yaw+side*PI*.5)*(SIZE[ride.i]+.66)
   if not g.atlas.solid(drop) and g.atlas.depth(drop)<0.:
    g.p=drop
    break
  g.player.position=g.a.at(g.p)
  g.note("已落車")
 ride=null
 travel=0.
 stopping=false

