extends VehicleBody3D
## Godot 4.3+. Native VehicleBody3D front +Z. Mesh forward -Z? Rotate the art child only.
const Contacts = preload("vehicle_contacts.gd")
const GROUP := &"idtr_street_ai"
const ANGLES := [60.0, 30.0, 0.0, -30.0, -60.0]
enum State { CRUISE, PASS, MERGE, TURN, PULL_IN, PARK, BACK_OUT, RECKLESS, DAZED }
enum Kind { CAR, AUTO_RICKSHAW, BIKE }
signal crash(point: Vector3, impact_speed: float)
signal indicator(side: int) # +1 left, -1 right, 0 off
signal fail_started
@export var hull_root: Node3D
@export var route: Path3D
@export var kind := Kind.CAR
@export var half_width := 0.90
@export var half_length := 2.15
@export var bumper_height := 0.62
@export var cruise_mps := 13.0
@export var drive_newtons := 2100.0
@export var max_brake := 42.0
@export var deceleration := 6.0
@export var horn_clip: AudioStream
@export var debris_scene: PackedScene # optional, small RigidBody3D, child convex collider
@export var ai_enabled := true
@export var random_crashes := true
@export var max_steer := 0.56
var city_mode := false
var city_velocity := Vector3.ZERO
var city_visible := true
var state := State.CRUISE

func road_velocity() -> Vector3:
 return city_velocity if city_mode else linear_velocity

func nose() -> Vector3:
 return _flat(-global_basis.z if city_mode else global_basis.z)

var _sensors: Array[ShapeCast3D] = []
var _rear: ShapeCast3D
var _ahead: ShapeCast3D
var _horn: AudioStreamPlayer3D
var _near: Area3D
var _visible: VisibleOnScreenNotifier3D
var _rng := RandomNumberGenerator.new()
var _heading := Vector3.BACK
var _anchor := Vector3.ZERO
var _travel := 1.0
var _turn_start := Vector3.ZERO
var _gap := PackedFloat32Array([0,0,0,0,0])
var _best := 2
var _mode_time := 0.0
var _reckless_yaw := 0.0
var _jerk := 0.0
var _event := 0.0
var _fail_clock := 0.0
var _stuck := 0.0
var _horn_delay := 0.0
var _notes := 0
var _tone := 0.0
var _pause := 0.0
var _speed_sample := 0.0
var _last_v := Vector3.ZERO
var _last_spin := Vector3.ZERO
var _fx_delay := 0.0
var _contacts := {}
var _rear_steer := 1.0
var _range := 26.0
var _scan_time := 0.0
var _urgent := false
var _opposing := false
var _route_initialized := false

func _ready() -> void:
 _rng.randomize()
 _heading = nose()
 _anchor = global_position
 _event = _rng.randf_range(10.0,20.0)
 _fail_clock = _rng.randf_range(15.0,30.0)
 _last_v = linear_velocity
 add_to_group(GROUP)
 can_sleep = false
 if city_mode:
  set_physics_process(false)
  continuous_cd = true
  collision_layer = 4
  collision_mask = 15
 else:
  var monitor := Contacts.new()
  monitor.hull_root = hull_root
  add_child(monitor)
 var hulls := 0
 for child in get_children():
  if child is CollisionShape3D and not child.disabled and child.shape is ConvexPolygonShape3D:
   child.shape.margin = 0.01
   hulls += 1
 if not hulls:
  push_error("No convex vehicle hull. Import Blender -convcol pieces and assign hull_root before driving.")
  ai_enabled = false
  freeze = true
  set_meta("missing_hull",true)
 for angle in ANGLES:
  _sensors.append(_sensor(float(angle),half_length))
 _rear = _sensor(180.0,-half_length)
 _ahead = _sensor(0.0,half_length)
 _near = Area3D.new()
 _near.name = "HornArea"
 _near.collision_mask = 6
 _near.collision_layer = 0
 var sphere := SphereShape3D.new()
 sphere.radius = 8.0
 var volume := CollisionShape3D.new()
 volume.shape = sphere
 _near.add_child(volume)
 add_child(_near)
 _visible = VisibleOnScreenNotifier3D.new()
 _visible.aabb = AABB(Vector3(-half_width,-0.5,-half_length),Vector3(2*half_width,2.4,2*half_length))
 add_child(_visible)
 _horn = get_node_or_null("Horn") as AudioStreamPlayer3D
 if not _horn:
  _horn = AudioStreamPlayer3D.new()
  _horn.name = "Horn"
  add_child(_horn)
 if horn_clip: _horn.stream = horn_clip
 if not _horn.stream and ResourceLoader.exists("res://art/horn.wav"):
  _horn.stream = load("res://art/horn.wav")
 if not _horn.stream: _horn.stream = fallback_horn()
 _horn.max_distance = 48.0
 _horn.volume_db = -9.0
 _horn.unit_size = 5.0

