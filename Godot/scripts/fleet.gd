extends RefCounted
const Motion=preload("motion.gd")
const MASS=[432.,1180.,5250.,247.,173.]
const TRACK=[1.29,1.56,1.78,.37,1.08]
const WHEELBASE=[1.83,2.59,3.61,1.575,1.83]
const LENGTH=[1.4,2.17,2.91,1.14,1.34]
const WIDTH=[.766,.944,1.085,.435,.709]
const HEIGHT=[1.96,1.73,3.02,1.25,1.96]
const RADIUS=[.249,.314,.46,.328,.335]
const SEAT=[Vector3(0,.79,-.21),Vector3(.39,.548,-.22),Vector3(.39,.919,-1.39),Vector3(0,.846,.18),Vector3(0,.972,-.156),Vector3(0,.758,.143),Vector3(0,.454,.11),Vector3(.662,1.533,-6.12)]
const RIDER=[12,18,4,24,16]
const TIRES=[.85,.96,.83,1.09,.76]
const COM=[.81,.52,1.17,.68,.87]

static func anchor(person,i,guest=false):
 var seat=SEAT[i]
 if guest:seat=Vector3(-.24,.71,.81) if i in [0,4] else Vector3(-.342,.591,.781)
 return seat+Vector3.UP*(.08-.94*person.get_meta("rig").root.scale.y)

static var sockets={}
static func setup(info):
 for i in 8:
  var points={}
  for node in info.sections[["auto","taxi","truck","bike","cycle","jet","boat","coach"][i]]:
   if node.id<0:points[node.name]=Vector3(node.m[12],node.m[13],node.m[14])
  sockets[i]=points

static func sit(person,i,t,steer=0.,pedal=0.,guest=false,amount=1.,leaving=false,pressure=0.):
 var transient=amount<.999 or leaving
 var style=("alight" if leaving else "board") if transient else ("passenger" if guest else "drive")
 var phase=clampf(1.-amount if leaving else amount,0.,.999) if transient else fposmod(t*.53,1.)
 Motion.pose(person,t,1.,style,phase)
 var b=person.get_meta("rig")
 var performance=[]
 for joint in Motion.joints:performance.append(b[joint].quaternion)
 b.body.position.y=0.
 var riding=i in [3,4,5] and not guest
 b.chest.rotation=Vector3(-.26 if riding else -.054,steer*.088,-steer*.072)
 b.neck.rotation=Vector3(.12 if riding else .037,-steer*.34,sin(t*1.76)*.012)
 for side in 2:
  var s=side*2.-1.
  var n=str(side)
  var cycle=sin(pedal+PI*side) if i==4 and not guest else 0.
  b["leg"+n].rotation=Vector3((1.03 if riding else 1.43)+cycle*.39,0.,s*(.32 if riding else .056))
  b["knee"+n].rotation=Vector3((-1.64 if riding else -1.32)-cycle*.39,0.,0.)
  b["ankle"+n].rotation.x=.46 if riding else -.03
  b["arm"+n].rotation=Vector3((.144 if guest else (.63 if riding else .41))-.16*s*steer,s*.067,s*.043)
  b["elbow"+n].rotation=Vector3(1.13 if guest else (1.026 if riding else 1.32),-s*.28,-s*.084)
  b["wrist"+n].rotation=Vector3(-.28,0,s*.19)
  if not guest and sockets.has(i) and sockets[i].has("grip"+n):
   var hand=sockets[i]["grip"+n]-anchor(person,i)
   var shoe=sockets[i]["foot"+n]-anchor(person,i)
   if i in [1,2,7]:
    var rim=Vector3(s*.162,0.,0.)
    hand+=rim.rotated(Vector3(0,.37,1).normalized(),-steer*2.)-rim
   elif i in [0,3,4,5]:
    var hub=Vector3(0.,1.084,-.515) if i==3 else Vector3(0.,1.06,-.719)
    if i==5:hub=Vector3(0,.991,-.396)
    hand=hub+(hand+anchor(person,i)-hub).rotated(Vector3.UP,-steer)-anchor(person,i)
   elif i==6:
    var hub=Vector3(s*.663,.42,.329)
    hand=hub+Vector3(-s*.138,.118,.336).rotated(Vector3.UP,s*steer)-anchor(person,i)
   else:hand.z+=s*steer*.26
   if i in [1,2] and side==1:
    shoe+=Vector3(-.129 if pressure<0 else 0.,-.033*absf(pressure),-.047*absf(pressure))
   if i==4:shoe+=Vector3(0,s*.106,0).rotated(Vector3.RIGHT,pedal)
   Motion.grip(b,side,amount*.79)
   var aim=hand/b.root.scale+Vector3(0.,-.036,.073)
   var local=b.chest.transform.affine_inverse()*(b.body.transform.affine_inverse()*aim)
   Motion.reach(b["arm"+n],b["elbow"+n],b["wrist"+n],local,Vector3(s*.37,-1.,.36),.98)
   Motion.reach(b["leg"+n],b["knee"+n],b["ankle"+n],b.body.transform.affine_inverse()*(shoe/b.root.scale+Vector3(0.,.097,.082)),Vector3(s*.22,.24,-1.),.93)
 if transient:
  var swing=sin(PI*amount)
  b.chest.rotation.y+=(.44 if guest else -.44)*swing
  b.chest.rotation.x-=.28*swing
  b.neck.rotation.y+=(-.42 if leaving else .25)*swing
 for j in Motion.joints.size():
  var node=b[Motion.joints[j]]
  var w=smoothstep(.32,.97,amount) if transient else 1.
  if j in [1,2]:w*=.64
  if guest and j in [5,6,7,8,9,10]:w*=.28
  node.quaternion=performance[j].slerp(node.quaternion,w)
  b.skeleton.set_bone_pose_rotation(b.bindings[j],node.quaternion)
 Motion.cloth(b)
 b.skeleton.set_bone_pose_position(1,Vector3.ZERO)

