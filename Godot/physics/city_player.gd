extends "Player.gd"
## Adapter for the original city.pak hero. Preserve its mesh, props and joint order.
const Motion = preload("../scripts/motion.gd")
const UPPER := ["chest","neck","arm0","arm1","elbow0","elbow1","wrist0","wrist1"]
var game
var _side := 1.0
var _base_yaw := 0.0
var _last_shift := 0.0
var _track := {}
var _held := false

func configure(g):
 game = g
 external_motion = true
 for clip in [ROLL,FLINCH]:
  var path := "res://art/panic/"+String(clip)+".json"
  var base := OS.get_executable_path().get_base_dir()
  if OS.has_feature("editor"):
   base = ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
  var relative := "Models/Delivery/Panic/"+String(clip)+".json"
  for folder in [base,base.get_base_dir()]:
   var candidate: String = folder.path_join(relative)
   if FileAccess.file_exists(candidate):
    path = candidate
    break
  if not FileAccess.file_exists(path): continue
  var file := FileAccess.open(path,FileAccess.READ)
  if not file or file.get_length()>1048576: continue
  var parsed = JSON.parse_string(file.get_as_text())
  if _valid(parsed,clip):
   _track[clip] = parsed.frames
   print("Panic motion loaded ",clip)
  else: push_warning("Invalid MCP motion data: "+path)
 near_miss.connect(_reward)
 danger_changed.connect(_warn)

func _valid(take,clip) -> bool:
 if not take is Dictionary or take.get("clip")!=String(clip) or take.get("fps")!=30 or take.get("order")!=Motion.joints: return false
 if not take.get("frames") is Array or take.frames.size()!=(46 if clip==ROLL else 31): return false
 var last := 0.0
 for f in take.frames:
  if not f is Array or f.size()!=19 or not f[0] is float or not f[1] is Array or f[1].size()!=3: return false
  if not is_finite(f[0]) or f[0]<last-0.001 or f[0]>5.0 or f[0]-last>0.45: return false
  last = f[0]
  for k in range(1,19):
   if not f[k] is Array or f[k].size()!=(3 if k==1 else 4): return false
   for number in f[k]:
    if not number is float or not is_finite(number) or absf(number)>2.0: return false
   if k>1 and absf(_quat(f[k]).length()-1.0)>0.02: return false
 return last>0.8 if clip==ROLL else last<0.01

func _reward(amount,dist):
 game.panic_points += amount
 game.note("擦身而過  +%d　距離 %.1f 米　累計 %d" % [amount,dist,game.panic_points])

func _warn(active,seconds):
 if active and not diving and game.panel=="":
  game.note("車輛逼近　按 O 側撲")
  game.msg = minf(0.8,maxf(0.3,seconds+0.2))

func _flinch(car: RigidBody3D) -> void:
 if _flinch_timer>0: return
 _side = 1.0 if to_local(car.global_position).x>0 else -1.0
 super._flinch(car)

func _quat(q) -> Quaternion:
 return Quaternion(q[0],q[1],q[2],q[3])

func _vec(a) -> Vector3:
 return Vector3(a[0],a[1],a[2])

func _apply(clip,seconds):
 var frames = _track[clip]
 var j := mini(frames.size()-2,int(seconds*30))
 var u := clampf(seconds*30-j,0.0,1.0)
 var a = frames[j]
 var b = frames[j+1]
 var rig = game.player.get_meta("rig")
 if clip==ROLL:
  rig.body.position = _vec(a[1]).lerp(_vec(b[1]),u)
  skeleton.set_bone_pose_position(1,rig.body.position)
 for i in Motion.joints.size():
  var joint = Motion.joints[i]
  if clip==FLINCH and joint not in UPPER: continue
  var q := _quat(a[i+2]).slerp(_quat(b[i+2]),u)
  if clip==FLINCH:
   q = rig[joint].quaternion*(_quat(frames[0][i+2]).inverse()*q)
   if joint=="neck": q = Quaternion(Vector3.UP,-0.5*_side*sin(PI*seconds))*q
  rig[joint].quaternion = q
  skeleton.set_bone_pose_rotation(rig.bindings[i],q)

func _shift(t: float) -> float:
 if not _track.has(ROLL): return 2.65*smoothstep(0.0,0.89,t)
 var j := mini(44,int(t*30.0))
 return lerpf(_track[ROLL][j][0],_track[ROLL][j+1][0],clampf(t*30.0-j,0,1))

