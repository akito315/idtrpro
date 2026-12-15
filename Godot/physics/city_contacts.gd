extends Node3D
## Contact bridge for the existing, manually steered v0.11 crowd and fleet.
## Never give the solver and the traffic AI authority over the same transform.
const Policy = preload("contact_policy.gd")
const Fleet = preload("../scripts/fleet.gd")
const Motion = preload("../scripts/motion.gd")
const Actor = preload("actor_controller.gd")
const Hero = preload("city_player.gd")
const Driver = preload("city_driver.gd")
var _hero
func panic_step(dt,axis):
 if not is_instance_valid(_hero):return false
 return _hero.city_step(dt,axis)

func after_walk(dt):
 if is_instance_valid(_hero):_hero.after_walk(dt)

func dispatch(dt):
 var first=get_tree().get_first_node_in_group(Driver.GROUP)
 if first:first._dispatch(dt)

func drive_ai(d,dt,goal,limit,destination):
 if destination!="" and d.target==destination and d.p.distance_to(goal)<12.:return false
 var entry=actors.get(d.ob.get_instance_id())
 if not entry:return false
 return entry.body.step_traffic(dt,goal,limit)

func crash_pair(a,b,direction,relative):
 var first=actors.get(a.ob.get_instance_id())
 var second=actors.get(b.ob.get_instance_id())
 var normal=Vector3(direction.x,0,direction.y)
 var p=(a.ob.global_position+b.ob.global_position)*.5+Vector3.UP*.56
 if first:first.body.city_crash(p,-normal,relative,true)
 if second:second.body.city_crash(p,normal,relative,false)

const Rig = preload("legacy_rig.gd")
var ground_body:StaticBody3D
var game
var actors := {}
var hulls := {}
var tick := 0
var region := false
var arm := SpringArm3D.new()
var _ignore: Array[RID] = []
var _capsule := CapsuleShape3D.new()
var _params := PhysicsTestMotionParameters3D.new()
var _result := PhysicsTestMotionResult3D.new()

func install(g):
 game=g
 name="StreetContacts"
 g.add_child(self)
 _capsule.radius=.35
 _capsule.height=1.75
 _capsule.margin=Policy.GAP
 _params.margin=Policy.GAP
 _params.recovery_as_collision=true
 var lens=SphereShape3D.new()
 lens.radius=.14
 lens.margin=Policy.GAP
 arm.shape=lens
 arm.margin=Policy.GAP
 arm.collision_mask=Policy.ALL
 add_child(arm)

func free_camera():
 if game.cam.get_parent()==arm:
  game.cam.reparent(game,true)
  arm.spring_length=0.

func boom(anchor:Vector3,desired:Vector3,aim:Vector3):
 var camera=game.cam
 if camera.get_parent()!=arm:camera.reparent(arm,true)
 arm.global_position=anchor
 arm.look_at(2.*anchor-desired,Vector3.UP)
 arm.spring_length=anchor.distance_to(desired)
 var owner=game.player
 if game.street.driver:owner=game.street.driver.ob
 elif game.street.travel>0. and game.street.ride:owner=game.street.ride.ob
 elif game.craft:owner=game.craft.ob
 var ignore: Array[RID]=[]
 if actors.has(owner.get_instance_id()):
  ignore.append(actors[owner.get_instance_id()].body.get_rid())
 if ignore!=_ignore:
  _ignore=ignore
  arm.clear_excluded_objects()
  for rid in ignore:arm.add_excluded_object(rid)
 # Cover the first frame and camera turns between spring-arm ticks.
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=arm.shape
 query.transform=Transform3D(Basis.IDENTITY,anchor)
 query.motion=desired-anchor
 query.collision_mask=Policy.ALL
 query.exclude=ignore
 query.margin=Policy.GAP
 var safe=get_world_3d().direct_space_state.cast_motion(query)
 var length=arm.spring_length
 if safe.size()==2:length=maxf(.01,length*safe[0]-.01)
 camera.position=Vector3(0.,0.,length)
 camera.look_at(aim,Vector3.UP)

func _shape(parent,resource,xf):
 var node=CollisionShape3D.new()
 node.shape=resource
 node.transform=xf
 parent.add_child(node)

