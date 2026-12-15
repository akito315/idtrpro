extends Node
## Child of a RigidBody3D or VehicleBody3D. Keep the existing driving script.
const Policy = preload("contact_policy.gd")
@export var hull_root: Node3D
var _body: RigidBody3D
var _seen := {}
var _last_v := Vector3.ZERO
var _last_w := Vector3.ZERO

func _ready() -> void:
 _body = get_parent() as RigidBody3D
 if not _body:
  push_error("vehicle_contacts requires a rigid or vehicle body")
  set_physics_process(false)
  return
 _body.add_to_group("vehicles")
 _body.collision_layer = Policy.VEHICLE
 _body.collision_mask = Policy.ALL
 _body.continuous_cd = true
 _body.contact_monitor = true
 _body.max_contacts_reported = maxi(32,_body.max_contacts_reported)
 if hull_root: adopt_hulls(hull_root,_body)
 _last_v = _body.linear_velocity
 _last_w = _body.angular_velocity

# Editor imports -convcol as a StaticBody child. Transfer the actual shapes to
# the moving owner with transforms intact. Never attach a concave mesh to a car.
static func adopt_hulls(model: Node3D, target: RigidBody3D) -> int:
 var count := 0
 for source in model.find_children("*","StaticBody3D",true,false):
  var was_hull := false
  for shape in source.get_children():
   if not shape is CollisionShape3D: continue
   if not shape.shape is ConvexPolygonShape3D:
    push_error("Use convex pieces on moving bodies: "+str(source.get_path()))
    continue
   shape.shape.margin = Policy.GAP
   shape.reparent(target,true)
   was_hull = true
   count += 1
  if was_hull and source.get_child_count()==0:
   var parent := source.get_parent()
   if parent is MeshInstance3D and String(parent.name).begins_with("Hull_"):
    parent.visible = false
   source.queue_free()
 if count==0 and target.find_children("*","CollisionShape3D",false,false).is_empty():
  push_error("Missing imported convex colliders. Check -convcol and import options.")
 return count

func _physics_process(_dt: float) -> void:
 var state := PhysicsServer3D.body_get_direct_state(_body.get_rid())
 if not state: return
 var next := {}
 var center := _body.to_global(_body.center_of_mass)
 for i in state.get_contact_count():
  var who := state.get_contact_collider_object(i)
  if not who is CharacterBody3D or not who.has_method("receive_vehicle_hit"): continue
  var key := who.get_instance_id()
  if next.has(key): continue
  var point := state.get_contact_collider_position(i)
  var velocity := _last_v+_last_w.cross(point-center)
  var now := state.get_contact_local_velocity_at_position(i)
  if now.length_squared()>velocity.length_squared(): velocity = now
  # A person bumping into a parked car must not trigger a vehicle strike.
  if velocity.dot(who.global_position-center)<=0.0: continue
  var tier := 2 if velocity.length()>15.0 else (1 if velocity.length()>=5.0 else 0)
  next[key]=tier
  if int(_seen.get(key,-1))<tier:
   who.call("receive_vehicle_hit",velocity,point)
 _seen = next
 _last_v = _body.linear_velocity
 _last_w = _body.angular_velocity
