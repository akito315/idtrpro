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
var skid=0.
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
 for shop in g.a.plan.workrooms:
  var ob=g.a.make(g.city,"man"+str([4,12,20,13][int(shop[4])%4]))
  var loc=Vector2(shop[0],shop[1])+Vector2(.65,-shop[3]+1.48).rotated(-shop[2])
  ob.position=g.a.at(loc)
  ob.rotation.y=shop[2]+PI
  resident(ob,"stretch" if int(shop[4])%2 else "phone")
  var lamp=OmniLight3D.new()
  g.city.add_child(lamp)
  lamp.position=g.a.at(Vector2(shop[0],shop[1]),2.95)
  lamp.light_color=Color("ffdfb6")
  lamp.light_energy=1.84
  lamp.omni_range=4.61
  lamp.distance_fade_enabled=true
  lamp.distance_fade_begin=34.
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
  if r<distance and absf(d.speed)<6. and not d.reserved:
   best=d
   distance=r
 return best

func board(d):
 if g.afloat or g.craft or ride:return
 if d==null:
  g.note("行近停低或慢駛嘅車，再按 F")
  return
 if exiting>0 or d.reserved:return
 if d.overturned!=0.:
  d.overturned=0.
  d.roll=0.
  d.tip=0.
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
  for h in people:
   if h.get("ride")==driver:abandon(h)
   if h.get("taxi")==driver:passenger(h,30.)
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
  if d.has("taxi"):continue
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
  ob=g.a.make(g.city,"roadblock" if j==4 else kind)
  var q=g.atlas.point(g.atlas.nearest(g.p+g.forward(g.yaw)*(26. if j==4 else -21.)))
  if j!=4:
   var best=INF
   for k in g.atlas.ids:
    var point=g.atlas.point(k)
    var ray=point-g.p
    if ray.length()<15. or ray.length()>89.:continue
    var cost=absf(ray.length()-26.)+maxf(0.,ray.normalized().dot(g.forward(g.view)))*60.
    for other in cops:
     if point.distance_squared_to(other.p)<49.:cost+=44.
    if cost<best:
     best=cost
     q=point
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
   var chase_pos=g.atlas.slide(d.p,move*run*dt,.51)
   if g.atlas.depth(chase_pos)<.31:d.p=chase_pos
   d.ob.rotation.y=g.angle(move)
   d.step+=dt*13
   if d.i!=2:
    var proxy={"p":d.p,"yaw":d.ob.rotation.y,"i":4 if d.i==1 else 1}
    for car in cars:
     if car.p.distance_squared_to(d.p)>35.:continue
     var separation=Fleet.overlap(proxy,car)
     if separation==Vector2.ZERO:continue
     var safe=g.atlas.slide(d.p,-separation,.57)
     if g.atlas.depth(safe)<.28:
      d.p=safe
      proxy.p=safe
     if car==driver and absf(speed)>6.:
      speed=move_toward(speed,0.,dt*21.)
      if collision<=0.:
       collision=.41
       driver.health=maxf(1.,driver.health-4.)
       Fleet.dent(g,driver)
       g.music.fx("crash")
   if d.i in [0,1,3]:Fleet.wheels(d.ob,4 if d.i==1 else 1,d.step*3.,0.)
   if d.i==2:Motion.pose(d.ob,g.time,1.85,"walk",d.step)
  elif dist<2.45:speed=move_toward(speed,0,98*dt)
  d.ob.position=g.a.at(d.p)
  var radius=2.6 if d.i==2 or not driver else Fleet.LENGTH[driver.i]+(1.54 if d.i==1 else 2.51)
  if d.i!=4 and d.p.distance_to(g.p)<radius and not g.afloat and absf(speed)<3.8:close=true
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
  var old_yaw=d.yaw
  var old_speed=d.speed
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
    if o.dead or o.get("onboard",false) or o.has("taxi"):continue
    if gap.length_squared()<(9 if d.temper==1 else 25) and gap.dot(f)>0 and absf(gap.dot(right))<1.34:
     limit=0.
     if d.speed>3 and o.run<=0 and o.down<=0:scatter(o,d.p)
   if d!=ride and not driver and not g.afloat:
    var gap=g.p-d.p
    if gap.length_squared()<(6. if d.temper==1 else 18.) and gap.dot(f)>0 and absf(gap.dot(right))<1.34:limit=0.
   if limit<1. and d.speed>5. and d.p.distance_squared_to(g.p)<170 and randf()<dt*.64:g.music.fx("beep")
  if d==ride and (stopping or travel<.83):limit=0.
  if d.get("dropoff",0.)>0:
   d.dropoff-=dt
   limit=0.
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
  if d.p.distance_squared_to(g.p)<1600.:
   d.steer=clampf(-angle_difference(d.yaw,old_yaw)*.21/maxf(dt,.001),-.47,.47)
   d.braking=old_speed>d.speed
   Fleet.suspend(g,d,dt,(d.speed-old_speed)/maxf(dt,.001),d.speed*angle_difference(d.yaw,old_yaw)/maxf(dt,.001),false)
   if d.p.distance_squared_to(g.p)<270. or d.i==4:Fleet.sit(d.person,d.i,g.time,d.steer,d.spin*.41)
   if d!=ride and not d.guest and d.speed<.24 and d.wait>1.6 and d.temper==4 and d.person:release_driver(d,false,true)

