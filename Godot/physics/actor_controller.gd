extends CharacterBody3D
## Standalone Godot 4.3+ driver. Send world-space desired velocity from input or AI.
const Policy = preload("contact_policy.gd")
const LOW = &"Hit_LowSpeed_Stumble"
const UP = &"GetUp_FromGround"
enum Mode { WALK, BOARD, SEATED, STUMBLE, RAGDOLL, GET_UP }
signal state_changed(mode: int)
signal impact_received(speed: float, point: Vector3)
signal boarded(vehicle: Node3D)
signal exit_blocked
@export var skeleton: Skeleton3D
@export var simulator: PhysicalBoneSimulator3D
@export var animations: AnimationPlayer
@export var tree: AnimationTree
@export var capsule: CollisionShape3D
@export var camera_arm: SpringArm3D
@export var root_track: NodePath
@export var stumble_clip: StringName = LOW
@export var get_up_clip: StringName = UP
@export var prone_clip: StringName = &"GetUp_Prone"
@export var drive_from_ui := false
@export var top_speed := 4.6
@export var acceleration := 18.0
@export var rest_speed := 0.22
@export var rest_time := 1.5
@export var gravity := 9.8
@export var hips_name: StringName = &"mixamorig:Hips"
var mode := Mode.WALK
var wish := Vector3.ZERO
var _bones: Array[PhysicalBone3D] = []
var _hips: PhysicalBone3D
var _exclude: Array[RID] = []
var _age := 0.0
var _quiet := 0.0
var _cooldown := 0.0
var _queued := false
var _car_velocity := Vector3.ZERO
var _point := Vector3.ZERO
var _duration := 0.0
var _saved_callback := 0
var _saved_root: NodePath
var _saved_tree := false
var _saved_parent: Node
var _vehicle: PhysicsBody3D
var _seat: Marker3D
var _tween: Tween
var _last_open: Transform3D
var _start: Transform3D
var _yield := Vector3.ZERO
var _animating := false
var external_motion := false

func _ready() -> void:
 collision_layer = Policy.CHARACTER
 collision_mask = Policy.ALL
 safe_margin = Policy.GAP
 max_slides = 8
 floor_snap_length = 0.16
 if not capsule:
  capsule = get_node_or_null("CollisionShape3D") as CollisionShape3D
 if not capsule:
  capsule = CollisionShape3D.new()
  add_child(capsule)
 var s := CapsuleShape3D.new()
 s.radius = 0.35
 s.height = 1.75
 s.margin = Policy.GAP
 capsule.shape = s
 capsule.transform = Transform3D(Basis.IDENTITY, Vector3.UP * 0.875)
 _exclude.append(get_rid())
 if not skeleton:
  var rigs := find_children("*","Skeleton3D",true,false)
  if not rigs.is_empty(): skeleton = rigs[0] as Skeleton3D
 if skeleton and not simulator:
  for child in skeleton.get_children():
   if child is PhysicalBoneSimulator3D:
    simulator = child
    break
 if not animations:
  animations = find_child("AnimationPlayer",true,false) as AnimationPlayer
 if animations and root_track.is_empty() and animations.has_animation(stumble_clip):
  var clip := animations.get_animation(stumble_clip)
  for idx in clip.get_track_count():
   if clip.track_get_type(idx)==Animation.TYPE_POSITION_3D and String(clip.track_get_path(idx)).ends_with(":Root"):
    root_track=clip.track_get_path(idx)
    break
 if camera_arm:
  camera_arm.collision_mask = Policy.ALL
  camera_arm.margin = Policy.GAP
  camera_arm.add_excluded_object(get_rid())
  if not camera_arm.shape:
   var lens := SphereShape3D.new()
   lens.radius = 0.14
   lens.margin = Policy.GAP
   camera_arm.shape = lens
 if external_motion: return
 bind_simulator()

func bind_simulator() -> void:
 if simulator and skeleton and simulator.get_parent() == skeleton:
  simulator.physical_bones_stop_simulation()
  for item in simulator.find_children("*","PhysicalBone3D",true,false):
   var body := item as PhysicalBone3D
   var idx := body.get_bone_id()
   if idx < 0 or idx >= skeleton.get_bone_count(): continue
   _bones.append(body)
   _exclude.append(body.get_rid())
   var joint := skeleton.get_bone_name(idx)
   if joint == hips_name or String(joint).to_lower().replace(":","").replace("_","") in ["mixamorighips","hips","pelvis"]:
    _hips = body
   PhysicsServer3D.body_set_enable_continuous_collision_detection(body.get_rid(),true)
   if camera_arm: camera_arm.add_excluded_object(body.get_rid())
  _bone_layers(false)
 if not _hips: push_warning("Missing bound Hips physical bone. Full impacts need a rig.")
 if not external_motion and (not animations or not animations.has_animation(stumble_clip) or not animations.has_animation(get_up_clip)):
  push_warning("Bind the two reaction clips before using cinematic responses.")

