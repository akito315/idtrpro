extends RefCounted
static var clips={}
static var contacts={}
static var joints=[]
static var moves=[]
static func setup(info,delivery={}):
 moves=info.clips.keys()
 preload("hero_delivery.gd").integrate(info,delivery)
 joints=info.order
 clips=info.clips
 contacts=info.contacts
 # Convert once per shared clip. Shortest-arc interpolation avoids wrap at the crawl recovery.
 for clip in clips.values():
  for row in clip:
   for i in joints.size():
    var r=row[i+1]
    # Blender intrinsic YXZ is composed Z * X * Y in the export basis.
    row[i+1]=(Quaternion(Vector3.BACK,r[2])*Quaternion(Vector3.RIGHT,r[0])*Quaternion(Vector3.UP,r[1])).normalized()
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
 elif style=="swim":
  u=phase
  low="tread"
  blend=clampf(power,0.,1.)
 elif style in ["drive","passenger","board","alight","tread","bank","jump","fall","recover","eat","smoke","shield"]:u=phase
 elif style=="spar" and id==0:u=phase
 elif style=="repair":u=t/5.17
 elif style=="carry":u=clampf((1.72-maxf(0.,person.get_meta("rig").get("talk_until",t)-t))/1.72,0.,.999)
 elif style=="dance_break":u=t
 elif style in ["dance","counter","evade"]:u=t*.5
 var b=person.get_meta("rig")
 # The two sides of a blend may have different frame counts. Sample each at its own rate.
 var take=clips.get(style+"_"+str(id),clips[style])
 var once=style in ["jump","fall","recover","eat","smoke","board","alight","bank"] or (style=="spar" and id==0)
 var cursor=clampf(u,0.,1.) if once else fposmod(u,1.)
 var sample=cursor*(take.size()-1)
 var j=mini(int(sample),take.size()-2)
 var part=sample-j
 var first=take[j]
 var second=take[j+1]
 var base=null
 var mixend=null
 var mixpart=0.
 if low!="":
  var secondary=clips.get(low+"_"+str(id),clips[low])
  var secondary_phase=fposmod(t*.30,1.) if low=="tread" else cursor
  var rest=secondary_phase*(secondary.size()-1)
  var a0=mini(int(rest),secondary.size()-2)
  base=secondary[a0]
  mixend=secondary[a0+1]
  mixpart=rest-a0
 var bob=lerpf(first[0],second[0],part)
 b.body.position.y=lerpf(lerpf(base[0],mixend[0],mixpart),bob,blend) if base!=null else bob
 for i in joints.size():
  var node=b[joints[i]]
  var q=first[i+1].slerp(second[i+1],part)
  if base!=null:q=base[i+1].slerp(mixend[i+1],mixpart).slerp(q,blend)
  node.quaternion=q
 if style=="swim":
  var swing=b.get("swim_turn",0.)
  b.chest.rotation.y+=swing*.32
  b.neck.rotation.y+=swing*.24
  b.chest.rotation.z+=swing*.16*blend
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
 var curve=style+"_"+str(id)
 if not contacts.has(curve):curve=style
 if contacts.has(curve) and person.is_inside_tree() and not b.get("wading",false):
  # Ground support follows the same gait mix as the leg pose.
  var low_key=low+"_"+str(id)
  var other=contacts.get(low_key,contacts.get(low)) if low!="" else null
  plant(b,contacts[curve],j,part,t,style,other,blend,cursor)
 else:b.erase("pins")
 if style in ["phone","eat","smoke"]:
  var target=b.neck.position+Vector3(-.085 if style=="phone" else -.021,.122 if style=="phone" else .063,-.135 if style=="phone" else -.191)
  var weight=.81 if style=="phone" else .60*pow(sin(PI*cursor),2.)
  if id==0 and style!="phone" and clips.has(style+"_0"):
   # With a cleaned clip only correct small near-mouth errors. Don't drag a withdrawn hand back.
   var actual=b.arm0.transform*b.elbow0.transform*b.wrist0.position
   weight*=1.-smoothstep(.035,.16,actual.distance_to(target))
  reach(b.arm0,b.elbow0,b.wrist0,target,Vector3(-.38,-1.,.19),weight)
 for side in 2:
  var flex=.19
  if style in ["run","dance","hang"]:flex=.51
  if style in ["spar","counter","shield","guard"]:flex=.91
  if side==0 and style in ["phone","eat","smoke"]:flex=.65
  grip(b,side,flex)
 performance(person,b,id,style,t)
 b.skeleton.set_bone_pose_position(1,b.body.position)
 for i in joints.size():b.skeleton.set_bone_pose_rotation(b.bindings[i],b[joints[i]].quaternion)

static func grip(b,side,amount):
 var sign=1. if side==0 else -1.
 var k=str(side)
 for name in ["curl"+k,"tips"+k]:
  var joint=b[name]
  joint.rotation.z=amount*sign*(1.09 if name.begins_with("curl") else 1.22)
  b.skeleton.set_bone_pose_rotation(b.skeleton.find_bone(name),joint.quaternion)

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
 var speaking=b.get("talk_until",0.)>t
 if speaking:
  b.neck.rotation.y+=.069*sin(clock*3.)
  b.neck.rotation.x+=.043*sin(clock*5.13)
 var speech=absf(sin(clock*13.1)*cos(clock*4.7)) if speaking or style in ["phone","wave","eat","cheer","point","serve"] else .06
 b.fabric.set_shader_parameter("gaze",Vector2(tanh(sin(clock*1.86)*4.)*.75,speech))
 cloth(b)
 b.fabric.set_shader_parameter("lag",b.hang)
 b.fabric.set_shader_parameter("knee_plane",Vector2(sin(b.leg0.rotation.x),sin(b.leg1.rotation.x))*.407)

