extends RefCounted
# A delivery is opt-in. The original city archive and its ownership table are immutable.
const INDEX = "res://art/district-index.json"
const PACKAGE = "Models/Delivery/GEN002"
var folder := ""
var retired := {}
var lots := {}
var groups := []
var hero := {}
var _details := {}
var _task := -1
var _request := {}
var _bytes := PackedByteArray()
const RESIDENT_LIMIT = 30
const NEAR_LOTS = ["MUM-196","MUM-021","MUM-000","MUM-039","MUM-159","MUM-160"]

func _init(assets, catalog:PackedByteArray):
 if "--base-city" in OS.get_cmdline_user_args():
  return
 var base = OS.get_executable_path().get_base_dir()
 if OS.has_feature("editor"):
  base = ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir()
 folder = base.path_join(PACKAGE)
 if not FileAccess.file_exists(folder.path_join("manifest.json")) and not OS.has_feature("editor"):
  folder = base.get_base_dir().path_join(PACKAGE)
 if not FileAccess.file_exists(folder.path_join("manifest.json")):
  return
 var spec = _json(folder.path_join("manifest.json"))
 if spec.get("version") != 1:
  push_warning("GEN002: unsupported manifest, retaining original assets")
  return
 if spec.get("hero") == "hero.json":
  hero = _json(folder.path_join("hero.json"))
 var entries = spec.get("lots", [])
 if not entries is Array or entries.is_empty():
  return
 var table = _json(INDEX)
 var ctx = HashingContext.new()
 ctx.start(HashingContext.HASH_SHA256)
 ctx.update(catalog)
 if ctx.finish().hex_encode() != table.get("catalog_sha256") or not table.get("lots") is Dictionary:
  push_warning("GEN002: incompatible city catalog, retaining original districts")
  return
 var counts = {}
 var sources = {}
 for entry in entries:
  if not entry is Dictionary or not entry.get("lot") is String:
   continue
  counts[entry.lot] = counts.get(entry.lot,0) + 1
  if entry.get("levels") is Array:
   for path in entry.levels:
    if path is String:
     var key = path.to_lower()
     sources[key] = sources.get(key,0) + 1
 var removed_solids = {}
 var added_solids = []
 for entry in entries:
  if not entry is Dictionary or not entry.get("lot") is String:
   continue
  var key = entry.lot
  if not table.lots.has(key) or counts[key] != 1:
   push_warning("GEN002: unknown or duplicate lot " + key)
   continue
  var lot = assets.plan.lots[int(key.trim_prefix("MUM-"))]
  var owner = table.lots[key]
  var pending = _stage(entry, owner, lot, assets, sources)
  if pending.is_empty():
   push_warning("GEN002: retaining original lot " + key)
   continue
  # Commit all visual levels together with the matching Atlas footprint.
  for index in owner.parts:
   if owner.parts[index] in entry.remove:
    retired[int(index)] = pending.base
  for index in entry.collision.remove:
   removed_solids[int(index)] = true
   assets.plan.solids[int(index)].switch = pending.switch
   assets.plan.solids[int(index)].replacement = false
  for row in pending.add:
   row.switch = pending.switch
   row.replacement = true
  added_solids.append_array(pending.add)
  var lot_index = int(key.trim_prefix("MUM-"))
  lots[lot_index] = entry.details
  if entry.details=="replace": _details[lot_index] = pending.base
  groups.append(pending)
 assets.plan.solids.append_array(added_solids)
 print("GEN002: ",groups.size()," lots, ",retired.size()," retired sections, ",removed_solids.size()," replaced solids")

func _json(path:String) -> Dictionary:
 if not FileAccess.file_exists(path):
  return {}
 var data = JSON.parse_string(FileAccess.get_file_as_string(path))
 return data if data is Dictionary else {}

func _partition(record:Dictionary, original:Array) -> bool:
 if not record.get("keep") is Array or not record.get("remove") is Array:
  return false
 var left = {}
 for id in original:
  left[int(id)] = true
 for value in record.keep + record.remove:
  if not _number(value) or int(value) != value or not left.erase(int(value)):
   return false
 return left.is_empty()

func _number(value) -> bool:
 return (value is float or value is int) and is_finite(value)

