extends RefCounted
static var clips={}
static var joints=[]
static var moves=[]
static func setup(info):
 joints=info.order
 clips=info.clips
 moves=clips.keys()
 # Convert once per shared clip. Shortest-arc interpolation avoids wrap at the crawl recovery.
 for clip in clips.values():
  for row in clip:
   for i in joints.size():
    var r=row[i+1]
    row[i+1]=Quaternion.from_euler(Vector3(r[0],r[1],r[2]))
static func pose(person,t,power=1.,style="walk",phase=0.):
 var id=person.get_meta("cast",0)
 var pace=[1.,.92,.83,1.15,1.06,1.01,.72,1.17,1.09,.91,1.,1.04,.9,.98,.85,.81,1.09,.9,1.01,1.15,.95,.97,.77,1.03,1.13,.96,1.04,1.07][id]
 var u=t*.5*pace
 var blend=1.
 var low=""
 if style=="walk":
  if power<.09:style="idle"
  else:
   u=phase/TAU
   if power>1.:
    low="walk"
    style="run"
    blend=clampf(power-1.,0.,1.)
   elif power<1.:
    blend=power
    low="idle"
 elif style in ["swim","jump","fall","recover","eat","smoke","shield"]:u=phase
 elif style=="dance":u=t*.5
 var b=person.get_meta("rig")
 var sample=fposmod(u,1.)*47.
 var j=int(sample)
 var part=sample-j
 var first=clips[style][j]
 var second=clips[style][j+1]
 var base=clips[low][j] if low!="" else null
 var bob=lerpf(first[0],second[0],part)
 b.body.position.y=lerpf(base[0],bob,blend) if base!=null else bob
 for i in joints.size():
  var node=b[joints[i]]
  var q=first[i+1].slerp(second[i+1],part)
  if base!=null:q=base[i+1].slerp(q,blend)
  node.quaternion=q
 if style in ["walk","idle","run"]:
  if id==6:
   b.chest.rotation.x-=.35
   b.neck.rotation.x+=.26
   for a in [b.elbow0,b.elbow1]:a.rotation.x+=.56
  if id in [1,2,3,11,13,15,17,19,21,22]:
   b.elbow1.rotation.x+=.65 if id!=3 else .98
   b.arm1.rotation.y+=.42
   b.hem.rotation.x=.078+.052*sin(phase)
  if id in [5,7,8]:b.chest.rotation.x-=.09
 for k in ["eat","smoke","phone"]:
  if b.has(k):b[k].visible=style==k
 b.contact.visible=style not in ["swim","hang","jump","seat"]
 b.skeleton.set_bone_pose_position(1,b.body.position)
 for i in joints.size():b.skeleton.set_bone_pose_rotation(b.bindings[i],b[joints[i]].quaternion)