static func fallback_horn() -> AudioStreamWAV:
 var clip := AudioStreamWAV.new()
 clip.format = AudioStreamWAV.FORMAT_16_BITS
 clip.mix_rate = 22050
 var data := PackedByteArray()
 data.resize(2*22050)
 for i in 22050:
  var t := float(i)/22050.0
  var s := sin(TAU*390*t)+0.7*sin(TAU*492*t)+0.25*sin(TAU*780*t)
  data.encode_s16(2*i,int(s*5900*minf(1.0,t/0.012)))
 clip.data = data
 return clip

func _sensor(degrees: float, z: float) -> ShapeCast3D:
 var c := ShapeCast3D.new()
 c.enabled = false
 c.collision_mask = 15
 c.max_results = 8
 c.margin = 0.01
 var shape := BoxShape3D.new()
 shape.size = Vector3(half_width*2+0.04,0.76,0.08)
 c.shape = shape
 c.position = Vector3(0,bumper_height,-z if city_mode else z)
 c.rotation.y = deg_to_rad(degrees)+(PI if city_mode else 0.0)
 add_child(c)
 c.add_exception(self)
 return c

static func traffic_velocity(car: RigidBody3D) -> Vector3:
 return car.call("road_velocity") if car.has_method("road_velocity") else car.linear_velocity

static func _flat(v: Vector3) -> Vector3:
 return Vector3(v.x,0,v.z).normalized()

static func stopping_distance(speed: float, decel: float, reaction: float) -> float:
 return 0.30 + absf(speed)*reaction + speed*speed/(2.0*maxf(decel,0.1))

func _sense(c: ShapeCast3D, distance: float) -> float:
 c.target_position = Vector3.BACK*distance
 c.force_shapecast_update()
 return c.get_closest_collision_safe_fraction()*distance if c.is_colliding() else distance

func _reference(fwd: Vector3) -> void:
 if not route or not route.curve or route.curve.get_baked_length()<1.0: return
 var curve := route.curve
 var at := curve.get_closest_offset(route.to_local(global_position))
 var total := curve.get_baked_length()
 var tangent := _flat(route.global_basis*(curve.sample_baked(minf(total,at+0.8))-curve.sample_baked(maxf(at-0.8,0.0))))
 if tangent.is_zero_approx(): return
 if not _route_initialized:
  _travel = -1.0 if tangent.dot(fwd)<0 else 1.0
  _route_initialized = true
 _heading = tangent*_travel
 _anchor = route.to_global(curve.sample_baked(at))

func _switch(next: State) -> void:
 state = next
 _mode_time = 0.0
 indicator.emit(0)
 if next == State.DAZED:
  _horn.stop()
  _notes = 0
  _tone = 0

# Exactly one clock for all AI vehicles in a SceneTree, no per-car lottery.
func _dispatch(dt: float) -> void:
 if get_tree().get_first_node_in_group(GROUP) != self: return
 _fail_clock -= dt
 if _fail_clock>0: return
 var options := []
 for car in get_tree().get_nodes_in_group(GROUP):
  if not car.ai_enabled or not car.random_crashes or (car.freeze and not car.city_mode) or car.state != State.CRUISE: continue
  if car.city_visible and car._visible.is_on_screen() and car.global_basis.y.y>0.6 and car.road_velocity().length()>1.0:
   options.append(car)
 if options.is_empty():
  _fail_clock = 0.5
  return
 _fail_clock = _rng.randf_range(15.0,30.0)
 options[_rng.randi_range(0,options.size()-1)].begin_reckless()