func tick(dt):
 update_favour(dt)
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
  if h.has("taxi"):
   passenger(h,dt)
   continue
  if h.dead and h.down<=0:
   h.ob.visible=false
   continue
  if h.get("job","")=="serve" and h.down<=0 and not h.stand.visible:
   h.ob.visible=false
   continue
  var gap=h.p-g.p
  if driver and not h.dead and h.down<=0. and absf(speed)<=3.1 and absf(gap.cross(f))<SIZE[driver.i]+.25 and absf(gap.dot(f))<Fleet.LENGTH[driver.i]+.19:
   var evade=Vector2(-f.y,f.x)*(1. if gap.dot(Vector2(-f.y,f.x))>=0. else -1.)
   var next=g.atlas.slide(h.p,evade*dt*2.7,.24)
   if g.atlas.depth(next)<.22:h.p=next
   if speed*gap.dot(f)>0.:speed=move_toward(speed,0.,dt*21.)
   if not h.has("ride") and h.run<=0.:
    h.away=evade
    h.run=.75
  if driver and not h.dead and abs(speed)>3.1 and h.down<=0 and absf(gap.cross(f))<SIZE[driver.i]+.27 and absf(gap.dot(f))<([1.47,2.15,2.85,1.23,1.6][driver.i]+.2):
   h.dead=abs(speed)>=13.2
   if h.has("ride"):abandon(h)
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
  if h!=favour.get("client") and not h.has("ride") and h.get("job","")=="" and h.run<=0 and h.pause>0 and h.ob.visible:
   var licenses=Wardrobe.LICENCE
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
  if h==favour.get("client") and h.run<=0:
   h.ob.position=g.a.at(h.p)
   if h.ob.visible:
    h.ob.rotation.y=g.angle(h.p.direction_to(g.p))
    Motion.pose(h.ob,g.time,0.,"wave" if favour.collected else "point")
   continue
  if h.get("job","")!="" and h.run<=0:
   if h.p.distance_to(h.s)<.42:
    if h.ob.visible:
     var activity=h.job
     if activity=="plaza":activity="dance" if g.night else Wardrobe.idle(h.ob.get_meta("cast"))
     var slot=int((g.time+h.phase)/5.)
     if slot%3==2:activity=Wardrobe.SOCIAL[int(slot/3)%Wardrobe.SOCIAL.size()]
     if h.pause>0.:
      h.pause-=dt
      activity=h.get("activity",activity)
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
   routine(h)
   if h.has("taxi"):continue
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
 resolve_traffic(dt)
 if not driver:return
 for o in cattle:
  var sep=o.p-driver.p
  if absf(sep.cross(f))>SIZE[driver.i]+.48 or absf(sep.dot(f))>Fleet.LENGTH[driver.i]+.58:continue
  var facing=1. if sep.dot(f)>=0. else -1.
  if speed*facing>0.:
   if o.hit<=0 and speed*facing>.63:
    o.hit=2.
    wanted(1)
    damage()
   speed=0.
   driver.speed=0.
  shove(driver,-f*facing*minf(.1,Fleet.LENGTH[driver.i]+.58-absf(sep.dot(f))))
 for c in g.carts:
  if c.visible and Vector2(c.position.x,c.position.z).distance_to(g.p)<1.67 and abs(speed)>6:
   c.visible=false
   wanted(1)
   for k in 9:
    var el=g.a.box(g.city,c.position+Vector3(0,1,0),Vector3(.42,.17,.34),"be6721" if k%2 else "296259")
    g.create_tween().tween_property(el,"position",g.a.at(g.p+Vector2.from_angle(k)*3,.12),.47)
    g.get_tree().create_timer(8.).timeout.connect(el.queue_free)

