extends SceneTree
const Driver = preload("res://physics/city_driver.gd")
const Hero = preload("res://physics/city_player.gd")
class Context extends Node3D:
 var p := Vector2.ZERO
 var street = {"driver":null,"ride":null}
 var raining := false
 var yaw := 0.0
 var panic_points := 0
 var east := false
 var player := Node3D.new()
 var velocity := Vector2.ZERO
 var flying := false
 var immersed := false
 var afloat := false
 var knocked := 0.0
 func forward(y):return Vector2(-sin(y),-cos(y))
 func note(text):print(text)
func _initialize():
 go.call_deferred()
func go():
 var g = Context.new()
 root.add_child(g)
 g.add_child(g.player)
 var ai=Driver.new()
 var d={"yaw":0.0,"i":1,"impact":Vector2.ZERO,"p":Vector2(0,-4),"speed":9.0,"target":"road","person":g,"ob":g,"limit":10.0,"wait":0.0}
 ai.configure(g,d)
 var c=CollisionShape3D.new()
 var h=ConvexPolygonShape3D.new()
 h.points=PackedVector3Array([Vector3.LEFT,Vector3.RIGHT,Vector3.UP,Vector3.FORWARD])
 c.shape=h
 ai.add_child(c)
 ai.position=Vector3(0,0,-4)
 g.add_child(ai)
 var player=Hero.new()
 g.street.exiting=0.0
 player.configure(g)
 g.add_child(player)
 await physics_frame
 await physics_frame
 print("direction ",ai.nose(), "Step ",ai.step_traffic(0.01,Vector2(0,-10),10.0)," velocity ",ai.road_velocity()," in motion ",d.speed," hero velocity ",player.velocity)
 print("Radar bodies ",player.radar.get_overlapping_bodies().size()," manual ",ai.is_physics_processing()," Hero ",player.city_step(0.01,Vector2.ZERO))
 ai.begin_reckless()
 ai.step_traffic(0.01,Vector2(0,-10),10.0)
 ai.city_crash(Vector3(0,1,0),Vector3.LEFT,5.0,true)
 print("dazed ",ai.state," CCD ",ai.continuous_cd," Mask ",ai.collision_mask)
 await physics_frame
 g.free()
 quit()
