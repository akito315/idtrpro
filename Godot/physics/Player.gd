extends "actor_controller.gd"
## Player root at feet. Uses the existing controller's seated, hit and physical-bone states.
const ROLL := &"Panic_Dive_Roll"
const FLINCH := &"NearMiss_Flinch"
const DURATION := 1.50
const HEIGHT := 1.75
const LOW_HEIGHT := 0.60
const RADIUS := 0.35
const LOW_RADIUS := 0.29
signal near_miss(points: int, clearance_m: float)
signal danger_changed(active: bool, seconds_to_impact: float)
signal dive_changed(active: bool)
@export var dive_clip: StringName = ROLL
@export var flinch_clip: StringName = FLINCH
@export var dodge_action: StringName = &"panic_dodge"
@export var gasp_clip: AudioStream
@export var danger_speed := 6.0
@export var reward := 25
@export var fallback_half_width := 0.9
@export var fallback_half_length := 2.15
@export var face: MeshInstance3D
@export var expression: StringName = &"browInnerUp"
var score := 0
var diving := false
var radar: Area3D
var _gasp: AudioStreamPlayer3D
var _overlay: UpperFlinch
var _pending := {}
var _paid := {}
var _alert := false
var _flinch_timer := 0.0
var _dodge_timer := 0.0
var _elapsed := 0.0
var _roll_track := -1
var _roll_data: Animation
var _roll_path: NodePath
var _restore_yaw := 0.0
var _travel_axis := Vector3.ZERO
var _buffer := 0.0
var _shape_query := CapsuleShape3D.new()
var _saved_speed := 1.0
var _stalled := false
var _previous_face := 0.0
var _face_index := -1

# This modifier adds rest-relative deltas after locomotion. Never writes pelvis or leg bones.
class UpperFlinch extends SkeletonModifier3D:
 var clip: Animation
 var time := 1.0
 var side := 1.0
 var pairs := []
 func setup(s: Skeleton3D, anim: Animation) -> void:
  clip = anim
  for i in clip.get_track_count():
   if clip.track_get_type(i)!=Animation.TYPE_ROTATION_3D or clip.track_get_key_count(i)<2: continue
   var p := clip.track_get_path(i)
   if p.get_subname_count()==0: continue
   var joint := String(p.get_concatenated_subnames())
   var idx := s.find_bone(joint)
   if idx<0: continue
   var short := joint.to_lower().replace("mixamorig","").replace(":","").replace("_","")
   if short.begins_with("spine") or short in ["neck","head","leftshoulder","rightshoulder","leftarm","rightarm","leftforearm","rightforearm","lefthand","righthand"]:
    pairs.append([i,idx,clip.rotation_track_interpolate(i,0.0),short])
 func _process_modification() -> void:
  var s := get_skeleton()
  if time>=1.0 or not s or not clip: return
  for pair in pairs:
   var i: int = pair[0]
   var idx: int = pair[1]
   var base: Quaternion = pair[2]
   var diff := base.inverse()*clip.rotation_track_interpolate(i,time*clip.length)
   var pose := s.get_bone_pose_rotation(idx)*diff
   if pair[3]=="head":
    # World up expressed in parent-bone space, independent of Mixamo's local axes.
    var parent := s.get_bone_parent(idx)
    var up := s.global_basis.inverse()*Vector3.UP
    if parent>=0: up = s.get_bone_global_pose(parent).basis.inverse()*up
    pose = Quaternion(up.normalized(),-side*0.56*sin(PI*time))*pose
   s.set_bone_pose_rotation(idx,pose.normalized())

func _ready() -> void:
 super._ready()
 radar = Area3D.new()
 radar.name = "DangerRadar"
 radar.collision_mask = 4
 radar.collision_layer = 0
 var cs := CollisionShape3D.new()
 var sphere := SphereShape3D.new()
 sphere.radius = 6.0
 cs.shape = sphere
 radar.add_child(cs)
 add_child(radar)
 radar.position.y = 0.85
 _gasp = get_node_or_null("Gasp") as AudioStreamPlayer3D
 if not _gasp:
  _gasp = AudioStreamPlayer3D.new()
  _gasp.name = "Gasp"
  add_child(_gasp)
 if gasp_clip: _gasp.stream = gasp_clip
 if not _gasp.stream: _gasp.stream = breath()
 if face and face.mesh: _face_index = face.find_blend_shape_by_name(expression)
 if external_motion and has_method("city_step"):
  _bind_key()
  return
 if animations and skeleton and animations.has_animation(flinch_clip):
  _overlay = UpperFlinch.new()
  _overlay.name = "PanicUpperBody"
  skeleton.add_child(_overlay)
  _overlay.setup(skeleton,animations.get_animation(flinch_clip))
  if _overlay.pairs.is_empty(): push_warning("No matching Mixamo flinch tracks. Retarget the GLB to this skeleton.")
 else: push_warning("Assign a Skeleton3D and a NearMiss_Flinch clip for the upper-body reaction.")
 if animations and animations.has_animation(dive_clip):
  _roll_data = animations.get_animation(dive_clip)
  for i in _roll_data.get_track_count():
   var path := _roll_data.track_get_path(i)
   if _roll_data.track_get_type(i)==Animation.TYPE_POSITION_3D and String(path).ends_with(":Root"):
    _roll_track = i
    _roll_path = path
    break
 if _roll_track<0: push_warning("Missing Panic_Dive_Roll Root translation. Dodge remains disabled until it is bound.")
 _bind_key()