func shove(d,delta):
 var next=g.atlas.slide(d.p,delta,SIZE[d.i])
 if g.atlas.depth(next)>.29:return Vector2.ZERO
 var moved=next-d.p
 d.p=next
 d.ob.position+=Vector3(moved.x,0.,moved.y)
 if d==driver or (d==ride and travel>0.):
  g.p=next
  g.player.position+=Vector3(moved.x,0.,moved.y)
 return moved

func impact(d,amount,normal,relative):
 var f=g.forward(d.yaw)
 var change=normal*amount
 d.speed+=change.dot(f)
 if not d.person and d!=driver:d.speed=0.
 d.impact+=(change-f*change.dot(f)).limit_length(9.)
 d.sway+=clampf(change.cross(f)*.41,-3.,3.)
 if d==driver:speed=d.speed
 if relative<1.35 or g.time-d.last_crash<.34:return
 d.last_crash=g.time
 d.health-=absf(amount)*1.87
 Fleet.dent(g,d,normal.cross(f))
 if d==driver:
  g.vitals[0]=maxf(0.,g.vitals[0]-absf(amount)*.49)
  if d.health<=0:
   d.health=100.
   d.speed=0.
   speed=0.
   g.pay(2750)

func resolve_traffic(dt):
 # Corrections always apply, including parked or crawling cars. Cooldown limits effects only.
 if driver:driver.speed=speed
 for d in cars:
  if d.impact.length_squared()>.0001:
   shove(d,d.impact*dt)
   d.impact=d.impact.move_toward(Vector2.ZERO,dt*7.1)
 for j in cars.size():
  var a=cars[j]
  if a.p.distance_squared_to(g.p)>5184. and a!=driver:continue
  for k in range(j+1,cars.size()):
   var b=cars[k]
   if a.p.distance_squared_to(b.p)>42.:continue
   var offset=Fleet.overlap(a,b)
   if offset==Vector2.ZERO:continue
   var direction=offset.normalized()
   var va=g.forward(a.yaw)*a.speed+a.impact
   var vb=g.forward(b.yaw)*b.speed+b.impact
   var relative=(va-vb).dot(direction)
   var ma=Fleet.MASS[a.i]*(3.2 if not a.person and a!=driver else 1.)
   var mb=Fleet.MASS[b.i]*(3.2 if not b.person and b!=driver else 1.)
   var share=mb/(ma+mb)
   var first=shove(a,-offset*share)
   var second=shove(b,offset+first)
   var leftover=offset+first-second
   if leftover.length_squared()>.0001:shove(a,-leftover)
   if relative<=.01:continue
   var active=a==driver or b==driver
   var responsible=(a==driver and va.dot(direction)>.81) or (b==driver and vb.dot(direction)<-.81)
   var event=relative>1.35 and g.time-maxf(a.last_crash,b.last_crash)>.34
   impact(a,1.14*relative*share,-direction,relative)
   impact(b,1.14*relative*(1.-share),direction,relative)
   if not event:continue
   if active or a.p.distance_to(g.p)<12.:g.music.fx("crash")
   if responsible and relative>8.:wanted(1)
   if active:
    var other=b if a==driver else a
    if other!=ride and other.person and other.temper in [1,2] and relative>2.7:release_driver(other,true)

func door_position(d):
 for angle in [-PI*.5,PI*.5,PI,0.]:
  var distance=SIZE[d.i]+.57 if absf(angle)==PI*.5 else Fleet.LENGTH[d.i]+.56
  var q=d.p+g.forward(d.yaw+angle)*distance
  if g.atlas.solid(q,.295) or g.atlas.depth(q)>.25:continue
  return q
 return d.p

func abandon(h):
 if h.has("ride"):
  var car=h.ride
  car.reserved=false
  if is_instance_valid(car.ob) and car!=driver:Fleet.door(car.ob,0.)
  h.erase("ride")
 h.erase("boarding")
 h.t=g.atlas.point(g.atlas.nearest(h.p))


func workshop():
 if g.east or g.craft or g.afloat or g.job>=0 or ride:return -1
 for room in g.a.plan.workrooms:
  var local=(g.p-Vector2(room[0],room[1])).rotated(room[2])
  if driver:
   if absf(local.x)<3.2 and absf(local.y-room[3])<4.3:return int(room[4])
  elif absf(local.x)<1.78 and absf(local.y)<room[3]-.16:return int(room[4])
 return -1

