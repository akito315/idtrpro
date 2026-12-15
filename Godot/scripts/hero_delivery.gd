extends RefCounted
# Fit the Blender export to the existing animation channel order. No mesh data or media here.
const ACTIONS = ["walk","run","jump","fall","spar","swim","eat","smoke"]

static func _scalar(value):
 return (value is float or value is int) and is_finite(value)

static func _frames_valid(rows, count):
 if not rows is Array or rows.size()<2 or rows.size()>4096:
  return false
 for row in rows:
  if not row is Array or row.size()!=count+1 or not _scalar(row[0]):
   return false
  for i in count:
   var xyz=row[i+1]
   if not xyz is Array or xyz.size()!=3 or not xyz.all(_scalar):
    return false
 return true

static func _contacts_valid(curve, count):
 if not curve is Array or curve.size()!=count:
  return false
 for foot in curve:
  if not foot is Array or foot.size()!=2:
   return false
  for strength in foot:
   if not _scalar(strength) or strength<0.0 or strength>1.0:
    return false
 return true

static func integrate(info, source):
 if source.is_empty():
  return
 if source.get("order")!=info.order or not source.get("clips") is Dictionary or not source.get("contacts",{}) is Dictionary:
  push_warning("GEN002: unmatched hero joint order or invalid clip data")
  return
 var accepted=[]
 for action in ACTIONS:
  var key=action
  if not source.clips.has(key):
   key={"spar":"fight","swim":"swin"}.get(action,action)
  if not source.clips.has(key):
   continue
  var rows=source.clips[key]
  if not _frames_valid(rows,info.order.size()):
   push_warning("GEN002: invalid frames for "+action)
   continue
  var target=action+"_0"
  if action in ["walk","run"]:
   var curve=source.get("contacts",{}).get(key)
   if not _contacts_valid(curve,rows.size()):
    push_warning("GEN002: keeping original stride, no valid contacts for "+action)
    continue
   info.contacts[target]=curve
  # Do not replace the default used by dozens of background characters.
  info.clips[target]=rows
  accepted.append(action)
 print("GEN002 hero clips: ",accepted)