func begin_reckless() -> void:
 if not ai_enabled or (freeze and not city_mode) or state != State.CRUISE: return
 _switch(State.RECKLESS)
 _jerk = 0.0
 _stuck = 0.0
 fail_started.emit()

func _sounds(dt: float, speed: float) -> void:
 _horn_delay -= dt
 _tone -= dt
 _pause -= dt
 if _tone<=0 and _horn.playing: _horn.stop()
 if state == State.DAZED: return
 if _notes>0 and _pause<=0:
  _notes = 0
  _beep(0.17)
 if _horn_delay>0: return
 var prompt := absf(speed-_speed_sample)>1.2 or absf(steering)>0.19 or state in [State.PASS,State.RECKLESS,State.MERGE]
 _speed_sample = speed
 for b in _near.get_overlapping_bodies():
  if b != self:
   prompt = true
   break
 _horn_delay = _rng.randf_range(0.55,1.85) if prompt else 0.18
 if prompt: _pattern()

func _beep(duration: float) -> void:
 _horn.pitch_scale = _rng.randf_range(0.85,1.25)
 _horn.play()
 _tone = duration

func _pattern() -> void:
 var pick := _rng.randi_range(0,2)
 _beep(0.52 if pick==2 else 0.135)
 _notes = 1 if pick==1 else 0
 _pause = 0.235

func _impact(dt: float) -> void:
 _fx_delay -= dt
 var info := PhysicsServer3D.body_get_direct_state(get_rid())
 if info:
  var current := {}
  var strongest := 0.0
  var where := Vector3.ZERO
  var normal := Vector3.ZERO
  var other_car := false
  for i in info.get_contact_count():
   var other := info.get_contact_collider_object(i)
   if not is_instance_valid(other): continue
   var n := info.get_contact_local_normal(i)
   if absf(n.y)>0.82: continue
   var id := other.get_instance_id()
   current[id] = true
   if _contacts.has(id): continue
   var p := info.get_contact_collider_position(i)
   var rel := _last_v+_last_spin.cross(p-to_global(center_of_mass))-info.get_contact_collider_velocity_at_position(i)
   var impact := maxf(absf(rel.dot(n)),info.get_contact_impulse(i).length()/maxf(1.0,mass))
   if impact>strongest:
    strongest = impact
    where = p
    normal = n
    other_car = other is VehicleBody3D or other.is_in_group("vehicles")
  _contacts = current
  if strongest>0.9 and state != State.DAZED:
   if strongest>3.6 or state==State.RECKLESS:
    _switch(State.DAZED)
   crash.emit(where,strongest)
   if other_car and _fx_delay<=0:
    _fx_delay = 0.25
    _sparks(where,normal,strongest)
 _last_v = linear_velocity
 _last_spin = angular_velocity

func _sparks(point: Vector3, normal: Vector3, energy: float) -> void:
 var fx := CPUParticles3D.new()
 fx.one_shot = true
 fx.amount = clampi(int(energy*4),8,52)
 fx.lifetime = 0.38
 fx.explosiveness = 0.96
 fx.gravity = Vector3.DOWN*12
 fx.direction = (normal+Vector3.UP*1.4).normalized()
 fx.spread = 62
 fx.initial_velocity_min = 1.5
 fx.initial_velocity_max = 5
 fx.scale_amount_min = 0.016
 fx.scale_amount_max = 0.035
 fx.mesh = QuadMesh.new()
 var mat := StandardMaterial3D.new()
 mat.emission_enabled = true
 mat.emission = Color(1,0.35,0.04)
 mat.emission_energy_multiplier = 4
 mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 fx.material_override = mat
 get_parent().add_child(fx)
 fx.global_position = point
 fx.finished.connect(fx.queue_free)
 fx.restart()
 if not debris_scene or energy<5: return
 var node := debris_scene.instantiate()
 if not node is RigidBody3D:
  node.free()
  return
 var part := node as RigidBody3D
 var shape := part.get_node_or_null("CollisionShape3D") as CollisionShape3D
 if not shape or not shape.shape is ConvexPolygonShape3D or shape.disabled:
  part.free()
  return
 var dest := Transform3D(Basis.IDENTITY,point+Vector3.UP*0.42+normal*0.2)
 var q := PhysicsShapeQueryParameters3D.new()
 q.shape = shape.shape
 q.transform = dest*shape.transform
 q.collision_mask = 15
 q.margin = 0.02
 if not get_world_3d().direct_space_state.intersect_shape(q,1).is_empty():
  part.free()
  return
 part.continuous_cd = true
 part.collision_layer = 1
 part.collision_mask = 15
 part.transform = get_parent_node_3d().global_transform.affine_inverse()*dest if get_parent_node_3d() else dest
 get_parent().add_child(part)
 part.apply_central_impulse((normal+Vector3.UP*2.7)*part.mass)
 get_tree().create_timer(4.0).timeout.connect(part.queue_free)