func _bone_layers(enabled: bool) -> void:
 for bone in _bones:
  bone.collision_layer = Policy.RAGDOLL if enabled else 0
  bone.collision_mask = Policy.ALL if enabled else 0

func _mode(next: Mode) -> void:
 mode = next
 _age = 0.0
 state_changed.emit(mode)

func set_move_velocity(world_velocity: Vector3) -> void:
 wish = world_velocity.slide(Vector3.UP).limit_length(top_speed)

func _physics_process(dt: float) -> void:
 _age += dt
 _cooldown = maxf(0.0,_cooldown-dt)
 if _queued:
  _queued = false
  if mode == Mode.WALK or mode == Mode.STUMBLE: _hit(_car_velocity,_point)
 match mode:
  Mode.WALK:
   if external_motion:return
   if drive_from_ui:
    var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
    set_move_velocity(Vector3(axis.x,0,axis.y)*top_speed)
   var planar := Vector3(velocity.x,0,velocity.z).move_toward(wish+_yield,acceleration*dt)
   _yield = _yield.move_toward(Vector3.ZERO,dt*4.0)
   velocity = planar + Vector3.UP * minf(0.0,velocity.y-gravity*dt)
   move_and_slide()
   for i in get_slide_collision_count():
    var hit := get_slide_collision(i)
    var obj := hit.get_collider()
    if obj is CharacterBody3D and wish.length_squared()>0.01:
     var normal := hit.get_normal().slide(Vector3.UP).normalized()
     if normal.length_squared()<0.5: continue
     # Both agents choose their own right, so head-on traffic separates.
     var side := normal.cross(Vector3.UP)
     if side.dot(wish)<-0.05: side = -side
     _yield = side * minf(wish.length()*0.58,1.3)
    elif obj is RigidBody3D and obj.get_collision_layer_value(3):
     var incoming: Vector3 = obj.linear_velocity
     if incoming.dot(hit.get_normal())>0.05:
      receive_vehicle_hit(incoming,hit.get_position())
  Mode.STUMBLE:
   var dz := 0.0
   if _animating:
    animations.advance(dt)
    dz = animations.get_root_motion_position().z
   if not _animating or root_track.is_empty():
    dz = 0.78 * (smoothstep(0.0,0.96,_age)-smoothstep(0.0,0.96,_age-dt))
   velocity = global_basis.z.normalized()*dz/maxf(0.0001,dt) + Vector3.UP*(velocity.y-gravity*dt)
   move_and_slide()
   if _age>=_duration: _finish()
  Mode.RAGDOLL:
   _recover(dt)
  Mode.GET_UP:
   if _animating: animations.advance(dt)
   if simulator.is_simulating_physics():
    simulator.influence = 1.0-smoothstep(0.0,0.28,_age)
    if _age>=0.28:
     simulator.physical_bones_stop_simulation()
     _bone_layers(false)
   if _age>=_duration and _clear(global_position):
    capsule.disabled = false
    collision_layer = Policy.CHARACTER
    collision_mask = Policy.ALL
    _finish()

# Queue contacts so changes never happen during physics query flushing.
func receive_vehicle_hit(car_velocity: Vector3, world_point: Vector3) -> void:
 if mode not in [Mode.WALK,Mode.STUMBLE] or _cooldown>0.0: return
 if mode == Mode.STUMBLE and car_velocity.length()<5.0: return
 if not car_velocity.is_finite() or not world_point.is_finite() or car_velocity.length_squared()<0.0001: return
 if _queued and _car_velocity.length_squared()>=car_velocity.length_squared(): return
 _car_velocity = car_velocity
 _point = world_point
 _queued = true