static func occupant(a,ob,i,role=-1,guest=false):
 var id=role
 if id<0:id=[2,13,18,19,20,21,26].pick_random() if guest else RIDER[i]
 var person=a.make(ob,"man"+str(id))
 person.position=anchor(person,i,guest)
 sit(person,i,0.,0.,0.,guest)
 return person

static func init_car(g,d):
 var i=d.i
 var r=d.ob.get_meta("rig")
 d.tyres=[]
 d.axles=[]
 d.grip=1.
 d.overturned=0.
 d.braking=false
 d.reserved=false
 d.impact=Vector2.ZERO
 d.last_crash=-1.
 d.rest=[]
 for j in 4:
  if r.has("wheel"+str(j)):
   var w=r["wheel"+str(j)]
   d.axles.append({"omega":0.,"y":0.,"v":0.,"load":0.,"spin":0.})
   d.tyres.append(w)
   d.rest.append(w.position)
 d.spin=0.
 d.crank=0.
 d.force=0.
 d.handbrake=false
 d.throttle=0.
 d.reverse_delay=0.
 d.modified=false
 d.pivoting=false
 if r.has('kit'):r.kit.visible=false
 d.person=null
 d.guest=null
 d.temper=randi_range(0,4)
 d.anger=0.
 d.steer=0.
 d.rate=0.
 d.slip=0.
 d.heave=0.
 d.bounce=0.
 d.roll=0.
 d.sway=0.
 d.pitch=0.
 d.nose=0.
 d.tip=0.
 d.route=d.target
 if i!=4:
  var beam=SpotLight3D.new()
  beam.light_color=Color("ffe6bb")
  beam.light_energy=4.
  beam.spot_range=21.
  beam.spot_angle=29.
  beam.position=Vector3(0.,[.756,.736,1.22,.926,.8][i],-LENGTH[i]-.087)
  beam.rotation.x=-.121
  beam.visible=false
  d.ob.add_child(beam)
  d.beam=beam
 if d.target!="":
  d.person=occupant(g.a,d.ob,i)
  if i in [0,1,4] and randf()<.61:d.guest=occupant(g.a,d.ob,i,-1,true)
  if d.temper==1:d.limit*=1.43
  elif d.temper==0:d.limit*=.77

static func modify(d,on):
 d.modified=on
 var r=d.ob.get_meta("rig")
 if r.has("kit"):r.kit.visible=on
 if d.i==0:
  for j in d.rest.size():
   d.tyres[j].position.x=d.rest[j].x*(1.17 if on else 1.)
   r["strut"+str(j)].position.x=d.rest[j].x*(1.17 if on else 1.)*.84

static func width(d):
 var half=WIDTH[d.i]
 if d.get("modified",false) and d.i==0:half=.838
 if d.get("modified",false) and d.i==3:half=.486
 if absf(d.get("roll",0.))>.34 and d.i!=3:
  half=maxf(half,HEIGHT[d.i]*absf(sin(d.roll))*.5)
 return half