func _bind_key() -> void:
 if not InputMap.has_action(dodge_action):
  InputMap.add_action(dodge_action)
  var key := InputEventKey.new()
  key.physical_keycode = KEY_O
  InputMap.action_add_event(dodge_action,key)
 impact_received.connect(_cancel_rewards)

static func breath() -> AudioStreamWAV:
 # Short synthetic inhalation cue. Inspector audio takes precedence.
 var clip := AudioStreamWAV.new()
 clip.format = AudioStreamWAV.FORMAT_16_BITS
 clip.mix_rate = 22050
 var rng := RandomNumberGenerator.new()
 rng.seed = 39
 var bytes := PackedByteArray()
 bytes.resize(15436)
 var low := 0.0
 var phase := 0.0
 for i in 7718:
  var x := float(i)/7718
  var noise := rng.randf_range(-1,1)
  low = lerpf(low,noise,0.48)
  phase += TAU*(200+145*sin(PI*x))/22050
  var envelope := smoothstep(0.0,0.1,x)*(1.0-smoothstep(0.16,1.0,x))
  bytes.encode_s16(2*i,int((low*0.62+sin(phase)*0.15)*envelope*15800))
 clip.data = bytes
 return clip

# r from player to car, v relative. Distance is from player's axis to car's swept side.
static func predict(r: Vector3, v: Vector3, forward: Vector3, hw: float, hl: float) -> Dictionary:
 r.y = 0
 v.y = 0
 forward.y = 0
 if v.length_squared()<0.001 or r.dot(v)>=0: return {}
 var t := -r.dot(v)/v.length_squared()
 if t>2.0: return {}
 var axis := v.normalized()
 forward = forward.normalized()
 var side := axis.cross(Vector3.UP)
 var width := absf(side.dot(forward))*hl + absf(axis.dot(forward))*hw
 var depth := absf(axis.dot(forward))*hl + absf(side.dot(forward))*hw
 var distance := (r+v*t).length()-width
 return {"t":t, "ttc":maxf(0,t-(depth+RADIUS)/v.length()),"distance":distance,"direct":distance<=RADIUS+0.02}

static func size_at(seconds: float) -> Vector2:
 var compact := smoothstep(0.0,0.40,seconds)*(1.0-smoothstep(0.91,1.50,seconds))
 return Vector2(lerpf(HEIGHT,LOW_HEIGHT,compact),lerpf(RADIUS,LOW_RADIUS,compact))

static func set_size(shape: CapsuleShape3D, dims: Vector2) -> void:
 # Height includes BOTH hemispheres. Godot will clamp invalid dimensions.
 if dims.y<shape.radius: shape.radius = dims.y
 shape.height = dims.x
 shape.radius = dims.y

func _query(at: Vector3, dims: Vector2) -> PhysicsShapeQueryParameters3D:
 set_size(_shape_query,dims)
 var q := PhysicsShapeQueryParameters3D.new()
 q.shape = _shape_query
 q.collision_mask = 15
 q.exclude = _exclude
 q.margin = 0.01
 q.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*(dims.x*0.5+0.016))
 return q

func _fits(at: Vector3,dims: Vector2) -> bool:
 return get_world_3d().direct_space_state.intersect_shape(_query(at,dims),1).is_empty()

func _resize(dims: Vector2) -> void:
 set_size(capsule.shape as CapsuleShape3D,dims)
 capsule.position.y = dims.x*0.5

func _root(seconds: float) -> Vector3:
 var p := _roll_data.position_track_interpolate(_roll_track,clampf(seconds/DURATION,0.0,1.0)*_roll_data.length)
 return p.slide(Vector3.UP)

