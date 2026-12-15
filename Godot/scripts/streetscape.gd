extends RefCounted
# Facade fixtures and market textiles share per-block draw calls.
var bins={}
var lot_group=-1
var rng=RandomNumberGenerator.new()
var frame=Transform3D.IDENTITY
const LINEN=["87363a","cca974","efe5c9","356779","253249","9b4e27","58706a","ab7876"]
func add(kind,center,axes,color):
 var position=frame*center
 var tag=Vector4i(floori(position.x/42.),floori(position.z/42.),kind,lot_group)
 if not bins.has(tag):bins[tag]=[]
 bins[tag].append([Transform3D(frame.basis*axes,position),Color(color)])
func box(center,size,color):
 add(0,center,Basis.from_scale(size),color)
func rod(a,b,r,color):
 var axis=(b-a).normalized()
 var rot=Basis(Quaternion(Vector3.UP,axis))
 add(1,(a+b)*.5,rot*Basis.from_scale(Vector3(r,a.distance_to(b),r)),color)
func bulb(x,r,color):
 add(2,x,Basis.from_scale(Vector3.ONE*r),color)
func clothes(lot):
 var y=rng.randf_range(3.48,4.31)
 var w=lot.w*.81
 for side in [-1,1]:
  var x=w*side
  rod(Vector3(x,y-.85,-.18),Vector3(x,y,.62),.023,"694c37")
  rod(Vector3(x,y,-.14),Vector3(x,y,.62),.021,"444342")
 var last=Vector3(-w,y,.62)
 for j in 9:
  var f=(j+1)/9.
  var pt=Vector3(lerpf(-w,w,f),y-.27*sin(f*PI),.62)
  rod(last,pt,.009,"332e25")
  last=pt
 for j in int(2.*w/.83):
  var x=-w+.57+.83*j
  if rng.randf()<.21:continue
  var width=rng.randf_range(.43,.78)
  var height=rng.randf_range(.57,1.26)
  var level=y-.27*cos(x/w*PI*.5)
  var basis=Basis(Vector3.FORWARD,rng.randf_range(-.084,.084))
  add(3,Vector3(x,level,.622),basis*Basis.from_scale(Vector3(width,height,1)),LINEN[rng.randi_range(0,LINEN.size()-1)])
  for side in [-1,1]:
   box(Vector3(x+side*width*.39,level+.012,.632),Vector3(.021,.078,.039),"ce9a62")
func utility(lot):
 var x=lot.w-.23
 var h=4.52
 rod(Vector3(x,.25,.145),Vector3(x,h,.145),.052,"6c726e")
 rod(Vector3(x,.25,.145),Vector3(x,.128,.4),.054,"585a58")
 rod(Vector3(x,h,.145),Vector3(x,h+.29,-.44),.053,"77736a")
 for i in 4:
  rod(Vector3(x,.57+i,.145),Vector3(x,.62+i,.145),.063,"3b3a36")
 for j in 2:
  var z=.105
  var c=Vector3(x-.32,1.41+j*.42,z)
  box(c,Vector3(.32,.36,.17),"777969")
  box(c+Vector3(0,.035,.091),Vector3(.164,.093,.018),"292c2e")
  for i in 4:box(c+Vector3(.033*i-.049,.033,.102),Vector3(.022,.041,.004),"d8c6a6")
  rod(c-Vector3(0,.18,0),c-Vector3(0,1.3,0),.015,"302d26")
func portico(lot):
 var w=lot.w*.82
 # Recessed brass edges and a staggered row of under-canopy lights.
 box(Vector3(0,3.43,.43),Vector3(2*w,.13,1.92),"3d3935")
 box(Vector3(0,3.43,1.4),Vector3(2*w,.075,.045),"c6a06a")
 for j in int(w*1.52):
  var x=-w+.5+j*1.29
  rod(Vector3(x,3.45,-.17),Vector3(x,3.45,1.37),.028,"b69059")
  bulb(Vector3(x,3.35,1.15),.063,"ffe7a3")
func garlands():
 var w=6.4
 for s in [-1,1]:
  rod(Vector3(s*w,-.18,0),Vector3(s*w,6.27,0),.062,"59452e")
  for h in [.3,1.37,3.2,5.7]:rod(Vector3(s*w,h,0),Vector3(s*w,h+.09,0),.075,"bf9044")
 for row in 2:
  var prev=Vector3(-w,6.21-row*.39,0)
  for i in 1+32:
   var f=i/32.
   var point=Vector3((2*f-1)*w,6.21-row*.39-(.54+.22*row)*absf(sin(f*PI*2)),0)
   if i:rod(prev,point,.013,"46362d")
   prev=point
   if row:
    if i%2:continue
    var q=point-Vector3(0,.36 if i%4 else .194,0)
    rod(q,point,.006,"4c4231")
    bulb(q,.052,"ffdfa1")
   else:
    for j in 5:
     var u=clampf((i+j*.2)/32.,0.,1.)
     bulb(Vector3((u*2.-1.)*w,6.21-.54*absf(sin(u*PI*2)),0),rng.randf_range(.047,.066),"df751e" if i%3 else "efbb4c")
func build(game):
 rng.seed=842
 var address=0
 for index in game.a.plan.lots.size():
  var lot=game.a.plan.lots[index]
  lot_group=index if game.a.delivery.lots.get(index,"keep")=="replace" else -1
  if lot.kind==3 or lot.get('rebuilt',false):continue
  var rot=Basis(Vector3.UP,lot.a)
  var front=Vector2(lot.x+lot.s*lot.d,lot.z+lot.c*lot.d)
  frame=Transform3D(rot,game.a.at(front))
  address+=1
  if lot.kind==2:
   var arcade=game.a.make(game.city,"arcade"+str((address+int(absf(lot.x)*13))%8))
   game.a.delivery.detail(index,arcade)
   arcade.transform=frame
   arcade.scale=Vector3(lot.w*.181,1.,1.)
   for piece in arcade.get_children():piece.visibility_range_end=141.
  else:
   if lot.kind==1 and lot.w>2.3 and address%4!=0:
    var veranda=game.a.make(game.city,"chawl"+str(address%3))
    game.a.delivery.detail(index,veranda)
    veranda.transform=frame
    veranda.scale=Vector3(minf(1.67,lot.w*.39),1.,1.)
    for piece in veranda.get_children():piece.visibility_range_end=74.
   if rng.randf()<.79:utility(lot)
   if rng.randf()<.62:clothes(lot)
 lot_group=-1
 for where in [Vector2(-20,-71),Vector2(-24,-82),Vector2(-28,-92)]:
  frame=Transform3D(Basis(Vector3.UP,.359),game.a.at(where))
  garlands()
 var shapes=[game.a.unit("unit"),game.a.unit("pole"),game.a.unit("orb"),game.a.unit("cloth")]
 var decor=Node3D.new()
 decor.name="StreetDetails"
 game.city.add_child(decor)
 for k in bins:
  var batch=MultiMesh.new()
  batch.transform_format=MultiMesh.TRANSFORM_3D
  batch.use_colors=true
  batch.mesh=shapes[k.z]
  batch.instance_count=bins[k].size()
  for j in batch.instance_count:
   var item=bins[k][j]
   batch.set_instance_transform(j,item[0])
   batch.set_instance_color(j,item[1])
  var view=MultiMeshInstance3D.new()
  view.multimesh=batch
  view.visibility_range_end=82. if k.z!=3 else 110.
  view.extra_cull_margin=.26
  view.material_override=game.a.mat("linen" if k.z==3 else "fixtures")
  decor.add_child(view)
  game.a.delivery.detail(k.w,view)