func _convexes(body,obj):
 # Use the actual Blender parts, shared and cached by mesh resource.
 # Roof, glass, body, bumpers and wheels keep individual collision geometry.
 for child in obj.get_children():
  if not child is MeshInstance3D or not child.mesh or not child.visible:continue
  var key=child.mesh.get_instance_id()
  if not hulls.has(key):
   var size=child.mesh.get_aabb().size
   if size.length()<.24 or minf(size.x,minf(size.y,size.z))<.001:continue
   hulls[key]=child.mesh.create_convex_shape(true,true)
  if hulls[key]:_shape(body,hulls[key],child.transform)
 if body.get_child_count()==0:push_warning("No closed hull on "+str(obj.name))

func _register(obj,kind:String,data,target:Vector3):
 var key=obj.get_instance_id()
 var human=kind in ["hero","person","visitor","officer"]
 if not actors.has(key):
  var body:PhysicsBody3D
  if human:
   if kind=="hero":
    _hero=Hero.new()
    _hero.configure(game)
    body=_hero
   else:body=Actor.new()
   body.external_motion=true
   body.skeleton=obj.get_meta("rig").skeleton
   body.hips_name=&"body"
  elif kind=="car":
   body=Driver.new()
   body.configure(game,data)
   _convexes(body,obj)
  elif kind in ["cart","block","cattle"]:
   body=StaticBody3D.new()
   _convexes(body,obj)
  else:
   body=RigidBody3D.new()
   body.freeze_mode=RigidBody3D.FREEZE_MODE_KINEMATIC
   body.freeze=true
   body.continuous_cd=true
   body.add_to_group("vehicles")
   _convexes(body,obj)
  add_child(body)
  body.collision_mask=Policy.ALL
  body.global_transform=Transform3D(Basis(Vector3.UP,obj.rotation.y),target)
  body.set_meta("key",key)
  actors[key]={"ob":obj,"body":body,"kind":kind,"human":human,"fresh":true,"key":key,"last":tick}
 var item=actors[key]
 item.last=tick
 item.goal=target
 item.data=data
 item.angle=obj.rotation.y
 if kind=="car":item.body.refresh()
 if kind=="cattle":item.body.global_transform=obj.global_transform
 return item

func _collect():
 var s=game.street
 var driving=s.driver or (s.ride and s.travel>0.) or game.craft
 if not driving and s.exiting<=0:
  var pt=game.player.position
  if game.afloat:pt=Vector3(game.p.x,game.a.water(game.p)-.86,game.p.y)
  _register(game.player,"hero",null,pt)
 if game.east:
  for v in game.visitors:_register(v,"visitor",null,v.position)
 else:
  for d in s.cars:_register(d.ob,"car",d,d.ob.position)
  for c in s.cattle:_register(c.ob,"cattle",c,c.ob.position)
  for h in s.people:
   if h.get("onboard",false) or h.has("taxi") or h.get("transfer",0.)>0. or h.get("boarding",0.)>0.:continue
   if h.dead and h.down<=0:continue
   if h.get("job","")=="serve" and not h.stand.visible and h.down<=0:continue
   _register(h.ob,"person",h,game.a.at(h.p))
  for c in s.cops:
   _register(c.ob,"officer" if c.i==2 else ("block" if c.i==4 else "patrol"),c,c.ob.position)
  for cart in game.carts:
   if cart.visible:_register(cart,"cart",null,cart.position)
 for d in game.moorings:
  if d.east==game.east:_register(d.ob,"boat",d,d.ob.position)