func _path_score(direction: Vector3, source: RigidBody3D) -> float:
 var total := (_root(DURATION)-_root(0.0)).length()
 if total<0.45 or total>6.0: return -INF
 var travel := Basis(Vector3.UP,(_root(DURATION)-_root(0.0)).signed_angle_to(direction,Vector3.UP))
 var last := global_position
 var best := 10.0
 var space := get_world_3d().direct_space_state
 var nearby := radar.get_overlapping_bodies()
 for i in range(1,13):
  var t := DURATION*i/12.0
  var target := global_position+travel*(_root(t)-_root(0.0))
  var floor_hit := _floor_at(target+Vector3.UP*0.18,0.40)
  if floor_hit.is_empty() or absf(floor_hit.position.y-last.y)>0.09: return -INF
  target.y = floor_hit.position.y
  var dims := size_at(t)
  var old := size_at(DURATION*(i-1)/12.0)
  var envelope := Vector2(maxf(dims.x,old.x),maxf(dims.y,old.y)+0.055)
  var q := _query(last,envelope)
  if not space.intersect_shape(q,1).is_empty(): return -INF
  q.motion = target-last
  var sweep := space.cast_motion(q)
  if sweep.is_empty() or sweep[0]<0.999 or not _fits(target,envelope): return -INF
  for car in nearby:
   if car==source or not car is RigidBody3D: continue
   var center: Vector3 = car.global_position+_road_velocity(car)*t
   var delta: Vector3 = car.global_basis.inverse()*(target-center)
   var extents := _car_size(car)
   var clear := Vector2(maxf(0,absf(delta.x)-extents.x),maxf(0,absf(delta.z)-extents.y)).length()
   if clear<envelope.y: return -INF
   best = minf(best,clear)
  last = target
 return best

func _road_velocity(car: RigidBody3D) -> Vector3:
 return car.call("road_velocity") if car.has_method("road_velocity") else car.linear_velocity

func _car_size(car: RigidBody3D) -> Vector2:
 if car.is_in_group(&"idtr_street_ai"):
  return Vector2(car.get("half_width"),car.get("half_length"))
 return Vector2(fallback_half_width,fallback_half_length)

func _start_dive(car: RigidBody3D) -> bool:
 if _roll_track<0 or not is_on_floor() or _dodge_timer>0 or _cooldown>0: return false
 var a := _road_velocity(car).cross(Vector3.UP).normalized()
 if a.is_zero_approx(): return false
 var b := -a
 var sa := _path_score(a,car)
 var sb := _path_score(b,car)
 if not is_finite(maxf(sa,sb)): return false
 if is_equal_approx(sa,sb):
  if (global_position-car.global_position).dot(b)>0: a = b
 elif sb>sa: a = b
 _travel_axis = a
 _restore_yaw = global_rotation.y
 global_rotation = Vector3(0,(_root(DURATION)-_root(0.0)).signed_angle_to(a,Vector3.UP),0)
 _saved_tree = tree != null and tree.active
 if tree: tree.active = false
 _saved_callback = animations.callback_mode_process
 _saved_root = animations.root_motion_track
 _saved_speed = animations.speed_scale
 animations.speed_scale = 1.0
 animations.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 animations.root_motion_track = _roll_path
 animations.play(dive_clip,0.0,_roll_data.length/DURATION)
 animations.advance(0)
 diving = true
 _stalled = false
 _elapsed = 0.0
 _buffer = 0.0
 _pending.clear()
 _stop_flinch()
 _set_danger(false,0.0)
 dive_changed.emit(true)
 return true

func _end_dive(interrupted := false) -> void:
 diving = false
 _dodge_timer = 0.45
 animations.stop(true)
 animations.root_motion_track = _saved_root
 animations.callback_mode_process = _saved_callback
 animations.speed_scale = _saved_speed
 if tree: tree.active = _saved_tree
 if not interrupted: global_rotation.y = _restore_yaw
 velocity = Vector3.ZERO
 dive_changed.emit(false)

func _step_dive(dt: float) -> void:
 var next := minf(DURATION,_elapsed+dt)
 var dims := size_at(next)
 if dims.x>(capsule.shape as CapsuleShape3D).height and not _fits(global_position,dims):
  # A moving obstacle arrived after planning. Keep low and allow a slow, swept crawl.
  var crawl := wish.limit_length(0.8)
  if drive_from_ui:
   var axis := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
   crawl = Vector3(axis.x,0,axis.y)*0.8
  velocity = crawl+Vector3.UP*(velocity.y-gravity*dt)
  move_and_slide()
  _stalled = true
  _check_slide_hit()
  return
 _resize(dims)
 var step := global_basis*(_root(next)-_root(_elapsed))
 animations.advance(next-_elapsed)
 _elapsed = next
 velocity = step/maxf(dt,0.00001)+Vector3.UP*minf(0,velocity.y-gravity*dt)
 move_and_slide()
 _check_slide_hit()
 if _elapsed>=DURATION: _end_dive()