func _hit(v: Vector3, point: Vector3) -> void:
 var speed := v.length()
 var dir := v.slide(Vector3.UP).normalized()
 if dir.is_zero_approx(): dir = global_basis.z.normalized()
 velocity = Vector3.ZERO
 _yield = Vector3.ZERO
 impact_received.emit(speed,point)
 if mode == Mode.WALK:
  _saved_tree = tree != null and tree.active
  if tree: tree.active = false
  if animations:
   _saved_root = animations.root_motion_track
   _saved_callback = animations.callback_mode_process
 if speed<5.0 or not _hips:
  var toward := (point-global_position).slide(Vector3.UP)
  if toward.is_zero_approx() or toward.dot(dir)>=0.0: toward = -dir
  look_at(global_position+toward,Vector3.UP)
  _mode(Mode.STUMBLE)
  _play(stumble_clip,1.5,true)
  return
 if animations: animations.pause()
 _animating = false
 _mode(Mode.RAGDOLL)
 capsule.disabled = true
 collision_layer = 0
 collision_mask = 0
 _quiet = 0.0
 simulator.active = true
 simulator.influence = 1.0
 _bone_layers(true)
 simulator.physical_bones_start_simulation()
 var fast := speed>15.0
 var launch := dir*minf(11.5,speed*0.72)+Vector3.UP*3.0
 if fast: launch = dir*minf(speed*1.13,31.0)+Vector3.UP*clampf(speed*0.55,8.5,17.5)
 var nearest := _hips
 for bone in _bones:
  # The same delta-v on each segment prevents violently stretching the joints.
  bone.linear_velocity = Vector3.ZERO
  bone.angular_velocity = Vector3.ZERO
  bone.apply_central_impulse(launch*bone.mass)
  if bone.global_position.distance_squared_to(point)<nearest.global_position.distance_squared_to(point):
   nearest = bone
 var offset := (point-nearest.global_position).limit_length(0.23)
 nearest.apply_impulse(dir*nearest.mass*minf(2.0,speed*0.12),offset)
 if fast:
  _hips.angular_velocity = dir.cross(Vector3.UP)*randf_range(6.0,10.0)+Vector3.UP*randf_range(-3.0,3.0)+dir*randf_range(-2.0,2.0)

func _floor_at(p: Vector3, depth: float) -> Dictionary:
 var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.08,p-Vector3.UP*depth,Policy.WORLD,_exclude)
 var result := get_world_3d().direct_space_state.intersect_ray(query)
 if result.is_empty() or result.normal.y<cos(floor_max_angle): return {}
 return result

func _clear(p: Vector3) -> bool:
 var q := PhysicsShapeQueryParameters3D.new()
 q.shape = capsule.shape
 q.transform = Transform3D(Basis.IDENTITY,p+Vector3.UP*0.89)
 q.collision_mask = Policy.ALL
 q.margin = Policy.GAP
 q.exclude = _exclude
 return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _recover(dt: float) -> void:
 var pelvis := _hips.global_transform*_hips.body_offset.affine_inverse()
 if external_motion:pelvis.origin=_hips.global_position
 var landing := _floor_at(pelvis.origin,0.6)
 var slow := not landing.is_empty()
 for bone in _bones:
  if bone.linear_velocity.length()>rest_speed or bone.angular_velocity.length()>1.0:
   slow = false
   break
 _quiet = _quiet+dt if slow else 0.0
 if _quiet<rest_time: return
 # Never stand inside a parked car or on the other side of a wall.
 var surface: Vector3 = landing.position
 if not _clear(surface):
  # Try a reachable clear point beside the pelvis rather than waiting inside a pile-up.
  var found := false
  for j in 12:
   var near := surface + Vector3.RIGHT.rotated(Vector3.UP,TAU*j/12.0)*0.52
   var floor_hit := _floor_at(near+Vector3.UP*0.16,0.38)
   if floor_hit.is_empty() or not _clear(floor_hit.position): continue
   var probe := PhysicsRayQueryParameters3D.create(pelvis.origin,floor_hit.position+Vector3.UP*0.38,Policy.ALL,_exclude)
   if not get_world_3d().direct_space_state.intersect_ray(probe).is_empty():continue
   surface = floor_hit.position
   found = true
   break
  if not found:return
 var prone := pelvis.basis.z.y<0.0
 var forward := pelvis.basis.y.slide(Vector3.UP)
 if forward.length_squared()>0.01:
  look_at(global_position+forward.normalized(),Vector3.UP)
 global_position = surface
 velocity = Vector3.ZERO
 _mode(Mode.GET_UP)
 var clip := prone_clip if prone and animations and animations.has_animation(prone_clip) else get_up_clip
 _play(clip,2.0,false)

func _play(clip: StringName, seconds: float, root: bool) -> void:
 _duration = seconds
 _animating = animations != null and animations.has_animation(clip)
 if not _animating: return
 animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 animations.root_motion_track = root_track if root else NodePath()
 animations.play(clip,0.1,animations.get_animation(clip).length/seconds)
 animations.advance(0.0)

func _finish() -> void:
 if animations:
  animations.stop(true)
  animations.root_motion_track = _saved_root
  animations.callback_mode_process = _saved_callback
 if tree: tree.active = _saved_tree
 _animating = false
 velocity = Vector3.ZERO
 _cooldown = 0.32
 _mode(Mode.WALK)