func _contact(item,other,point):
 var s=game.street
 if not is_instance_valid(other) or not other.has_meta("key"):return
 var target=actors.get(other.get_meta("key"))
 if not target:return
 var car=item if item.kind=="car" else target
 var person=target if is_same(car,item) else item
 if car.kind=="car" and person.kind=="car":
  var va=car.body.city_velocity
  var vb=person.body.city_velocity
  var n=(person.body.global_position-car.body.global_position).slide(Vector3.UP).normalized()
  var closing=(va-vb).dot(n)
  if closing>1.35 and game.time-maxf(car.data.last_crash,person.data.last_crash)>.34:
   var normal=Vector2(n.x,n.z)
   var share=person.body.mass/(car.body.mass+person.body.mass)
   s.impact(car.data,closing*share,-normal,closing)
   s.impact(person.data,closing*(1.-share),normal,closing)
   crash_pair(car.data,person.data,normal,closing)
  return
 if car.kind!="car" or not person.human:return
 var d=car.data
 var speed=s.speed if d==s.driver else d.speed
 var direction=game.forward(d.yaw)*signf(speed)
 if absf(speed)<.12 or direction.dot(Vector2(point.x,point.z)-d.p)<0.:return
 if person.kind=="person":
  var h=person.data
  if h.down<=0. and not h.dead:_react(person,d,speed,point)
  if absf(speed)>=5.:s.strike(d,h,d==s.driver,true)
  elif not h.dead and h.down<=0. and h.run<=0.:
   h.away=direction
   h.run=.65
 elif person.kind=="hero" and game.knocked<=0. and not game.afloat and not game.immersed:
  _react(person,d,speed,point)
  game.knocked=1.83 if absf(speed)>=5. else 0.
  game.vitals[0]=maxf(1.,game.vitals[0]-absf(speed)*1.27)
  if game.knocked>0.:game.music.fx("crash")
  else:game.velocity=direction*absf(speed)*.43

func _react(person,d,speed,point):
 var actor=person.body
 if actor.mode!=Actor.Mode.WALK or actor._queued or actor._cooldown>0.:return
 if person.kind=="hero" and actor.diving:actor._end_dive(true)
 if not ground_body:_ground()
 if absf(speed)>=5.:
  if not actor.simulator:
   actor.simulator=Rig.bind_rig(actor.skeleton)
   actor.bind_simulator()
 var dir=game.forward(d.yaw)*speed
 actor.receive_vehicle_hit(Vector3(dir.x,0.,dir.y),point)
 person.ob.set_meta("impact_active",true)

func _ground():
 # Physics-only sampling of the existing terrain height function.
 ground_body=StaticBody3D.new()
 var surface=HeightMapShape3D.new()
 surface.map_width=377
 surface.map_depth=321
 var grid=PackedFloat32Array()
 grid.resize(377*321)
 for z in range(-160,161):
  for x in range(-188,189):
   grid[(z+160)*377+x+188]=game.a.terrain_height(Vector2(x,z))
 surface.map_data=grid
 _shape(ground_body,surface,Transform3D.IDENTITY)
 add_child(ground_body)
 _params.exclude_bodies=[ground_body.get_rid()]

func _acting(item):
 var actor=item.body
 if not item.ob.has_meta("impact_active"):return false
 if actor._queued:return true
 var active=actor.mode!=Actor.Mode.WALK
 var pos=actor.global_position
 if actor.mode==Actor.Mode.RAGDOLL:
  pos=actor._hips.global_position
 else:
  item.ob.position=pos
  item.ob.rotation.y=actor.rotation.y
  if actor.mode==Actor.Mode.GET_UP:
   Motion.pose(item.ob,game.time,0.,"recover",minf(.999,actor._age/2.))
  elif actor.mode==Actor.Mode.STUMBLE:
   Motion.pose(item.ob,game.time,.84,"walk",-actor._age*TAU)
 if item.kind=="hero":
  game.p=Vector2(pos.x,pos.z)
  game.yaw=actor.rotation.y
  game.knocked=0.
  game.velocity=Vector2.ZERO
 else:
  item.data.p=Vector2(pos.x,pos.z)
  if not active and not item.data.dead:
   item.data.down=0.
   item.data.run=0.
 if not active:item.ob.remove_meta("impact_active")
 return true