static func body_center(d):
 var right=Vector2(cos(d.yaw),-sin(d.yaw))
 return d.p-right*(HEIGHT[d.i]*sin(d.roll)*.5 if d.i!=3 and absf(d.get("roll",0.))>.34 else 0.)

static func touches(d,point,padding):
 var delta=point-body_center(d)
 var axis=Vector2(-sin(d.yaw),-cos(d.yaw))
 return absf(delta.cross(axis))<width(d)+padding and absf(delta.dot(axis))<LENGTH[d.i]+padding

static func blocked(atlas,d,at,heading):
 var half=Vector2(width(d),LENGTH[d.i])+Vector2.ONE*.01
 var shift=body_center(d)-d.p
 var steps=maxi(1,ceili(at.distance_to(d.p)/.25))
 for j in range(1,steps+1):
  if atlas.blocked_box(d.p.lerp(at,float(j)/steps)+shift,heading,half):return true
 return false

static func controls(d,dt):
 var rig=d.ob.get_meta("rig")
 if rig.has("steering"):
  rig.steering.quaternion=Quaternion(Vector3(0,.37,1).normalized(),-d.steer*2.)
 if rig.has("handle"):rig.handle.rotation.y=-d.steer
 if rig.has("crank"):
  d.crank=fposmod(d.crank+dt*d.speed/RADIUS[d.i]*(.54 if d.modified else .41),TAU)
  rig.crank.rotation.x=d.crank
  for j in 2:
   var s=j*2.-1.
   rig["pedal"+str(j)].position=rig.crank.position+Vector3(s*.18,s*.106,0.).rotated(Vector3.RIGHT,d.crank)

static func reset_wheels(d):
 d.force=0.
 for wheel in d.axles:wheel.omega=0.

static func door(ob,amount):
 var rig=ob.get_meta("rig")
 if rig.has("doorR"):rig.doorR.rotation.y=smoothstep(0.,1.,amount)*1.21

static func passenger_door(ob,amount):
 var rig=ob.get_meta("rig")
 if rig.has("rearL"):rig.rearL.rotation.y=-smoothstep(0.,1.,amount)*1.11

static func wheels(ob,i,spin,steer):
 var r=ob.get_meta("rig")
 if r.has("handle"):r.handle.rotation.y=-steer
 if r.has("steering"):r.steering.quaternion=Quaternion(Vector3(0,.37,1).normalized(),-steer*2.)
 for j in 8:
  var name="wheel"+str(j)
  if not r.has(name):break
  r[name].rotation=Vector3(-spin,-steer if j<(2 if i in [1,2] else 1) else 0.,0.)

