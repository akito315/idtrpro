extends RefCounted
# Mesh data is stored once per distinct piece (including skinned character parts).
const TYPES={
 "fixtures":[22,"tin",1.],"linen":[21,"stucco",.74],
 "tailored":[20,"stucco",.38],
 "ganges":[18,"asphalt",2.],"flotsam":[19,"dust",1.],
 "branches":[15,"grass",2.],"undergrowth":[16,"grass",3.],"grime":[17,"dust",.24],
 "plaster":[0,"paint",3.4],"aged":[0,"stucco",3.1],"brick":[1,"brick",3.5],
 "marble":[2,"clad",4.],"ironSheet":[3,"tin",2.5],"road":[4,"asphalt",4.5],
 "dust":[5,"dust",4.],"grass":[5,"grass",5.],"teak":[6,"wood",2.],
 "sign":[7,"paint",3.],"window":[8,"clad",3.],"water":[9,"asphalt",5.],
 "Foliage":[10,"grass",2.],"paint":[11,"paint",2.],"metal":[12,"tin",1.7],
 "trim":[12,"tin",3.],"cotton":[13,"stucco",.38],"stone":[14,"stucco",2.5]
}
var archive=ZIPReader.new()
var info
var plan
var materials={}
var meshes={}
var night=0.
var east=false
func _init():
 var err=archive.open("res://art/city.pak")
 if err!=OK: push_error("city.pak "+error_string(err))
 info=JSON.parse_string(archive.read_file("catalog").get_string_from_utf8())
 plan=info.plan
 preload("motion.gd").setup(info)
 preload("fleet.gd").setup(info)

func tex(kind,part):
 return load("res://art/%s_%s.jpg"%[kind,part])

func mat(kind,terrain=false):
 var key=kind+str(terrain)
 if not materials.has(key):
  var args=TYPES[kind]
  var m=ShaderMaterial.new()
  m.shader=preload("res://shaders/city.gdshader")
  m.set_shader_parameter("terrain",terrain)
  m.set_shader_parameter("dusk",night)
  m.set_shader_parameter("family",args[0])
  m.set_shader_parameter("metres",args[2])
  m.set_shader_parameter("pigment",load("res://art/signs.png") if kind=="sign" else tex(args[1],"color"))
  if kind=="tailored":m.set_shader_parameter("pigment",load("res://art/Tailor.png"))
  if kind=="branches":m.set_shader_parameter("pigment",load("res://art/branches.png"))
  m.set_shader_parameter("arm",tex(args[1],"arm"))
  m.set_shader_parameter("relief",tex(args[1],"normal"))
  m.set_shader_parameter("wear",tex("dust","color"))
  m.set_shader_parameter("flake",tex("brick","color"))
  materials[key]=m
 return materials[key]

func mesh(id):
 if meshes.has(id):return meshes[id]
 var desc=info.meshes[id]
 var stream=archive.read_file(str(id))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 var cursor=0
 for i in desc.size.size():
  var n=int(desc.size[i])
  if n>0:
   var chunk=stream.slice(cursor,cursor+n)
   var slot=[Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_CUSTOM0][i]
   arrays[slot]=chunk.to_float32_array() if i==8 else chunk.to_int32_array() if i in [4,5] else (chunk.to_float32_array() if i==6 else bytes_to_var(chunk))
   cursor+=n
 var a=ArrayMesh.new()
 var flags=(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) if arrays[Mesh.ARRAY_CUSTOM0]!=null else 0
 var shapes:Array[Array]=[]
 if desc.has("crush"):
  a.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
  for side in desc.crush:
   a.add_blend_shape(side)
   var shape=[]
   shape.resize(Mesh.ARRAY_MAX)
   shape[Mesh.ARRAY_VERTEX]=bytes_to_var(archive.read_file(str(id)+side))
   var normals=PackedVector3Array()
   normals.resize(arrays[Mesh.ARRAY_NORMAL].size())
   shape[Mesh.ARRAY_NORMAL]=normals
   shapes.append(shape)
 a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes,{},flags)
 meshes[id]=a
 return a

func unit(k):
 return mesh(int(info.sections[k][0].id))

