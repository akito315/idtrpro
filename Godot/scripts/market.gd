extends RefCounted
# Metre-scaled, floor-centred Blender exports. Keep the path through each shop clear.
var game
var props={}
var rotors=[]
var lot
var tea_host
var tea_time=0.
var tea_counter
var cup
const CHAIR="plastic_monobloc_chair_01"
const BOX="cardboard_box_01"
const CRATE="plastic_crate_01"
const POT="brass_pot_01"
const FLASK="plastic_thermos"
const CLAY="planter_pot_clay"
func world(x,z):
 return Vector2(lot.x+lot.c*x+lot.s*z,lot.z-lot.s*x+lot.c*z)

func place(key,x,z,height=0.,turn=0.,footprint=Vector2.ZERO):
 if not props.has(key):props[key]=load("res://art/market/"+key+".glb")
 var obj=props[key].instantiate()
 game.city.add_child(obj)
 var p=world(x,z)
 obj.position=game.a.at(p,height)
 obj.rotation.y=lot.a+turn
 for child in obj.find_children("*","MeshInstance3D",true,false):
  if key!="ceiling_fan" and child.mesh and child.get_child_count()==0:
   child.create_convex_collision(true,true)
  child.visibility_range_end=57. if key in ["metal_office_desk","rollershutter_door"] else 35.
  if "blades" in str(child.name):rotors.append(child)
 if footprint!=Vector2.ZERO:
  game.atlas.obstacle(p,footprint*.5,lot.a+turn)
 return obj

func build(g):
 game=g
 for id in [0,6,7,8,35,36,38,39,40,19,25,27,31,159]:
  lot=g.a.plan.lots[id]
  var w=lot.w
  var d=lot.d
  if id in [0,7,8,35,36,39]:
   place("ceiling_fan",.53,d*.42,2.71 if id in [0,35,39] else 2.39)
  match id:
   0:
    place(POT,-1.48,-d*.18,1.044)
    cup=place(FLASK,-.64,-d*.18+.15,1.044,.66)
    tea_counter=world(-.64,-d*.18+.15)
    place(CHAIR,-w+.57,d*.42,.0,1.95,Vector2(.58,.56))
    place(CHAIR,-w+.77,d*.68,.0,1.33,Vector2(.58,.56))
    place(CRATE,w-.44,-1.42,0.,-.18,Vector2(.29,.39))
   6:
    place(CLAY,.1,-d*.18,1.044).scale=Vector3.ONE*1.89
    place(CLAY,-.37,-d*.18,1.044)
    place(CLAY,w-.71,d*.54,0.,0.,Vector2(.59,.59)).scale=Vector3.ONE*2.33
    place(POT,1.13,-d*.18+.14,1.044)
   7:
    place(POT,.34,-d*.18+.14,1.044)
    place(POT,-.09,-d*.18-.04,1.044).scale=Vector3.ONE*.78
    place(CRATE,-w+.44,d*.7,0.,-.12,Vector2(.27,.37))
   8:
    place("rollershutter_door",w-1.02,d+.145,0.,0.).scale=Vector3(1.46,.6,.93)
    place(BOX,-1.2,-d*.18,1.044,.12)
   35:
    place("hand_truck",w-.68,.98,0.,-1.23,Vector2(.56,.64))
    place(BOX,-.53,-d*.18,1.044,-.19)
    place(BOX,-w+.64,d*.42,0.,.4,Vector2(.37,.49))
    place(BOX,-w+.64,d*.42,.342,.27)
   36:
    place(CHAIR,w-.66,-1.1,0.,-1.35,Vector2(.56,.56))
    place(FLASK,1.66,-d*.18,1.044,-.61)
   38:
    for j in 3:place(CRATE,w-.61,d*.7,.264*j,.021*j,Vector2(.27,.38) if j==0 else Vector2.ZERO)
    place("hand_truck",-w+.64,.08,0.,1.12,Vector2(.53,.64))
   39:place(BOX,.92,-d*.18,1.044)
   40:
    place(CHAIR,-w+.62,.68,0.,1.85,Vector2(.56,.56))
    place(FLASK,-.83,-d*.18,1.044,-.23)
   _:
    var side=-1 if id in [19,27,159] else 1
    place("metal_office_desk",side*w*.48,-d*.39,0.,PI,Vector2(1.94,.89))
    place(FLASK,side*w*.48-.74,-d*.39,.79,.48)
    place(CLAY,side*w*.48+.76,-d*.39,.79)
 for shop in g.a.plan.workrooms:
  if int(shop[4]) not in [0,2,5,8,10]:continue
  lot={"x":shop[0],"z":shop[1],"a":shop[2],"c":cos(shop[2]),"s":sin(shop[2])}
  place("old_tyre",-1.31,-shop[3]+1.31,.0,.33,Vector2(.58,.17))
  if int(shop[4])==2:place("old_tyre",-1.12,-shop[3]+1.59,0.,.42,Vector2(.58,.17))

func tick(dt):
 for blade in rotors:
  if blade.global_position.distance_squared_to(game.player.position)<1100.:
   blade.rotate_y(dt*4.85)
 if tea_time>0.:
  tea_time=maxf(0.,tea_time-dt)
  var pour=sin(smoothstep(0.,1.,tea_time/1.7)*PI)
  cup.position.y=game.a.ground(tea_counter)+1.044+.23*pour
  cup.rotation.z=-.69*pour
