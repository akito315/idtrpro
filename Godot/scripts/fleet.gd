extends RefCounted
const Motion=preload("motion.gd")
const MASS=[432.,1180.,5250.,247.,173.]
const TRACK=[1.29,1.56,1.78,.37,1.08]
const WHEELBASE=[1.83,2.59,3.61,1.575,1.83]
const LENGTH=[1.39,2.16,2.88,1.11,1.29]
const RADIUS=[.249,.314,.46,.328,.335]
const SEAT=[Vector3(0,.79,-.21),Vector3(.39,.548,-.22),Vector3(.39,.919,-1.39),Vector3(0,.846,.18),Vector3(0,.972,-.156),Vector3(0,.758,.143),Vector3(0,.454,.11),Vector3(.662,1.533,-6.12)]
const RIDER=[12,18,4,24,16]
const TIRES=[.85,.96,.83,1.09,.76]
const COM=[.81,.52,1.17,.68,.87]

static func anchor(person,i,guest=false):
 var seat=SEAT[i]
 if guest:seat=Vector3(-.24,.71,.81) if i in [0,4] else Vector3(-.342,.591,.781)
 return seat+Vector3.UP*(.08-.94*person.get_meta("rig").root.scale.y)

static func sit(person,i,t,steer=0.,pedal=0.,guest=false,amount=1.):
 Motion.pose(person,t,0.,"seat")
 var b=person.get_meta("rig")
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
 for j in Motion.joints.size():
  var q=b[Motion.joints[j]].quaternion
  b.skeleton.set_bone_pose_rotation(b.bindings[j],Quaternion.IDENTITY.slerp(q,amount))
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
 d.rest=[]
 for j in 4:
  if r.has("wheel"+str(j)):
   var w=r["wheel"+str(j)]
   d.tyres.append(w)
   d.rest.append(w.position)
 d.spin=0.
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
 var contact=MeshInstance3D.new()
 contact.mesh=g.a.contact
 contact.cast_shadow=0
 contact.scale=Vector3(TRACK[i]*1.57,1.,LENGTH[i]*2.57)
 contact.position.y=.044
 contact.visibility_range_end=42.
 d.ob.add_child(contact)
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

static func door(ob,amount):
 var rig=ob.get_meta("rig")
 if rig.has("doorR"):rig.doorR.rotation.y=smoothstep(0.,1.,amount)*1.21

static func wheels(ob,i,spin,steer):
 var r=ob.get_meta("rig")
 for j in 4:
  var name="wheel"+str(j)
  if not r.has(name):break
  r[name].rotation=Vector3(-spin,-steer if j<(2 if i in [1,2] else 1) else 0.,0.)

static func suspend(g,d,dt,accel,lateral,modded):
 var i=d.i
 var ground=g.a.ground(d.p)
 var height=0.
 var fore=0.
 var bank=0.
 var count=d.rest.size()
 var levels=[]
 var f=g.forward(d.yaw)
 var side=Vector2(-f.y,f.x)
 for p in d.rest:
  var at=d.p+side*p.x-f*p.z
  var level=g.a.ground(at)-ground+.009*sin(at.x*2.67+at.y*3.)+.004*sin(at.y*9.1)
  levels.append(level)
  height+=level/count
  fore-=level*signf(p.z)*2./(WHEELBASE[i]*count)
  bank+=level*signf(p.x)*2./(TRACK[i]*count)
 var hz=14. if i==2 else 17.
 if modded and i==2:hz=11.
 var travel=COM[i]*lateral/(9.81*TRACK[i]*(1.19 if modded and i==0 else 1.))
 var roll_target=bank+clampf(travel*.276,-.37,.37)
 if i==3:roll_target=-atan(lateral/9.81)*.78
 if i==0 and absf(travel)>.56:
  roll_target+=signf(travel)*minf(.53,(absf(travel)-.56)*4.2)
  d.tip+=dt
  if d.tip<dt*1.1:g.note("內輪離地　收油回軚")
  if d.tip>.56:
   d.rate*=.31
   d.tip=0.
   d.health=maxf(1.,d.health-11.)
   d.roll=signf(travel)*1.39
   g.street.speed*=.32
   g.music.fx("crash")
 else:d.tip=maxf(0.,d.tip-2.*dt)
 var pitch_target=fore+clampf(accel*COM[i]/WHEELBASE[i]*.026,-.135,.097)
 d.bounce+=((height-d.heave)*hz*hz-1.42*hz*d.bounce)*dt
 d.heave+=d.bounce*dt
 d.nose+=((pitch_target-d.pitch)*94.-d.nose*13.)*dt
 d.pitch+=d.nose*dt
 d.sway+=((roll_target-d.roll)*76.-d.sway*10.)*dt
 d.roll+=d.sway*dt
 d.ob.rotation=Vector3(d.pitch,d.yaw,d.roll)
 d.ob.position=g.a.at(d.p,d.heave+maxf(0.,absf(d.roll)-.23)*TRACK[i]*.36)
 d.spin=fposmod(d.spin+g.street.speed*dt/RADIUS[i],TAU)
 wheels(d.ob,i,d.spin,d.steer)
 for j in count:
  var p=d.rest[j]
  var target=levels[j]-d.heave-p.x*sin(d.roll)+p.z*sin(d.pitch)
  d.tyres[j].position.y=p.y+clampf(target,-.136,.138)

static func contact(a,b):
 # Separating axes of the two moving footprints.
 var delta=b.p-a.p
 if delta.length_squared()>42:return false
 var f=Vector2(-sin(a.yaw),-cos(a.yaw))
 var t=Vector2(-sin(b.yaw),-cos(b.yaw))
 for axis in [f,f.orthogonal(),t,t.orthogonal()]:
  var ra=absf(axis.dot(f))*LENGTH[a.i]+absf(axis.cross(f))*TRACK[a.i]*.53
  var rb=absf(axis.dot(t))*LENGTH[b.i]+absf(axis.cross(t))*TRACK[b.i]*.53
  if absf(axis.dot(delta))>ra+rb:return false
 return true

static func dent(g,d):
 var rig=d.ob.get_meta("rig")
 if rig.has("bumper"):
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
 if d.health<68 and rig.has("lamps"):rig.lamps.visible=false
 if d.health<=0:
  if rig.has("lamps"):rig.lamps.visible=true
  if rig.has("bumper"):
   rig.bumper.position.z=-[1.309,2.08,2.8][d.i]
   rig.bumper.rotation.z=0.
   rig.bumper.visible=true