var contact
var windshield
func make(parent,kind):
 var out=Node3D.new()
 parent.add_child(out)
 var nodes=[]
 var rig={}
 var city=kind=="city"
 for src in info.sections[kind]:
  var id=int(src.id)
  var part
  if id<0:
   part=Node3D.new()
  else:
   part=MeshInstance3D.new()
   part.mesh=mesh(id)
   var def=info.meshes[id]
   var family=def.type if src.override=="" else src.override
   if family=="plaster" and def.radius>250:family="dust"
   if family=="glass":
    if not windshield:
     windshield=StandardMaterial3D.new()
     windshield.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
     windshield.cull_mode=BaseMaterial3D.CULL_DISABLED
     windshield.albedo_color=Color(.35,.56,.63,.19)
     windshield.roughness=.14
    part.material_override=windshield
    part.cast_shadow=0
   else:part.material_override=mat(family,city)
   if city:
    part.extra_cull_margin=6
    part.visibility_range_end=0 if def.radius>48 else (240 if def.radius>14 else (163 if def.radius>5 else 96))
   if family in ["water","sign","road","grass","dust"]:part.cast_shadow=0
  var m=src.m
  part.transform=Transform3D(Vector3(m[0],m[1],m[2]),Vector3(m[4],m[5],m[6]),Vector3(m[8],m[9],m[10]),Vector3(m[12],m[13],m[14]))
  if src.name!="":
   part.name=src.name
   rig[src.name]=part
  (out if src.parent<0 else nodes[int(src.parent)]).add_child(part)
  nodes.append(part)
 if kind.begins_with("man"):
  out.set_meta("cast",int(kind.substr(3)))
  if not contact:
   contact=unit("surface").duplicate()
   var shadow_material=ShaderMaterial.new()
   shadow_material.shader=preload("res://shaders/contact.gdshader")
   contact.surface_set_material(0,shadow_material)
  var patch=MeshInstance3D.new()
  patch.mesh=contact
  patch.scale=Vector3(1.12,1.,.84)
  patch.cast_shadow=0
  out.add_child(patch)
  patch.position.y=.042
  patch.visibility_range_end=24.
  rig.floor_sample=ground
  rig.contact=patch
  var skeleton=Skeleton3D.new()
  rig.root.add_child(skeleton)
  for i in nodes.size()-1:
   var parent_id=int(info.sections[kind][i].parent)
   skeleton.add_bone(nodes[i].name)
   if i!=0:
    skeleton.set_bone_parent(i,parent_id)
    skeleton.set_bone_rest(i,nodes[i].transform)
  skeleton.reset_bone_poses()
  var geometry=nodes.back()
  geometry.skeleton=geometry.get_path_to(skeleton)
  geometry.skin=skeleton.create_skin_from_rest_transforms()
  geometry.extra_cull_margin=1.
  rig.skeleton=skeleton
  # Each person can blink and move independently, even on Compatibility.
  rig.fabric=geometry.material_override.duplicate()
  geometry.material_override=rig.fabric
  rig.clock=-1.
  rig.offset=fposmod(float(out.get_instance_id()%617)*.438,6.28)
  rig.hang=Vector3.ZERO
  rig.rate=Vector3.ZERO
  rig.last_pos=Vector3.ZERO
  rig.last_angle=0.
  rig.prev_speed=Vector3.ZERO
  rig.bindings=[]
  for name in info.order:rig.bindings.append(skeleton.find_bone(name))
  rig.eat=make(rig.wrist0,"snackBite")
  rig.eat.position=Vector3(0,-.105,-.041)
  rig.smoke=make(rig.wrist0,"paperRoll")
  rig.smoke.position=Vector3(.01,-.119,0)
  rig.phone=make(rig.wrist0,"handset")
  rig.phone.position=Vector3(.019,-.083,0)
  for prop in [rig.phone,rig.eat,rig.smoke]:prop.visible=false
 out.set_meta("rig",rig)
 if kind.begins_with("man"):preload("motion.gd").pose(out,0.,0.,"idle")
 return out

func bridge(p):
 if east:return 0.
 var lift=0.
 for s in plan.spans:
  var dx=p.x-s[0]
  var dz=p.y-s[1]
  var lateral=absf(dx*s[3]-dz*s[2])-s[4]-.4
  if lateral>=2.8:continue
  var t=dx*s[2]+dz*s[3]
  var h=1.-smoothstep(0.,14.,maxf(s[5]-t,t-s[6]))
  lift=maxf(lift,2.78*h*(1.-smoothstep(0.,2.8,lateral)))
 return lift

func ground(p):
 return terrain_height(p)+bridge(p)

func water(p):
 return 0. if east else terrain_height(p)*.96-.024

func terrain_height(p):
 if east and p.x>=85.5:return .245
 if east and p.x>=83.25:return -.13+.093*floorf((p.x-83.25)/.45)
 if east:return minf(2.77,maxf(0.,floorf(-p.x/.71)*.198)) if p.x<0 else (.53 if absf(p.y-2.)<7.2 and p.x<20.6 else -.93)
 return smoothstep(0.,33.,absf(p.y+.31*p.x+23.)-24.)*(1.75*sin(p.y*.022)*cos(.027*p.x)+1.08*sin(.034*p.x+.017*p.y)+4.7*exp(-p.distance_squared_to(Vector2(104,51))*.00095))

func at(p,h=0.):
 return Vector3(p.x,ground(p)+h,p.y)

func shape(parent,geometry,pos,color,lit=0.):
 var item=MeshInstance3D.new()
 item.mesh=geometry
 item.position=pos
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 if lit>0:
  m.emission_enabled=true
  m.emission=Color(color)
  m.emission_energy_multiplier=lit
 item.material_override=m
 parent.add_child(item)
 return item

func box(parent,pos,size,color,lit=0.):
 var item=shape(parent,unit("unit"),pos,color,lit)
 item.scale=size
 return item

func ring(parent,pos,r,color):
 var item=shape(parent,unit("wave"),pos,color,1.25)
 item.scale=Vector3.ONE*r
 return item