func _steer(angle: float,dt: float,urgent := false) -> void:
 var agility := 1.55 if kind==Kind.CAR else (3.55 if kind==Kind.AUTO_RICKSHAW else 4.8)
 steering = move_toward(steering,clampf(angle,-max_steer,max_steer),dt*agility*(1.8 if urgent else 1.0))

func _drive(speed: float, target: float, emergency := false) -> void:
 if emergency or target<=0.05 or speed>target+0.28:
  engine_force = 0.0
  brake = max_brake if emergency or target<=0.05 else max_brake*clampf((speed-target)/3.0,0.12,1.0)
 else:
  brake = 0.0
  engine_force = drive_newtons*clampf((target-speed)*0.6,0,1)

func _scan(fwd: Vector3,speed: float,dt: float) -> void:
 _range = maxf(26.0,stopping_distance(speed,deceleration,dt+0.1)+5.0)
 var best_score := -INF
 var previous := _best
 var center_clear := true
 for j in 5:
  var c := _sensors[j]
  _gap[j] = _sense(c,_range)
  var direction := _flat(c.global_basis.z)
  var weight := 2.7 if kind==Kind.CAR else 1.1
  var score := _gap[j]+weight*direction.dot(_heading)+0.45*fwd.dot(direction)
  if j==previous: score += 0.24
  if j==2:
   score += 0.45
   center_clear = _gap[j]>=_range-0.1
  if score>best_score:
   best_score = score
   _best = j
 if center_clear: _best = 2
 _opposing = false
 # Once across the centre line also check parallel to the original road.
 _ahead.global_basis = Basis.looking_at(-_heading,Vector3.UP)
 _sense(_ahead,12.0)
 for c in [_ahead,_sensors[1],_sensors[2],_sensors[3]]:
  for k in c.get_collision_count():
   var b: Object = c.get_collider(k)
   if b is RigidBody3D and b.get_collision_layer_value(3) and traffic_velocity(b).dot(_heading)<-0.8:
    if c.get_collision_point(k).distance_to(c.global_position)<12.0:
     _opposing = true
     break

func _back_clear(speed: float,dt: float) -> bool:
 var d := stopping_distance(maxf(speed,1.6),deceleration,dt+0.12)
 return _sense(_rear,maxf(3.0,d+0.4))>d

