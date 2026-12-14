extends RefCounted
static var clips={}
static var joints=[]
static var moves=[]
static func setup(info):
 joints=info.order
 clips=info.clips
 moves=clips.keys()
 # Convert once per shared clip. Shortest-arc interpolation avoids wrap at the crawl recovery.
 for clip in clips.values():
  for row in clip:
   for i in joints.size():
    var r=row[i+1]
    row[i+1]=Quaternion.from_euler(Vector3(r[0],r[1],r[2]))
static func pose(person,t,power=1.,style="walk",phase=0.):
 var id=person.get_meta("cast",0)
 var pace=[1.,.92,.83,1.15,1.06,1.01,.72,1.17,1.09,.91,1.,1.04,.9,.98,.85,.81,1.09,.9,1.01,1.15,.95,.97,.77,1.03,1.13,.96,1.04,1.07][id]
 var u=t*.5*pace
 var blend=1.
 var low=""
 if style=="walk":
  if power<.09:style="idle"
  else:
   u=phase/TAU
   if power>1.:
    low="walk"
    style="run"
    blend=clampf(power-1.,0.,1.)
   elif power<1.:
    blend=power
    low="idle"
 elif style in ["swim","jump","fall","recover","eat","smoke","shield"]:u=phase
 elif style in ["dance","counter","evade"]:u=t*.5
 var b=person.get_meta("rig")
 var sample=fposmod(u,1.)*47.
 var j=int(sample)
 var part=sample-j
 var take=clips.get(style+"_"+str(id),clips[style])
 var first=take[j]
 var second=take[j+1]
 var base=clips.get(low+"_"+str(id),clips[low])[j] if low!="" else null
 var bob=lerpf(first[0],second[0],part)
 b.body.position.y=lerpf(base[0],bob,blend) if base!=null else bob
 for i in joints.size():
  var node=b[joints[i]]
  var q=first[i+1].slerp(second[i+1],part)
  if base!=null:q=base[i+1].slerp(q,blend)
  node.quaternion=q
 if style in ["walk","idle","run"]:
  if id==6:
   b.chest.rotation.x-=.35
   b.neck.rotation.x+=.26
   for a in [b.elbow0,b.elbow1]:a.rotation.x+=.56
  if id!=0 and style=="idle":
   var shift=sin(t*1.32+b.offset)
   b.chest.rotation.z=.018*shift
   b.chest.rotation.y+=.051*sin(t*.73+b.offset)
   b.neck.rotation.y+=.125*sin(t*.81+b.offset)+.035*sin(t*2.07)
   b.neck.rotation.z=.038*shift
   b.arm0.rotation=Vector3(-.099,-.11,-.028)
   b.arm1.rotation=Vector3(-.115,.13,.031)
   b.elbow0.rotation=Vector3(.27,0.,.065)
   b.elbow1.rotation=Vector3(.3,0.,-.067)
   if id==1:
    # Relaxed stance, left thumb at the coat pocket.
    b.neck.rotation.y+=.20
    b.arm0.rotation=Vector3(-.19,-.18,-.133)
    b.elbow0.rotation=Vector3(.74,-.13,.31)
    b.wrist0.rotation=Vector3(-.16,-.1,-.05)
    b.leg1.rotation.z+=.055
   if id in [2,3,13,15,17,21,22]:
    var left=id in [3,13,17]
    var arm=b.arm0 if left else b.arm1
    var elbow=b.elbow0 if left else b.elbow1
    var wrist=b.wrist0 if left else b.wrist1
    var sign=1. if left else -1.
    arm.rotation=Vector3(.19+.018*shift,-.09*sign,-.109*sign)
    elbow.quaternion=Quaternion(Vector3(-sign*.006,-.231,0.).normalized(),Vector3(sign*.125,.038+.009*shift,-.183).normalized())
    wrist.quaternion=elbow.quaternion.inverse()*Quaternion(Vector3.DOWN,Vector3(.65*sign,-.77,-.11).normalized())
    if id==3:b.neck.rotation.y-=.20
  if id in [1,2,3,11,13,15,17,19,21,22]:
   b.hem.rotation=Vector3(-.019+.024*sin(phase),.024*sin(t*1.73),.01*sin(t*.94))
  if id in [5,7,8]:b.chest.rotation.x-=.09
 for k in ["eat","smoke","phone"]:
  if b.has(k):b[k].visible=style==k
 performance(person,b,id,style,t)
 b.contact.visible=style not in ["swim","hang","jump","seat"]
 b.skeleton.set_bone_pose_position(1,b.body.position)
 for i in joints.size():b.skeleton.set_bone_pose_rotation(b.bindings[i],b[joints[i]].quaternion)

# Secondary motion integrates in actor space. Reset across warps, sleep and seek.
static func performance(person,b,id,style,t):
 var clock=t+b.offset
 var dt=t-b.clock
 var at=person.position
 var yaw=person.rotation.y
 if b.clock<0. or dt<0. or dt>.24 or at.distance_squared_to(b.last_pos)>3.:
  b.rate=Vector3.ZERO
  b.hang=Vector3.ZERO
  b.prev_speed=Vector3.ZERO
 elif dt>.0001:
  var speed=((at-b.last_pos)/dt).rotated(Vector3.UP,-yaw).limit_length(7.)
  var turn=wrapf(yaw-b.last_angle,-PI,PI)/dt
  var drag=Vector3(-clampf(turn,-4.,4.)*.013,0.,0.)-speed*.021
  b.rate-=((speed-b.prev_speed)*.14).limit_length(.76)
  b.prev_speed=speed
  var steps=ceili(dt*100.)
  var step=dt/steps
  for j in steps:
   b.rate+=((drag-b.hang)*85.-b.rate*11.)*step
   b.hang=(b.hang+b.rate*step).limit_length(.147)
 b.last_angle=yaw
 b.last_pos=at
 b.clock=t
 var blink=1.-smoothstep(.018,.103,abs(fposmod(clock,3.22+.11*(id%8))-.16))
 var smile=.18*sin(.92*clock)
 var brow=.11*cos(1.57*clock)
 if style in ["wave","cheer","dance","bow"] or (style=="idle" and id in [1,3,11,24,25]):
  smile+=.49+.21*sin(2.*clock)
  brow+=.18
 if style in ["spar","counter","evade","shield","fall","dodge","guard"]:
  brow=-.84
  smile=-.59
 if style=="fall":blink=maxf(blink,.84)
 b.fabric.set_shader_parameter("expression",Vector4(blink,smile,brow,clock))
 b.fabric.set_shader_parameter("lag",b.hang)
 b.fabric.set_shader_parameter("knee_plane",Vector2(sin(b.leg0.rotation.x),sin(b.leg1.rotation.x))*.407)
