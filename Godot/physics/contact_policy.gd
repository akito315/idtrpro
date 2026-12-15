extends Node
## Autoload. Layers are bit flags, not numeric indices.
const WORLD = 1
const CHARACTER = 2
const VEHICLE = 4
const RAGDOLL = 8
const ALL = WORLD | CHARACTER | VEHICLE | RAGDOLL
const GAP = 0.01

func _enter_tree() -> void:
 get_tree().node_added.connect(_apply)
 _visit(get_tree().root)

func _visit(n: Node) -> void:
 _apply(n)
 for child in n.get_children():
  _visit(child)

func _apply(n: Node) -> void:
 # Reparenting an occupied character must not restore the disabled capsule.
 if n is PhysicsBody3D and n.has_meta("_contact_policy_initialized"): return
 if n is PhysicsBody3D: n.set_meta("_contact_policy_initialized",true)
 if n is PhysicalBone3D:
  # Godot 4.3 PhysicalBone3D is a PhysicsBody3D, not a RigidBody3D.
  PhysicsServer3D.body_set_enable_continuous_collision_detection(n.get_rid(),true)
  n.collision_layer = RAGDOLL
  n.collision_mask = ALL
 elif n is RigidBody3D:
  n.continuous_cd = true
  n.collision_layer = VEHICLE if n is VehicleBody3D or n.is_in_group("vehicles") else WORLD
  n.collision_mask = ALL
 elif n is CharacterBody3D:
  n.collision_layer = CHARACTER
  n.collision_mask = ALL
  n.safe_margin = GAP
 elif n is StaticBody3D:
  n.collision_layer = WORLD
  n.collision_mask = ALL
 elif n is CollisionShape3D:
  if n.shape: n.shape.margin = float(ProjectSettings.get_setting("india/contact/margin_m",GAP))
  else: _late_shape.call_deferred(n)
 elif n is SpringArm3D:
  n.collision_mask = ALL
  n.margin = GAP
  if n.shape: n.shape.margin = GAP

func _late_shape(n: CollisionShape3D) -> void:
 if is_instance_valid(n) and n.shape: n.shape.margin = GAP
