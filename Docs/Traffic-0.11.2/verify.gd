extends SceneTree
const P = preload("res://physics/Player.gd")
const V = preload("res://physics/IndianChaosVehicle.gd")
var checks := 0
var errors := 0

func test(ok: bool, msg: String) -> void:
 checks += 1
 if not ok:
  push_error(msg)
  errors += 1

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 var r := P.predict(Vector3(0,0,-6),Vector3(0,0,10),Vector3.BACK,0.9,2.15)
 test(r.direct and is_equal_approx(r.ttc,0.35),"bumper TTC, not origin")
 test(P.predict(Vector3(0,0,-6),Vector3(0,0,-10),Vector3.BACK,0.9,2.15).is_empty(),"receding")
 test(P.predict(Vector3.RIGHT,Vector3.ZERO,Vector3.BACK,0.9,2.15).is_empty(),"equal speed")
 r = P.predict(Vector3(-5,0,1.9),Vector3(14,0,0),Vector3.RIGHT,0.9,2.15)
 test(is_equal_approx(r.distance,1.0) and not r.direct,"lateral graze")
 r = P.predict(Vector3(-5,0,1.9),Vector3(14,0,0),Vector3.BACK,0.9,2.15)
 test(r.direct,"broadside car")
 for i in 36:
  var angle := TAU*i/36
  var forward := Vector3.BACK.rotated(Vector3.UP,angle)
  var side := forward.cross(Vector3.UP)
  var rel := -forward*6+side*1.9
  var res := P.predict(rel,forward*12,forward,0.9,2.15)
  test(is_equal_approx(res.distance,1.0) and is_zero_approx(forward.dot(side)),"azimuth "+str(i))
 var cap := CapsuleShape3D.new()
 for i in 181:
  var d := P.size_at(i/120.0)
  P.set_size(cap,d)
  test(is_equal_approx(cap.height,d.x) and is_equal_approx(cap.radius,d.y) and cap.height>=2*cap.radius and is_zero_approx(d.x*0.5-cap.height*0.5),"capsule at "+str(i))
 test(P.size_at(0.7).is_equal_approx(Vector2(0.6,0.29)),"low")
 test(P.size_at(1.5).is_equal_approx(Vector2(1.75,0.35)),"standing")
 test(is_equal_approx(V.stopping_distance(0,6,0.1),0.3) and is_equal_approx(V.stopping_distance(12,6,0.1),13.5),"braking gap")
 var player := P.new()
 player.external_motion = true
 var rig := Skeleton3D.new()
 rig.add_bone("mixamorig_Spine")
 rig.add_bone("mixamorig_LeftLeg")
 player.skeleton = rig
 player.add_child(rig)
 var anim := AnimationPlayer.new()
 var lib := AnimationLibrary.new()
 var flinch := Animation.new()
 for bone in ["mixamorig_Spine","mixamorig_LeftLeg"]:
  var j := flinch.add_track(Animation.TYPE_ROTATION_3D)
  flinch.track_set_path(j,NodePath("Skeleton3D:"+bone))
  flinch.rotation_track_insert_key(j,0,Quaternion.IDENTITY)
  flinch.rotation_track_insert_key(j,1,Quaternion(Vector3.RIGHT,0.5))
 lib.add_animation("NearMiss_Flinch",flinch)
 var roll := Animation.new()
 roll.length = 1.5
 rig.add_bone("Root")
 var idx := roll.add_track(Animation.TYPE_POSITION_3D)
 roll.track_set_path(idx,NodePath("Skeleton3D:Root"))
 roll.position_track_insert_key(idx,0,Vector3.ZERO)
 roll.position_track_insert_key(idx,1.5,Vector3.RIGHT*2.9)
 lib.add_animation("Panic_Dive_Roll",roll)
 anim.add_animation_library("",lib)
 player.animations = anim
 player.add_child(anim)
 root.add_child(player)
 player.set_physics_process(false)
 test(player._overlay.pairs.size()==1,"upper only")
 test(is_equal_approx(player._root(1.5).length(),2.9),"root distance")
 test(is_equal_approx(player.radar.get_child(0).shape.radius,6.0),"radar")
 var vehicle := V.new()
 var shape := CollisionShape3D.new()
 var hull := ConvexPolygonShape3D.new()
 hull.points = PackedVector3Array([Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.UP])
 shape.shape = hull
 vehicle.add_child(shape)
 vehicle.position = Vector3(30,30,30)
 root.add_child(vehicle)
 vehicle.set_physics_process(false)
 test(vehicle.continuous_cd and vehicle.collision_layer==4 and vehicle.collision_mask==15 and vehicle._sensors.size()==5,"vehicle flags")
 for j in 5:
  test(is_equal_approx(rad_to_deg(vehicle._sensors[j].rotation.y),float(V.ANGLES[j])),"fan")
 test(is_equal_approx(vehicle._near.get_child(0).shape.radius,8.0),"horn area")
 vehicle._physics_process(0.01)
 vehicle.begin_reckless()
 vehicle._physics_process(0.01)
 test(vehicle.state==V.State.RECKLESS and vehicle.brake==0 and vehicle.engine_force>0 and vehicle.continuous_cd,"reckless keeps hull")
 vehicle._physics_process(2.5)
 test(vehicle.state!=V.State.RECKLESS,"reckless expires")
 vehicle._switch(V.State.DAZED)
 vehicle._physics_process(2.99)
 test(vehicle.brake>0 and vehicle.engine_force==0 and vehicle.state==V.State.DAZED,"post crash")
 vehicle._physics_process(0.02)
 test(vehicle.state!=V.State.DAZED,"driver recovery")
 vehicle.free()
 player.free()
 print("CHECKS=",checks," FAILED=",errors)
 quit(1 if errors else 0)