func _route_score(side: Vector3, source: RigidBody3D) -> float:
 var prev := global_position
 var score_m := 12.0
 var space := get_world_3d().direct_space_state
 for i in range(1,16):
  var t := float(i)*0.1
  var loc := global_position+side*_shift(t)
  var p2 := Vector2(loc.x,loc.z)
  if game.atlas.solid(p2,0.43) or game.atlas.depth(p2)>0.08: return -INF
  loc.y = game.a.ground(p2)
  if absf(prev.y-loc.y)>0.12: return -INF
  var envelope := Vector2(HEIGHT,0.41)
  var q := _query(prev,envelope)
  if not space.intersect_shape(q,1).is_empty(): return -INF
  q.motion = loc-prev
  var hit := space.cast_motion(q)
  if hit.is_empty() or hit[0]<0.999 or not _fits(loc,envelope): return -INF
  for other in radar.get_overlapping_bodies():
   if not other is RigidBody3D or other==source: continue
   var predicted: Vector3 = other.global_position+_road_velocity(other)*t
   var distance: Vector3 = other.global_basis.inverse()*(loc-predicted)
   var extent := _car_size(other)
   var gap := Vector2(maxf(0,absf(distance.x)-extent.x),maxf(0,absf(distance.z)-extent.y)).length()
   if gap<0.44: return -INF
   score_m = minf(score_m,gap)
  prev = loc
 return score_m

func _start_dive(car: RigidBody3D) -> bool:
 if _dodge_timer>0 or _cooldown>0 or mode!=Mode.WALK or _queued: return false
 var a := _road_velocity(car).cross(Vector3.UP).normalized()
 if a.is_zero_approx(): return false
 var l := _route_score(a,car)
 var r := _route_score(-a,car)
 if not is_finite(maxf(l,r)):
  _buffer = 0
  game.note("兩邊都受阻")
  return false
 if r>l or (is_equal_approx(l,r) and a.dot(global_position-car.global_position)<0): a = -a
 _travel_axis = a
 _base_yaw = game.yaw
 _elapsed = 0.0
 _last_shift = 0.0
 _buffer = 0.0
 _pending.clear()
 _stop_flinch()
 _set_danger(false,0.0)
 diving = true
 _held = false
 game.player.set_meta("panic_dive",true)
 dive_changed.emit(true)
 return true

func _end_dive(interrupted := false) -> void:
 diving = false
 game.player.remove_meta("panic_dive")
 _dodge_timer = 0.45
 if not interrupted: game.yaw = _base_yaw
 game.velocity = Vector2.ZERO
 velocity = Vector3.ZERO
 dive_changed.emit(false)

func city_step(dt,axis) -> bool:
 if mode!=Mode.WALK or _queued or game.player.has_meta("impact_active"): return false
 _dodge_timer = maxf(0,_dodge_timer-dt)
 if not diving:
  if game.east or game.afloat or game.immersed or game.flying or game.knocked>0 or game.street.exiting>0: return false
  velocity = Vector3(game.velocity.x,0,game.velocity.y)
  if Input.is_action_just_pressed(dodge_action): _buffer = 0.16
  _sense_danger(dt)
 if not diving: return false
 var nxt := minf(DURATION,_elapsed+dt)
 var dims := size_at(nxt)
 _held = dims.x>(capsule.shape as CapsuleShape3D).height and not _fits(global_position,dims)
 if not _held:
  _resize(dims)
  var travel := _shift(nxt)
  var goal: Vector2 = game.p+Vector2(_travel_axis.x,_travel_axis.z)*(travel-_last_shift)
  if not game.atlas.solid(goal,dims.y+0.03) and game.atlas.depth(goal)<0.1: game.p = goal
  _elapsed = nxt
  _last_shift = travel
 else:
  var crawl: Vector2 = (game.forward(game.view)*(-axis.y)+game.forward(game.view-PI*0.5)*axis.x).limit_length(1.0)
  var dest: Vector2 = game.p+crawl*dt*0.65
  if not game.atlas.solid(dest,0.35) and game.atlas.depth(dest)<0.1: game.p = dest
 game.player.position = game.a.at(game.p)
 game.velocity = Vector2.ZERO
 game.yaw = Vector3.RIGHT.signed_angle_to(_travel_axis,Vector3.UP)
 game.player.rotation.y = game.yaw
 if _track.has(ROLL): _apply(ROLL,_elapsed)
 else:
  # Existing Blender clips as an explicitly temporary side-dodge, not a captured roll.
  var style := "dodge" if _elapsed<0.87 else "recover"
  Motion.pose(game.player,game.time,1.0,style,clampf((_elapsed-0.87)/0.63,0,0.999))
 if _elapsed>=DURATION: _end_dive()
 return true

func after_walk(dt):
 if _flinch_timer<=0 or diving or mode!=Mode.WALK or _queued: return
 _flinch_timer = maxf(0,_flinch_timer-dt)
 var t := 1.0-_flinch_timer
 if _track.has(FLINCH):
  _apply(FLINCH,t)
  return
 var rig = game.player.get_meta("rig")
 var w := smoothstep(0.0,0.14,t)*(1.0-smoothstep(0.35,1.0,t))
 var frame = Motion.clips["shield"][0]
 for joint in UPPER:
  var idx := Motion.joints.find(joint)
  if idx<0: continue
  var target: Quaternion = frame[idx+1]
  if joint=="neck": target = Quaternion(Vector3.UP,-0.55*_side)*target
  skeleton.set_bone_pose_rotation(rig.bindings[idx],rig[joint].quaternion.slerp(target,w))