func _shape(row, lot) -> Dictionary:
 if not row is Array or row.size() != 5 or not row.all(_number):
  return {}
 if row[2] <= 0.0 or row[3] <= 0.0:
  return {}
 var c = cos(row[4])
 var s = sin(row[4])
 # v0.1.5: 165 surveyed footprint additions. Includes external columns and a revolving door.
 if absf(row[0])+absf(c)*row[2]+absf(s)*row[3] > lot.w+.57:
  return {}
 if absf(row[1])+absf(s)*row[2]+absf(c)*row[3] > lot.d+1.06:
  return {}
 var yaw = lot.a+row[4]
 return {"x":lot.x+lot.c*row[0]+lot.s*row[1],"z":lot.z-lot.s*row[0]+lot.c*row[1],
         "w":row[2],"d":row[3],"a":yaw,"c":cos(yaw),"s":sin(yaw),"type":"building"}

func _stage(entry, owner, lot, assets, sources) -> Dictionary:
 if not _partition(entry,owner.parts.values()) or not entry.get("collision") is Dictionary:
  return {}
 var shape = entry.collision
 if not _partition(shape,owner.solids) or not shape.get("add") is Array:
  return {}
 if shape.keep.is_empty() and shape.add.is_empty():
  return {}
 if entry.get("details") not in ["keep","replace"] or entry.get("space") not in ["lot","world"]:
  return {}
 var additions = []
 for row in shape.add:
  var item = _shape(row,lot)
  if item.is_empty() or item in additions:
   return {}
  additions.append(item)
 if not entry.get("levels") is Array or entry.levels.size() not in [1,3]:
  return {}
 # The base building shader follows land. A nearby elevated road must not lift a whole building.
 var pivot = Vector3(lot.x,assets.terrain_height(Vector2(lot.x,lot.z)),lot.z)
 var root = Node3D.new()
 root.name = entry.lot
 if entry.space == "lot":
  root.transform = Transform3D(Basis(Vector3.UP,lot.a),pivot)
 for path in entry.levels:
  if not path is String or not _relative_glb(path) or sources[path.to_lower()] != 1:
   root.free()
   return {}
  if not FileAccess.file_exists(folder.path_join(path)):
   root.free()
   return {}
 return {"root":root,"pivot":pivot,"add":additions,"level":-1,"radius":maxf(lot.w,lot.d),
         "base":[],"switch":{"active":false},"paths":entry.levels,"failed":{},"view":null}

func _relative_glb(path:String) -> bool:
 if path.is_absolute_path() or path.contains("\\") or path.get_extension().to_lower() != "glb":
  return false
 for segment in path.split("/"):
  if segment.is_empty() or segment.begins_with(".") or segment != segment.strip_edges() or not segment.is_valid_filename():
   return false
 return true

# No external URIs. Animated lots may only carry a single cloth morph loop.
func _breeze(meta:Dictionary) -> bool:
 var clips=meta.get("animations")
 if not clips is Array or clips.size()!=1 or not clips[0] is Dictionary:return false
 var clip=clips[0]
 if clip.get("name") not in ["Breeze-loop","Breeze"]:return false
 var channels=clip.get("channels")
 if not channels is Array or channels.is_empty() or channels.size()>96:return false
 for channel in channels:
  if not channel is Dictionary or not channel.get("target") is Dictionary:return false
  if channel.target.get("path")!="weights":return false
 return true

func _cloth_player(scene):
 var players=scene.find_children("*","AnimationPlayer",true,false)
 if players.size()!=1:return null
 var player=players[0]
 for name in player.get_animation_list():
  if name=="RESET":continue
  if name not in ["Breeze","Breeze-loop"]:return null
  var clip=player.get_animation(name)
  if absf(clip.length-4.0)>0.005 or clip.get_track_count()<1 or clip.get_track_count()>384:return null
  for i in clip.get_track_count():
   if clip.track_get_type(i)!=Animation.TYPE_BLEND_SHAPE or clip.track_get_key_count(i)<2:return null
   if absf(clip.blend_shape_track_interpolate(i,0.)-clip.blend_shape_track_interpolate(i,clip.length))>0.001:return null
  clip.loop_mode=Animation.LOOP_LINEAR
  player.set_meta("cloth_action",name)
  return player
 return null

func _read_level(data:PackedByteArray,allow_cloth:=false):
 if data.size() < 20 or data.decode_u32(0) != 0x46546c67 or data.decode_u32(4) != 2 or data.decode_u32(8) != data.size():
  return null
 var size = data.decode_u32(12)
 if size > data.size()-20 or data.decode_u32(16) != 0x4e4f534a:
  return null
 var meta = JSON.parse_string(data.slice(20,20+size).get_string_from_utf8())
 if not meta is Dictionary or meta.has("skins") or meta.has("cameras"):
  return null
 var cloth=meta.has("animations")
 if cloth and (not allow_cloth or not _breeze(meta)):return null
 for key in ["buffers","images"]:
  if not meta.get(key,[]) is Array:
   return null
  for resource in meta.get(key,[]):
   if not resource is Dictionary or resource.has("uri"):
    return null
 var doc = GLTFDocument.new()
 var state = GLTFState.new()
 if doc.append_from_buffer(data,"",state) != OK:
  return null
 var node = doc.generate_scene(state)
 if not node:
  return null
 if not _is_static(node,cloth) or (cloth and not _cloth_player(node)) or (not node is MeshInstance3D and node.find_children("*","MeshInstance3D",true,false).is_empty()):
  node.free()
  return null
 return node