func service():
 var id=workshop()
 if id<0:return
 if driver:
  if absf(speed)>1.:g.note("停穩先可以維修");return
  driver.health=0.
  Fleet.dent(g,driver)
  driver.health=100.
  g.pay(480)
  g.note("已修復車身同燈具　−₹480")
  return
 g.data.workshops=int(g.data.workshops)|(1<<id)
 g.vitals[1]=100.
 g.vitals[3]=minf(100.,g.vitals[3]+21.)
 g.pay(25)
 g.gesture="eat"
 g.length=1.7
 g.note("工場飲茶休息　−₹25　已訪 %d / 12"%g.atlas.count(g.data.workshops))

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
 d.reserved=rest or angry
 d.route=d.target
 d.target=""
 d.speed=0.
 d.person=null
 if d.has("beam"):d.beam.visible=false
 person.reparent(g.city)
 var h=resident(person,"")
 h.ride=d
 h.from_seat=person.position
 h.s=door_position(d)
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
 if not is_instance_valid(d.ob) or d.ob.is_queued_for_deletion() or d.person:
  abandon(h)
  return false
 if h.transfer>0:
  h.transfer=maxf(0.,h.transfer-dt)
  var u=1.-h.transfer/.78
  if driver!=d:Fleet.door(d.ob,sin(PI*u))
  h.ob.position=h.from_seat.lerp(g.a.at(h.s),smoothstep(.08,.96,u))+Vector3.UP*(.19*sin(PI*u))
  Fleet.sit(h.ob,d.i,g.time,0.,0.,false,1.-u)
  return true
 if not h.rejoin or d==driver:
  abandon(h)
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
 var dest=door_position(d)
 if h.cool< -18.:
  abandon(h)
  return false
 if h.p.distance_to(dest)>.52:
  var before=h.p
  var delta=h.p.direction_to(dest)*2.1*dt
  var q=g.atlas.slide(h.p,delta,.27)
  if q.distance_squared_to(before)<.000001 or g.atlas.depth(q)>.25:
   q=g.atlas.slide(h.p,delta.orthogonal(),.27)
  if g.atlas.depth(q)<.25:h.p=q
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
 if d.overturned!=0.:
  speed=0.
  axis=Vector2.ZERO
 if d.has("beam"):d.beam.visible=(g.night or g.raining) and d.health>=68.
 var modded=upgraded()
 var before=speed
 var m=Fleet.MASS[i]
 var throttle=-axis.y if seated<=0 else 0.
 var push=[3570.,9410.,22900.,3180.,557.][i]
 if i==4:push*=(1.26 if modded else 1.)*(.89+absf(sin(d.spin*.41))*.22)
 var brake=signf(throttle)*signf(speed)<0
 d.braking=brake
 var grip=Fleet.TIRES[i]*(.67 if g.raining else 1.)*d.grip
 if modded and i==3:grip*=1.064
 if not brake:push=minf(push,grip*m*10.)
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
 skid=maxf(0.,skid-dt)
 if skid<=0. and absf(speed)>8. and (brake or absf(lat)>grip*9.3):
  skid=1.51
  g.music.fx("skid")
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
   if delta.length_squared()>0.:
    var tangent=Vector2(delta.x,0.) if absf(delta.x)<absf(delta.y) else Vector2(0.,delta.y)
    if not g.atlas.solid(end-delta+tangent,SIZE[i]):g.p=g.atlas.slide(g.p,tangent,SIZE[i])
   speed=0.
 else:g.p=q
 d.p=g.p
 d.yaw=g.yaw
 d.speed=speed
 Fleet.suspend(g,d,dt,(speed-before)/maxf(dt,.001),lat,modded)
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
 Fleet.passenger_door(ride.ob,sin(PI*u))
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
  Fleet.passenger_door(ride.ob,0.)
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


# Twelve minutes per daily cycle, with individual shifts and explicit night override.
var favour={}
func routine(h):
 var role=h.ob.get_meta("cast")
 if not h.has("home"):
  h.home=g.atlas.nearest(h.s)
  h.shift=randf_range(-1.08,1.08)
  h.temper=randi_range(0,4)
  h.visits=randi_range(0,11)
 var hour=fposmod((20. if g.night else 8.)+g.time/30.+h.shift,24.)
 var plan=Wardrobe.routine(role,hour,h.home,g.raining)
 h.visits+=1
 var near=g.atlas.nearest(h.p)
 var goal=plan[0]
 var here=g.atlas.point(near)
 h.activity=Wardrobe.SOCIAL[h.visits%Wardrobe.SOCIAL.size()]
 h.pause=randf_range(.48,1.61)
 h.s=h.p
 if near==goal:
  h.pause=randf_range(4.,9.)
  if h.visits%3!=0:h.activity=plan[1]
  h.t=here+Vector2.from_angle(h.phase+h.visits)*randf_range(1.35,3.5)
  if g.atlas.solid(h.t) or g.atlas.depth(h.t)>.22:h.t=here
  return
 var path=g.atlas.paths.get_point_path(g.atlas.ids.find(near),g.atlas.ids.find(goal))
 var next=path[1] if path.size()>1 else here
 var side=here.direction_to(next).orthogonal()
 h.t=next+side*(1.67+.31*h.temper)*(-1 if role%2 else 1)
 if g.atlas.solid(h.t) or g.atlas.depth(h.t)>.23:h.t=next
 # Occasionally share a taxi. The original pedestrian stays in the same seat until arrival.
 if role not in Wardrobe.LICENCE and role not in [23,27] and randf()<.35:
  for d in cars:
   if d==driver or d==ride or not d.person or d.guest or d.i not in [0,1,4] or d.speed>1. or d.p.distance_to(h.p)>2.8:continue
   h.taxi=d
   h.travelled=0.
   h.trip_to=g.atlas.point(goal)
   d.guest=h.ob
   h.ob.reparent(d.ob)
   h.ob.position=Fleet.anchor(h.ob,d.i,true)
   h.ob.rotation=Vector3.ZERO
   Fleet.sit(h.ob,d.i,g.time,0.,0.,true)
   break