static func suspend(g,d,dt,accel,lateral,modded):
 var i=d.i
 var base=g.a.ground(d.p)
 var f=g.forward(d.yaw)
 var side=Vector2(-f.y,f.x)
 var count=d.rest.size()
 var track=TRACK[i]*(1.17 if i==0 and modded else 1.)
 var sprung=MASS[i]*.88
 var unsprung=(MASS[i]-sprung)/count
 var k=sprung/count*[172.,196.,134.,214.,166.][i]
 if modded and i==2:k*=.76
 var damper=1.33*sqrt(k*sprung/count)
 var tyre_k=unsprung*3260.
 var tyre_c=unsprung*28.
 var total=MASS[i]*9.81
 var levels=[]
 for p in d.rest:
  var at=d.p+side*p.x-f*p.z
  levels.append(clampf(g.a.ground(at)-base,-.23,.23)+.009*sin(at.x*2.67+at.y*3.)+.004*sin(at.y*9.1))
 var steps=maxi(1,ceili(dt*150.))
 var step=dt/steps
 var rig=d.ob.get_meta("rig")
 for sub in steps:
  var vertical=0.
  var roll_m=0.
  var pitch_m=0.
  var load=0.
  var drive_m=0.
  var longitudinal=0.
  var inner=0.
  for j in count:
   var x=d.rest[j].x*track/TRACK[i]
   var z=d.rest[j].z
   var wheel=d.axles[j]
   var body_y=d.heave+x*sin(d.roll)-z*sin(d.pitch)
   var body_v=d.bounce+x*d.sway-z*d.nose
   var travel=wheel.y-body_y
   var spring=travel*k+(wheel.v-body_v)*damper
   spring+=(travel-clampf(travel,-.137,.121))*k*4.
   spring=clampf(spring,-total/count*2.,total/count*3.)
   # Vertical hub inertia plus rubber compliance. A tire may push, never pull the road.
   var normal=clampf(total/count+tyre_k*(levels[j]-wheel.y)-tyre_c*wheel.v,0.,total)
   wheel.v+=step*(normal-total/count-spring)/unsprung
   wheel.y=clampf(wheel.y+wheel.v*step,-.39,.46)
   wheel.load=normal
   load+=normal
   vertical+=spring
   roll_m+=spring*x
   pitch_m-=spring*z
   var surface_speed=d.speed-d.rate*x
   if x*lateral>0.:inner+=normal
   var radius=RADIUS[i]
   var inertia=unsprung*radius*radius*.74
   var friction=normal*TIRES[i]*(.67 if g.raining else 1.)
   var lateral_use=clampf(absf(lateral)*MASS[i]/maxf(1.,total*TIRES[i]),0.,.94)
   var capacity=friction*sqrt(1.-lateral_use*lateral_use)
   # Driven axle torque enters the hub. Only its contact reaction pushes the chassis.
   var driven=(j<2 if i==1 else j>=(2 if i==2 else 1))
   var powered=2. if i!=3 else 1.
   var torque=0.
   if d==g.street.driver and d.overturned==0.:
    if d.handbrake:
     var rears=1 if i==3 else 2
     if j>=count-rears:torque=d.force*radius/rears
    elif d.braking:
     var lock_ratio=1.-absf(wheel.omega*radius)/maxf(.1,absf(surface_speed))
     var relief=.38 if i in [1,2] and absf(surface_speed)>3. and lock_ratio>.19 else 1.
     torque=d.force*radius*relief/count
    elif driven:torque=d.force*radius/powered
   var free=wheel.omega+step*torque/inertia
   var slip=free*radius-surface_speed
   var reaction=clampf(slip/(step*(radius*radius/inertia+1./MASS[i])+.00008),-capacity,capacity)
   wheel.omega=clampf(free-step*reaction*radius/inertia,-128.,168.)
   if d.braking and wheel.omega*surface_speed<0.:wheel.omega=0.
   if d==g.street.driver and d.force==0. and absf(d.speed)<.04 and absf(wheel.omega)<.4:wheel.omega=0.
   wheel.spin=fposmod(wheel.spin+wheel.omega*step,TAU)
   longitudinal+=reaction
   if normal>0.:drive_m+=minf(normal,total/count*1.32)
  if d==g.street.driver and d.overturned==0.:
   var previous=d.speed
   d.speed+=step*longitudinal/MASS[i]
   if d.force==0.:d.speed=move_toward(d.speed,0.,step*(1.4+.0051*d.speed*d.speed))
   if d.braking and previous*d.speed<=0.:
    d.speed=0.
    reset_wheels(d)
   accel=(d.speed-previous)/step
  d.grip=clampf(drive_m/total,.18,1.05)
  d.bounce+=vertical/sprung*step
  d.heave=clampf(d.heave+step*d.bounce,-.22,.27)
  var arm=COM[i]
  var pitch_i=sprung*WHEELBASE[i]*WHEELBASE[i]*.36
  d.nose+=step*((pitch_m+sprung*arm*clampf(accel,-14.,11.))/pitch_i-3.*d.nose)
  d.pitch=clampf(d.pitch+step*d.nose,-.21,.21)
  if i==3:
   d.sway+=step*((-atan(lateral/9.81)*.84-d.roll)*71.-d.sway*11.)
  elif d.pivoting:
   var sign_roll=signf(d.roll) if absf(d.roll)>.001 else signf(d.sway)
   var edge=track*.5
   var angle=absf(d.roll)
   var arm_x=edge*cos(angle)-arm*sin(angle)
   var arm_y=arm*cos(angle)+edge*sin(angle)
   var moment=sign_roll*lateral*arm_y-9.81*arm_x
   var inertia_roll=arm*arm+edge*edge+track*track*.16
   d.sway+=(sign_roll*moment/inertia_roll-1.33*d.sway)*step
   d.roll+=step*d.sway
   var contact_angle=PI*.5-atan2(WIDTH[i]-edge,HEIGHT[i])
   if d.roll*sign_roll<=.012 and d.sway*sign_roll<0.:
    d.pivoting=false
    d.roll=0.
    d.sway*=.26
   elif absf(d.roll)>=contact_angle:
    d.roll=sign_roll*contact_angle
    d.sway*=-.19
    if d.overturned==0.:
     d.overturned=sign_roll
     d.health=maxf(1.,d.health-17.)
     g.music.fx("crash")
     g.note("翻側　按 Backspace 扶正，或者 F 落車")
    reset_wheels(d)
  else:
   var roll_i=sprung*track*track*.45
   d.sway+=step*((roll_m+sprung*arm*lateral)/roll_i-3.4*d.sway)
   if d==g.street.driver and i in [0,2,4] and absf(d.speed)>3. and lateral*d.roll>0. and inner<total*.055 and absf(lateral)*arm>9.81*track*.5:
    d.pivoting=true
    g.note("內輪離地　收油回軚")
  if not d.pivoting:d.roll=clampf(d.roll+step*d.sway,-.97,.97)
 if d.overturned!=0.:
  d.rate=0.
  d.slip=0.
  d.speed=0.
  d.heave=0.
 d.ob.rotation=Vector3(d.pitch,d.yaw,d.roll)
 d.ob.position=g.a.at(d.p,d.heave+(track*.5*absf(sin(d.roll)) if d.pivoting else maxf(0.,absf(d.roll)-.23)*track*.38))
 d.spin=fposmod(d.spin+d.speed*dt/RADIUS[i],TAU)
 controls(d,dt)
 for j in count:
  var p=d.rest[j]
  var w=d.axles[j]
  var off=clampf(w.y-d.heave-p.x*sin(d.roll)+p.z*sin(d.pitch),-.151,.141)
  var leading=j<(2 if i in [1,2] else 1)
  var turn=atan(tan(d.steer)/(1.-p.x*tan(d.steer)/WHEELBASE[i])) if leading else 0.
  d.tyres[j].rotation=Vector3(-w.spin,-turn,0.)
  d.tyres[j].position.y=p.y+off
  rig["strut"+str(j)].scale.y=1.-off/.33
 for name in ["stop0","stop1"]:
  if rig.has(name):rig[name].visible=d.braking

