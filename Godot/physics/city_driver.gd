extends "IndianChaosVehicle.gd"
## Adapter for the original -Z, custom-suspension fleet. A single solver owns each transform.
const Fleet = preload("../scripts/fleet.gd")
var car
var game
var _guide_point := Vector2.ZERO
var _active := false

func configure(g,d) -> void:
 game = g
 car = d
 city_mode = true
 ai_enabled = false
 freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
 freeze = true
 add_to_group("vehicles")
 kind = Kind.BIKE if d.i==3 else (Kind.AUTO_RICKSHAW if d.i in [0,4] else Kind.CAR)
 half_width = Fleet.WIDTH[d.i]
 half_length = Fleet.LENGTH[d.i]
 mass = Fleet.MASS[d.i]
 deceleration = 11.0
 max_steer = 0.66 if kind!=Kind.CAR else 0.56
 _guide_point = d.p

func refresh():
 var s = game.street
 var v = game.forward(car.yaw)*car.speed+car.impact
 city_velocity = Vector3(v.x,0,v.y)
 city_visible = car.ob.is_visible_in_tree()
 ai_enabled = not has_meta("missing_hull") and car!=s.driver and car!=s.ride and car.target!="" and car.person!=null and car.i!=4 and car.get("dropoff",0.0)<=0 and car.p.distance_squared_to(game.p)<6400.0
 if not ai_enabled and _active:
  _switch(State.CRUISE)
  _horn.stop()
  _notes = 0
  _stuck = 0
 _active = ai_enabled

func step_traffic(dt,goal,limit) -> bool:
 refresh()
 if not ai_enabled: return false
 if state==State.DAZED: _stuck=0
 if _guide_point.distance_squared_to(goal)>0.25:
  _guide_point = goal
  _anchor = global_position
 var chord := Vector3(goal.x-_anchor.x,0,goal.y-_anchor.z)
 if chord.length()>0.1: _heading = chord.normalized()
 cruise_mps = maxf(0.0,limit)
 deceleration = 8.5 if game.raining else 11.0
 var before := state
 _physics_process(dt)
 if before==State.TURN and state==State.MERGE:
  var old = car.prev
  if old!="" and car.get("destination","")=="":
   car.prev = car.target
   car.target = old
 var force := engine_force/drive_newtons
 if brake>0.0:
  car.speed = move_toward(car.speed,0.,dt*deceleration*brake/max_brake)
 elif absf(force)>0:
  car.speed = clampf(car.speed+dt*force*5.5,-2.3,maxf(4.,car.limit*1.45))
 else:
  car.speed = move_toward(car.speed,0.,dt*0.36)
 var rate = clampf(car.speed*tan(steering)/Fleet.WHEELBASE[car.i],-1.95,1.95)
 car.yaw = wrapf(car.yaw+rate*dt,-PI,PI)
 car.wait = car.wait+dt if absf(car.speed)<0.18 else 0.0
 return true

func city_crash(point: Vector3,n: Vector3,relative: float,fx: bool) -> void:
 if fx: _sparks(point,n,relative)
 if ai_enabled and (state==State.RECKLESS or relative>3.6) and state!=State.DAZED:
  _switch(State.DAZED)
  car.speed = 0.0
 crash.emit(point,relative)