func _physics_process(dt: float) -> void:
 if not city_mode: _dispatch(dt)
 if not ai_enabled or (freeze and not city_mode): return
 var fwd := nose()
 if fwd.is_zero_approx(): return
 var speed := road_velocity().slide(Vector3.UP).length()
 _mode_time += dt
 if not city_mode: _impact(dt)
 _sounds(dt,speed)
 if state == State.DAZED:
  _drive(speed,0.0,true)
  _steer(0.0,dt)
  if _mode_time>=3.0:
   _switch(State.MERGE)
   _pattern()
   _horn_delay = 0.7
  return
 if state == State.RECKLESS:
  if _mode_time<2.5:
   _jerk -= dt
   if _jerk<=0:
    _reckless_yaw = _rng.randf_range(-max_steer,max_steer)
    _jerk = _rng.randf_range(0.19,0.48)
   brake = 0.0
   engine_force = drive_newtons*1.6
   _steer(_reckless_yaw,dt,true)
   return # Hull, CCD and contact monitor stay active.
  _switch(State.MERGE)
 _reference(fwd)
 _scan_time -= dt
 if _scan_time<=0 or _gap[2]<4.0 or state in [State.MERGE, State.PASS, State.TURN]:
  _scan(fwd,speed,dt)
  _scan_time = 0.04
 else:
  _gap[2] = _sense(_sensors[2],_range)
 if state==State.BACK_OUT:
  if _mode_time>=0.5 or not _back_clear(speed,dt):
   _switch(State.CRUISE)
   _drive(speed,0.0,true)
  else:
   _steer(_rear_steer*max_steer,dt,true)
   brake = 0.0
   engine_force = -drive_newtons if speed<2.0 else 0.0
  return
 var right := _heading.cross(Vector3.UP)
 var offset := (global_position-_anchor).dot(right)
 var aim := 0.0
 var limit := cruise_mps
 var angle := deg_to_rad(float(ANGLES[_best]))
 var clearance := stopping_distance(speed,deceleration,dt+0.075)
 var close := _gap[2]<maxf(6.0,clearance+3.5)
 _event -= dt
 if _event<=0:
  _event = _rng.randf_range(10.0,20.0)
  if state==State.CRUISE and _rng.randf()<0.15:
   _turn_start = fwd
   _switch(State.TURN if _rng.randf()<0.5 else State.PULL_IN)
   if _rng.randf()<0.5: indicator.emit(-1 if state==State.TURN else 1)
 if state==State.CRUISE and close and not _opposing and _gap[3]>_gap[2]+1.3 and _gap[4]>2.0:
  var slow := true
  for j in _sensors[2].get_collision_count():
   var leader := _sensors[2].get_collider(j)
   if leader is RigidBody3D and traffic_velocity(leader).dot(fwd)>cruise_mps*0.88: slow = false
  if slow:
   _switch(State.PASS)
   indicator.emit(-1)
 _urgent = false
 if state==State.PASS and (_opposing or _mode_time>3.5 or (_mode_time>1.5 and not close)):
  _switch(State.MERGE)
 match state:
  State.PASS:
   aim = 3.05
   limit *= 1.22
  State.MERGE:
   _urgent = _opposing
   if absf(offset)<0.38 and fwd.dot(_heading)>0.91: _switch(State.CRUISE)
   if _urgent and _gap[1]<clearance: limit = 0.0
  State.PULL_IN:
   aim = -2.2
   limit = 3.2
   if offset< -1.75 or _mode_time>2.2: _switch(State.PARK)
  State.PARK:
   limit = 0.0
   if _mode_time>1.7: _switch(State.MERGE)
  State.TURN:
   limit = 3.4
   if fwd.dot(_turn_start)<-0.96 or _mode_time>6.5:
    if fwd.dot(_turn_start)<0:
     _travel *= -1
     _heading = -_heading
     if not route: _anchor = global_position
    _switch(State.MERGE)
 var goal := _heading*maxf(3.0,speed*0.55)+right*(aim-offset)
 var yaw := fwd.signed_angle_to(goal.normalized(),Vector3.UP)
 var steer_goal := yaw
 if state==State.CRUISE and _best!=2:
  steer_goal = lerpf(yaw,angle,0.9 if kind!=Kind.CAR else 0.73)
 if state==State.TURN:
  steer_goal = -max_steer if speed<4.6 else 0.0
 if _urgent: steer_goal = max_steer if offset>0.2 else yaw
 if steer_goal>0.15 and _gap[1]<1.0: steer_goal = 0.0
 if steer_goal< -0.15 and _gap[3]<1.0: steer_goal = 0.0
 _steer(steer_goal,dt,_urgent)
 var danger := _gap[2]
 if absf(steering)>0.27:
  danger = minf(danger,_gap[1 if steering>0 else 3])
 # Stopping envelope contains reaction distance. The final 30 cm is a gap, never a trigger at speed.
 if danger<_range-0.05:
  limit = minf(limit,sqrt(2.0*maxf(0.1,deceleration)*maxf(0.0,danger-0.30)))
 _drive(speed,limit,danger<=clearance)
 _stuck = _stuck+dt if speed<0.12 and state!=State.PARK else 0.0
 if _stuck>=2.0:
  if _back_clear(speed,dt):
   _rear_steer = -1.0 if _gap[0]>_gap[4] else 1.0
   _switch(State.BACK_OUT)
   _stuck = 0.0
  else:
   _stuck = 1.65
   _drive(speed,0.0,true)