func _check_slide_hit() -> void:
 for i in get_slide_collision_count():
  var col := get_slide_collision(i)
  var obj := col.get_collider()
  if obj is RigidBody3D and obj.get_collision_layer_value(3) and obj.linear_velocity.dot(col.get_normal())>0.05:
   receive_vehicle_hit(obj.linear_velocity,col.get_position())

func board_paid(vehicle: PhysicsBody3D,seat: Marker3D=null,duration:=0.72) -> bool:
 if diving or (capsule.shape as CapsuleShape3D).height<HEIGHT-0.001: return false
 return super.board_paid(vehicle,seat,duration)

func _cancel_rewards(_speed: float,_point_hit: Vector3) -> void:
 _pending.clear()
 _stop_flinch()
 _set_danger(false,0.0)

func _set_danger(active: bool,t: float) -> void:
 if _alert!=active:
  _alert = active
  danger_changed.emit(active,t)

func _stop_flinch() -> void:
 if _overlay: _overlay.time = 1.0
 if _flinch_timer>0 and _face_index>=0: face.set_blend_shape_value(_face_index,_previous_face)
 _flinch_timer = 0.0

func _flinch(car: RigidBody3D) -> void:
 if _flinch_timer>0: return
 _flinch_timer = 1.0
 if _overlay:
  _overlay.time = 0.0
  _overlay.side = 1.0 if to_local(car.global_position).x>=0 else -1.0
 if _face_index>=0: _previous_face = face.get_blend_shape_value(_face_index)
 _gasp.play()

func _sense_danger(dt: float) -> void:
 var incoming: RigidBody3D
 var soon := INF
 var graze: RigidBody3D
 var next_graze := INF
 var seen := {}
 for body in radar.get_overlapping_bodies():
  if not body is RigidBody3D: continue
  var car := body as RigidBody3D
  var id := car.get_instance_id()
  seen[id] = true
  var r := car.global_position-global_position
  var v := (_road_velocity(car)-velocity).slide(Vector3.UP)
  if absf(r.y)>2.2 or _road_velocity(car).slide(Vector3.UP).length()<danger_speed:
   _pending.erase(id)
   continue
  var dims := _car_size(car)
  var result := predict(r,v,car.global_basis.z,dims.x,dims.y)
  if result.is_empty():
   if _pending.has(id) and r.dot(v)>=0 and not _paid.has(id):
    var side := v.normalized().cross(Vector3.UP)
    var axis := car.global_basis.z.normalized()
    var dist := absf(r.dot(side))-absf(side.dot(axis))*dims.y-absf(v.normalized().dot(axis))*dims.x
    if dist>=0.8 and dist<=2.5 and not _queued:
     score += reward
     _paid[id] = true
     near_miss.emit(reward,dist)
   _pending.erase(id)
   continue
  if result.direct:
   _pending.erase(id)
   if result.ttc<soon:
    incoming = car
    soon = result.ttc
  elif result.distance>=0.8 and result.distance<=2.5 and result.t<=0.50 and not _paid.has(id):
   _pending[id] = true
   if result.t<next_graze:
    graze = car
    next_graze = result.t
  else:
   _pending.erase(id)
 for table in [_paid,_pending]:
  for key in table.keys():
   if not seen.has(key): table.erase(key)
 _set_danger(incoming!=null,soon if incoming else 0.0)
 if incoming:
  if _buffer>0.0: _start_dive(incoming)
 elif graze: _flinch(graze)
 _buffer = maxf(_buffer-dt,0.0)

func _physics_process(dt: float) -> void:
 _dodge_timer = maxf(_dodge_timer-dt,0.0)
 if diving and _queued: _end_dive(true)
 if not external_motion and mode==Mode.WALK and not _queued and not diving:
  if Input.is_action_just_pressed(dodge_action): _buffer = 0.16
  if _flinch_timer>0:
   _flinch_timer = maxf(0.0,_flinch_timer-dt)
   if _overlay: _overlay.time = 1.0-_flinch_timer
   if _face_index>=0: face.set_blend_shape_value(_face_index,lerpf(_previous_face,0.93,sin(PI*_flinch_timer)))
  _sense_danger(dt)
 if diving and not external_motion:
  _step_dive(dt)
  return
 if mode!=Mode.WALK:
  _stop_flinch()
  _set_danger(false,0.0)
  _pending.clear()
  _buffer = 0
 super._physics_process(dt)
 if not diving and (capsule.shape as CapsuleShape3D).height<HEIGHT and (capsule.disabled or _fits(global_position,Vector2(HEIGHT,RADIUS))):
  _resize(Vector2(HEIGHT,RADIUS))