func _resolve(item):
 if item.human and _acting(item):return
 var body=item.body
 var before:Transform3D=body.global_transform
 var goal:Vector3=item.goal
 var start=before
 var delta=goal-before.origin
 var warped=delta.length_squared()>16.
 if warped:
  start.origin=goal
  delta=Vector3.ZERO
 var new_basis=Basis(Vector3.UP,item.angle)
 if item.kind=="car":new_basis=item.ob.basis.orthonormalized()
 if not item.human:
  # A turn also sweeps the bumper. Reject intermediate angles inside a neighbour.
  var arc=before.basis.get_rotation_quaternion().angle_to(new_basis.get_rotation_quaternion())
  for j in ceili(arc/.09):
   var trial=before.basis.slerp(new_basis,minf(1.,(j+1)*.09/maxf(.0001,arc)))
   _params.from=Transform3D(trial,start.origin)
   _params.motion=Vector3.ZERO
   if not item.fresh and PhysicsServer3D.body_test_motion(body.get_rid(),_params,_result) and _result.get_collision_depth()>.003:
    if item.kind=="car":
     item.ob.basis=start.basis
     item.data.yaw=item.ob.rotation.y
     if item.data==game.street.driver:game.yaw=item.ob.rotation.y
    break
   start.basis=trial
 else:start.basis=new_basis
 if not item.fresh and delta.length_squared()<.00000001 and before.basis.is_equal_approx(start.basis):return
 var blocked=false
 for pass_id in (5 if item.fresh or warped else 3):
  _params.from=start
  _params.motion=delta
  if not PhysicsServer3D.body_test_motion(body.get_rid(),_params,_result):
   start.origin+=delta
   break
  blocked=true
  var normal=_result.get_collision_normal()
  if pass_id==0 and not item.fresh and not warped:
   _contact(item,_result.get_collider(),_result.get_collision_point())
  var step=_result.get_travel()
  # Only the locomotion / terrain code can change the support surface.
  start.origin+=step
  if _result.get_collision_depth()>.001 and step.length_squared()<.0000001:
   start.origin+=normal.slide(Vector3.UP).normalized()*minf(.32,_result.get_collision_depth()+.01)
  delta=_result.get_remainder().slide(normal)
  delta.y=0.
  if not item.human:delta=Vector3.ZERO
  if delta.length_squared()<.0000001 and _result.get_collision_depth()<.001:break
 var q=Vector2(start.origin.x,start.origin.z)
 var old=Vector2(before.origin.x,before.origin.z)
 if not game.east and q!=old:
  var under=(item.kind=="boat" or (item.kind=="hero" and game.immersed)) and game.a.bridge(q)>1.3
  if item.kind=="car":
   var f=-start.basis.z
   if Fleet.blocked(game.atlas,item.data,q,Vector2(f.x,f.z).normalized()):
    start=before
    q=old
    blocked=true
  elif game.atlas.solid(q,.35,under) and not game.atlas.solid(old,.35,under) and not warped:
   start=before
   q=old
   blocked=true
 var correction=Vector2(q.x-goal.x,q.y-goal.z)
 start.origin.y=goal.y
 body.global_transform=start
 item.fresh=false
 var d=item.data
 var s=game.street
 if item.kind in ["car","boat","patrol","block"]:
  item.ob.basis=start.basis
  if item.kind=="car":
   d.yaw=item.ob.rotation.y
   if blocked:
    d.speed=0.
    if d==s.driver:s.speed=0.
   if d==s.driver or (d==s.ride and s.travel>0.):game.yaw=d.yaw
  if item.kind=="boat" and game.craft==d and blocked:game.ferry_speed=0.
 if correction.length_squared()<.00000001:return
 var delta3=Vector3(correction.x,0.,correction.y)
 if d!=null:d.p=q
 if item.kind=="person":item.ob.position=game.a.at(q)
 else:item.ob.position+=delta3
 if item.kind=="hero":
  game.p+=correction
  if not game.afloat and not game.flying and not game.immersed:game.player.position=game.a.at(game.p)
 elif (item.kind=="car" and (d==s.driver or (d==s.ride and s.travel>0.))) or (item.kind=="boat" and game.craft==d):
  game.p=q
  game.player.position+=delta3

func sync():
 if region!=game.east:
  region=game.east
  for old in actors.values():old.body.free()
  actors.clear()
  if ground_body:
   ground_body.free()
   ground_body=null
   _params.exclude_bodies=[]
 tick+=1
 _collect()
 for key in actors.keys():
  var record=actors[key]
  if record.last!=tick:
   record.body.free()
   actors.erase(key)
 for item in actors.values():
  if item.kind not in ["cart","block","cattle"]:_resolve(item)

func exit_clear(q:Vector2,ignore=null)->bool:
 var pos=game.a.at(q,.895)
 var query=PhysicsShapeQueryParameters3D.new()
 query.shape=_capsule
 query.transform=Transform3D(Basis.IDENTITY,pos)
 query.margin=.01
 query.collision_mask=Policy.ALL
 if ignore and actors.has(ignore.get_instance_id()):
  query.exclude=[actors[ignore.get_instance_id()].body.get_rid()]
 return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