func passenger(h,dt):
 var d=h.taxi
 h.travelled+=dt
 h.p=d.p
 if d.person and d!=driver and h.travelled<22. and h.p.distance_to(h.trip_to)>5.:return
 if d.person and d.speed>1. and d!=driver:
  d.dropoff=1.3
  return
 h.p=door_position(d)
 h.ob.reparent(g.city)
 h.ob.position=g.a.at(h.p)
 h.ob.rotation=Vector3.ZERO
 h.t=g.atlas.point(g.atlas.nearest(h.p))
 h.erase("taxi")
 d.guest=null

func nearby_person():
 if driver or ride or g.afloat or g.craft or g.east:return null
 var nearest=null
 var distance=3.2
 for h in people:
  if h.dead or h.has("taxi") or h.get("onboard",false) or not h.ob.visible:continue
  if h.has("ride") and not h.angry:continue
  var r=g.p.distance_to(h.p)
  if r>=distance:continue
  distance=r
  nearest=h
 return nearest

func talk():
 if g.job>=0 or driver or ride or g.craft or g.afloat or g.east:return
 if not favour.is_empty():
  if g.p.distance_to(favour.to)>4.:
   g.note(favour.title+"　跟住金線到目的地")
   return
  if not favour.collected:
   favour.collected=true
   favour.to=favour.client.p
   g.pay(favour.price)
   g.note("已代購　−₹%d　返去搵委託人"%favour.price)
   return
  var client=favour.client
  client.pause=2.
  client.activity="bow"
  client.run=0.
  g.data.favours=int(g.data.get("favours",0))+1
  g.pay(0)
  g.vitals[3]=minf(100.,g.vitals[3]+28.)
  g.music.fx("chime")
  g.note("委託完成　理智 +28　累計 %d 次"%g.data.favours)
  favour.clear()
  return
 var h=nearby_person()
 if not h:
  g.note("行近路人再按 I")
  return
 if h.down>0:
  h.down=minf(h.down,.74)
  g.pay(320)
  if plates==1:clear_heat()
  g.note("已安排急救　−₹320")
  return
 if h.has("ride"):
  h.cool=0.
  h.angry=false
  g.pay(600)
  g.note("賠償車損　司機準備返車　−₹600")
  return
 var role=h.ob.get_meta("cast")
 if role in [23,27]:
  if plates:settle()
  else:g.note("巡警　Sion 車站按 E 搭夜車，J 揀火車跑酷")
  return
 var request=["tea","幫手買奶茶",30]
 if role in [4,9,12,13,20,21]:request=["mill","代領工場物料",155]
 elif role in [18,19,11,24,26]:request=["station","代買火車票",220]
 elif role in [2,6,22,25]:request=["sion","到診站取藥",90]
 if h.p.distance_to(g.atlas.point(request[0]))<9.:request=["bazaar","到市集領包裹",80]
 favour={"client":h,"to":g.atlas.point(request[0]),"title":request[1],"price":request[2],"collected":false,"remaining":160.}
 h.ob.rotation.y=g.angle(h.p.direction_to(g.p))
 h.activity="point"
 h.pause=3.
 g.objective=-1
 g.note(request[1]+"　跟住金線到埗按 I")

func update_favour(dt):
 if favour.is_empty():return
 var h=favour.client
 favour.remaining-=dt
 if favour.remaining<=0. or h.dead or h.down>0. or h.has("ride") or h.has("taxi") or (h.get("job","")=="serve" and not h.stand.visible):
  favour.clear()
  g.note("委託中止")
 elif favour.collected:favour.to=h.p