static func cloth(b):
 for i in 2:
  var k=b.body.transform*(b["leg"+str(i)].transform*b["knee"+str(i)].position)
  b.fabric.set_shader_parameter("knee_left" if i==0 else "knee_right",k)
  var thigh=b.body.transform*b["leg"+str(i)].position
  var shin=b.body.transform*b["leg"+str(i)].transform*b["knee"+str(i)].transform*b["ankle"+str(i)].position
  b.fabric.set_shader_parameter("hip_left" if i==0 else "hip_right",thigh)
  b.fabric.set_shader_parameter("heel_left" if i==0 else "heel_right",shin)

# Analytic two-link IK. All inputs use the parent of the upper joint as the reference frame.
static func reach(upper,mid,tip,target,pole,weight):
 var line=target-upper.position
 var a=mid.position.length()
 var c=tip.position.length()
 if line.length_squared()<.00001 or weight<.001:return
 var span=clampf(line.length(),absf(a-c)+.001,a+c-.0001)
 var axis=line.normalized()
 var normal=pole.slide(axis).normalized()
 if normal.length_squared()<.001:return
 var along=(a*a+span*span-c*c)/(2.*span)
 var offset=axis*along+normal*sqrt(maxf(0.,a*a-along*along))
 var q=upper.quaternion
 var aim=Quaternion((q*mid.position).normalized(),offset.normalized())*q
 var next=aim.inverse()*(axis*span-offset)
 var joint=Quaternion((mid.quaternion*tip.position).normalized(),next.normalized())*mid.quaternion
 upper.quaternion=q.slerp(aim.normalized(),weight)
 mid.quaternion=mid.quaternion.slerp(joint.normalized(),weight)

static func plant(b,track,index,fraction,clock,style,other=null,blend=1.,cursor=0.):
 var is_hero=b.root.get_parent().get_meta("cast",0)==0
 var locomotion=style in ["walk","run"]
 var previous=b.get("gait","")
 var same_stride=locomotion and previous in ["walk","run"] and is_hero
 if same_stride and b.has("pins"):
  b.gait=style
 if not b.has("pins") or clock<b.clock or absf(clock-b.clock)>.24 or b.get("gait","")!=style:
  b.pins=[null,null]
  b.gait=style
 for side in 2:
  var k=str(side)
  var upper=b["leg"+k]
  var joint=b["knee"+k]
  var foot=b["ankle"+k]
  var support=lerpf(track[index][side],track[index+1][side],fraction)
  if is_hero and other!=null and blend<1.:
   var mix=cursor*(other.size()-1)
   var j=mini(int(mix),other.size()-2)
   support=lerpf(lerpf(other[j][side],other[j+1][side],mix-j),support,blend)
  var world=foot.global_position
  if style=="walk" and is_hero and not clips.has("walk_0") and blend>.99:
   # The Blender walk already contains a heel-to-toe roll on level ground.
   var v=Vector2(world.x,world.z)
   var height=b.floor_sample.call(v)
   if absf(height-b.root.global_position.y)<.003:
    b.pins[side]=null
    continue
  if support<.29:b.pins[side]=null
  if b.pins[side]==null and support>.46:b.pins[side]=world
  if b.pins[side]==null:continue
  var pin=b.pins[side]
  if world.distance_squared_to(pin)>.49:
   b.pins[side]=null
   continue
  var goal=b.root.to_local(pin)
  var toe=b.root.global_basis*Vector3.FORWARD
  var lateral=b.root.global_basis*Vector3.RIGHT
  var q=Vector2(pin.x,pin.z)
  var heading=Vector2(toe.x,toe.z).normalized()
  var across=Vector2(lateral.x,lateral.z).normalized()
  var pitch=0.
  var bank=0.
  goal.y=.109
  var surface=b.floor_sample.call(q)
  if absf(surface-b.root.global_position.y)<.42:
   var tip=b.floor_sample.call(q+heading*.143)
   var heel=b.floor_sample.call(q-heading*.049)
   var outer=b.floor_sample.call(q+across*.057)
   var inner=b.floor_sample.call(q-across*.057)
   pitch=clampf(atan2(tip-heel,.192),-.38,.38)
   bank=clampf(atan2(outer-inner,.114),-.27,.27)
   var contact=maxf(surface,maxf(tip-sin(pitch)*.143,heel+sin(pitch)*.049))
   goal.y=b.root.to_local(Vector3(pin.x,contact,pin.z)).y+.109
   goal.y=clampf(goal.y,-.086,.36)
  goal.x=clampf(goal.x,-.32,.32)
  goal.z=clampf(goal.z,-.45,.45)
  reach(upper,joint,foot,b.body.transform.affine_inverse()*goal,Vector3((2.*side-1.)*.058,0.,-1.),support)
  var straight=(b.body.quaternion*upper.quaternion*joint.quaternion).inverse()
  var slope=Quaternion(Vector3.RIGHT,pitch)*Quaternion(Vector3.BACK,bank)
  foot.quaternion=foot.quaternion.slerp(straight*slope,.96*support)
