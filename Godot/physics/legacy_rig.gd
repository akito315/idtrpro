extends RefCounted
# Collision shapes only. The original Blender skeleton and skinned mesh stay untouched.
const LINKS = [
 ["body",Vector3(0,.94,0),.145,.34,12.],
 ["chest",Vector3(0,.268,0),.16,.49,14.],
 ["neck",Vector3(0,.127,-.01),.123,.275,5.],
 ["arm0",Vector3(-.03,-.15,0),.058,.288,2.],
 ["elbow0",Vector3(0,-.136,0),.048,.275,1.5],
 ["arm1",Vector3(.03,-.15,0),.058,.288,2.],
 ["elbow1",Vector3(0,-.136,0),.048,.275,1.5],
 ["leg0",Vector3(-.02,-.205,0),.077,.393,7.],
 ["knee0",Vector3(-.015,-.215,0),.062,.446,4.],
 ["leg1",Vector3(.02,-.205,0),.077,.393,7.],
 ["knee1",Vector3(.015,-.215,0),.062,.446,4.]
]

static func bind_rig(skeleton:Skeleton3D)->PhysicalBoneSimulator3D:
 var existing=skeleton.get_node_or_null("ImpactSimulator")
 if existing:return existing
 var sim=PhysicalBoneSimulator3D.new()
 sim.name="ImpactSimulator"
 skeleton.add_child(sim)
 for entry in LINKS:
  if skeleton.find_bone(entry[0])<0:continue
  var bone=PhysicalBone3D.new()
  bone.name="Impact_"+entry[0]
  sim.add_child(bone)
  bone.set("bone_name",entry[0])
  bone.body_offset=Transform3D(Basis.IDENTITY,entry[1])
  bone.joint_offset=Transform3D(Basis.IDENTITY,-entry[1])
  bone.mass=entry[4]
  bone.angular_damp=1.7
  bone.linear_damp=.34
  bone.joint_type=PhysicalBone3D.JOINT_TYPE_NONE if entry[0]=="body" else PhysicalBone3D.JOINT_TYPE_CONE
  var shape=CapsuleShape3D.new()
  shape.radius=entry[2]
  shape.height=entry[3]
  shape.margin=.01
  var collider=CollisionShape3D.new()
  collider.shape=shape
  bone.add_child(collider)
  bone.collision_layer=0
  bone.collision_mask=0
 sim.physical_bones_stop_simulation()
 return sim