static func overlap(a,b):
 var delta=body_center(b)-body_center(a)
 if delta.length_squared()>42.:return Vector2.ZERO
 var f=Vector2(-sin(a.yaw),-cos(a.yaw))
 var t=Vector2(-sin(b.yaw),-cos(b.yaw))
 var least=INF
 var direction=Vector2.ZERO
 for axis in [f,f.orthogonal(),t,t.orthogonal()]:
  var ra=absf(axis.dot(f))*LENGTH[a.i]+absf(axis.cross(f))*width(a)
  var rb=absf(axis.dot(t))*LENGTH[b.i]+absf(axis.cross(t))*width(b)
  var depth=ra+rb-absf(axis.dot(delta))
  if depth<=0.:return Vector2.ZERO
  if depth<least:
   least=depth
   direction=axis if axis.dot(delta)>=0. else -axis
 return direction*(least+.003)

static func contact(a,b):
 return overlap(a,b)!=Vector2.ZERO


static func dent(g,d,side=0.,nose=1.):
 var rig=d.ob.get_meta("rig")
 var zone=4 if absf(side)>absf(nose) else (2 if nose<0 else 0)
 for key in ["chassis","lamps","glass","bumper","doorR","doorL","rearL","rearR"]:
  if not rig.has(key):continue
  var panel=rig[key]
  for j in panel.get_blend_shape_count():
   if d.health<=0.:
    panel.set_blend_shape_value(j,0.)
   elif j==zone or j==zone+1:
    var scale=1. if absf(side)<.24 or (side>0.)==(j%2==1) else (.0 if zone==4 else .28)
    var damage=scale*clampf((100.-d.health)/68.,0.,1.)
    panel.set_blend_shape_value(j,maxf(damage,panel.get_blend_shape_value(j)))
 if zone==0 and d.health>0 and rig.has("bumper"):
  rig.bumper.position.z+=.075
  rig.bumper.rotation.z+=randf_range(-.11,.11)
  if d.health<49 and rig.bumper.visible:
   var loose=rig.bumper.duplicate()
   g.city.add_child(loose)
   loose.global_transform=rig.bumper.global_transform
   rig.bumper.visible=false
   var tween=g.create_tween()
   tween.tween_property(loose,"position",g.a.at(d.p+Vector2.from_angle(d.yaw)*1.87,.08),.41)
   tween.tween_interval(6.)
   tween.tween_callback(loose.queue_free)
 if zone==0 and d.health<68 and rig.has("lamps"):rig.lamps.visible=false
 if d.health<=0:
  if d!=g.street.driver:
   d.health=100.
   d.speed=0.
   d.wait=0.
  if rig.has("lamps"):rig.lamps.visible=true
  if rig.has("bumper"):
   rig.bumper.position.z=-[1.309,2.08,2.8][d.i]
   rig.bumper.rotation.z=0.
   rig.bumper.visible=true