func _is_static(node,cloth:=false):
 if node is AnimationPlayer:
  return cloth and node.get_script()==null and node.get_child_count()==0
 if node.get_class() not in ["Node3D","MeshInstance3D"] or node.get_script() != null:
  return false
 if node is MeshInstance3D and (node.mesh == null or node.mesh.get_surface_count() == 0):
  return false
 for child in node.get_children():
  if not _is_static(child,cloth):
   return false
 return true

func attach(parent):
 for group in groups:
  parent.add_child(group.root)

func detail(index, ob):
 if _details.has(index): _details[index].append(ob)

func _unload(group):
 if not group.view: return
 group.view.free()
 group.view = null
 group.level = -1
 group.switch.active = false
 for part in group.base: part.visible = true

func _read_bytes(path):
 _bytes = FileAccess.get_file_as_bytes(path)

func _consume(eye):
 if _task<0 or not WorkerThreadPool.is_task_completed(_task): return
 WorkerThreadPool.wait_for_task_completion(_task)
 _task = -1
 var group = _request.group
 var level = _request.level
 var data = _bytes
 _bytes = PackedByteArray()
 _request = {}
 if not is_instance_valid(group.root) or eye.distance_to(group.pivot)>175.+group.radius: return
 var scene = _read_level(data,level==0)
 if not scene:
  group.failed[level] = true
  push_warning("GEN002: cannot read "+group.paths[level])
  return
 # Swap only after the replacement scene has been fully decoded.
 if group.view: group.view.free()
 group.root.add_child(scene)
 if level==0:
  for animator in scene.find_children("*","AnimationPlayer",true,false):
   if animator.has_meta("cloth_action"):
    animator.play(animator.get_meta("cloth_action"))
    animator.seek(fposmod(float(Time.get_ticks_msec())*0.001,4.),true)
  # A runtime GLTFDocument load does not pass through the editor's suffix importer.
  var parts=scene.find_children("*","MeshInstance3D",true,false)
  if scene is MeshInstance3D:parts.append(scene)
  for piece in parts:
   if String(piece.name).ends_with("-convcol"):
    piece.create_convex_collision(true,false)
    if String(piece.name).begins_with("Hull_"):piece.visible=false
   else:
    piece.create_trimesh_collision()
 group.view = scene
 group.level = level
 group.switch.active = true
 for part in group.base: part.visible = false

func update_lod(cam:Camera3D):
 if groups.is_empty(): return
 var eye = cam.global_position
 _consume(eye)
 if _task>=0: return
 var best = INF
 var choice = {}
 var resident = 0
 var worst = -INF
 var evict = null
 for group in groups:
  var d = maxf(0.,eye.distance_to(group.pivot)-group.radius)
  if d>170.:
   _unload(group)
   continue
  var visible = cam.is_position_in_frustum(group.pivot+Vector3.UP*2.)
  var score = d + (0. if visible or d<18. else 90.)
  if group.root.name in NEAR_LOTS: score -= 2.
  if group.view:
   resident += 1
   if score>worst:
    worst=score
    evict=group
  if not visible and d>26.: continue
  var wanted = 0
  if group.paths.size()==3:
   if d>(31. if group.level==0 else 25.): wanted=1
   if d>(72. if group.level==2 else 82.): wanted=2
  while group.failed.has(wanted): wanted+=1
  if wanted>=group.paths.size() or wanted==group.level: continue
  if score<best:
   best=score
   choice={"group":group,"level":wanted}
 if choice.is_empty(): return
 if not choice.group.view and resident>=RESIDENT_LIMIT:
  if best+5.>=worst: return
  _unload(evict)
 _request=choice
 _task=WorkerThreadPool.add_task(_read_bytes.bind(folder.path_join(choice.group.paths[choice.level])))

func finish():
 if _task>=0:
  WorkerThreadPool.wait_for_task_completion(_task)
  _task=-1

func suspend():
 finish()
 _bytes=PackedByteArray()
 _request={}
 for group in groups:_unload(group)