# Trigger this after the player has paid. Seat is an explicit child of the target vehicle.
func board_paid(vehicle: PhysicsBody3D, seat: Marker3D = null, duration := 0.72) -> bool:
 if mode != Mode.WALK or _queued or not is_instance_valid(vehicle) or not vehicle.is_inside_tree(): return false
 if not seat: seat = vehicle.find_child("DriverSeat_Marker",true,false) as Marker3D
 if not seat or not vehicle.is_ancestor_of(seat) or seat.has_meta("occupied_by"): return false
 if global_position.distance_to(seat.global_position)>3.5: return false
 if vehicle is RigidBody3D and vehicle.linear_velocity.length()>0.6: return false
 _vehicle = vehicle
 _seat = seat
 _seat.set_meta("occupied_by",get_instance_id())
 _saved_parent = get_parent()
 _start = global_transform
 _last_open = _start
 _mode(Mode.BOARD)
 velocity = Vector3.ZERO
 wish = Vector3.ZERO
 set_collision_mask_value(3,false)
 add_collision_exception_with(vehicle)
 vehicle.add_collision_exception_with(self)
 vehicle.tree_exiting.connect(_lost_car,CONNECT_ONE_SHOT)
 if camera_arm: camera_arm.add_excluded_object(vehicle.get_rid())
 _tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
 _tween.tween_method(_enter_seat,0.0,1.0,maxf(0.1,duration)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 _tween.tween_callback(_seated)
 return true

func _enter_seat(u: float) -> void:
 if not is_instance_valid(_seat) or not is_instance_valid(_vehicle):
  _abort_board()
  return
 var next := _start.interpolate_with(_seat.global_transform,u)
 var q := PhysicsShapeQueryParameters3D.new()
 q.shape = capsule.shape
 q.collision_mask = Policy.ALL
 q.exclude = _exclude+[_vehicle.get_rid()]
 q.margin = Policy.GAP
 q.transform = capsule.global_transform.translated(Vector3.UP*0.015)
 q.motion = next.origin-global_position
 var space := get_world_3d().direct_space_state
 var sweep := space.cast_motion(q)
 q.transform = q.transform.translated(q.motion)
 q.motion = Vector3.ZERO
 if (not sweep.is_empty() and sweep[0]<1.0) or not space.intersect_shape(q,1).is_empty():
  _abort_board()
  return
 global_transform = next
 if _clear(next.origin): _last_open = next

func _seated() -> void:
 if mode != Mode.BOARD or not is_instance_valid(_seat): return
 capsule.disabled = true
 collision_layer = 0
 collision_mask = 0
 reparent(_vehicle,true)
 global_transform = _seat.global_transform
 _mode(Mode.SEATED)
 boarded.emit(_vehicle)

func leave_vehicle(exit_marker: Marker3D) -> bool:
 if mode != Mode.SEATED or not is_instance_valid(exit_marker): return false
 if global_position.distance_to(exit_marker.global_position)>4.0: return false
 var landing := _floor_at(exit_marker.global_position+Vector3.UP*0.4,1.8)
 if landing.is_empty() or not _clear(landing.position):
  exit_blocked.emit()
  return false
 var from := global_position+Vector3.UP*0.6
 var to: Vector3 = landing.position+Vector3.UP*0.6
 var line := PhysicsRayQueryParameters3D.create(from,to,Policy.ALL,_exclude+[_vehicle.get_rid()])
 if not get_world_3d().direct_space_state.intersect_ray(line).is_empty():
  exit_blocked.emit()
  return false
 _detach(Transform3D(Basis(Vector3.UP,exit_marker.global_rotation.y),landing.position))
 return true

func _abort_board() -> void:
 if _tween: _tween.kill()
 _detach(_last_open)
 exit_blocked.emit()

func _lost_car() -> void:
 if mode==Mode.BOARD or mode==Mode.SEATED: _abort_board()

func _detach(where: Transform3D) -> void:
 if is_instance_valid(_seat): _seat.remove_meta("occupied_by")
 if is_instance_valid(_vehicle):
  if _vehicle.tree_exiting.is_connected(_lost_car): _vehicle.tree_exiting.disconnect(_lost_car)
  remove_collision_exception_with(_vehicle)
  _vehicle.remove_collision_exception_with(self)
  if camera_arm: camera_arm.remove_excluded_object(_vehicle.get_rid())
 if is_instance_valid(_saved_parent) and get_parent()!=_saved_parent: reparent(_saved_parent,true)
 global_transform = where
 capsule.disabled = false
 collision_layer = Policy.CHARACTER
 collision_mask = Policy.ALL
 _vehicle = null
 _seat = null
 _mode(Mode.WALK)
