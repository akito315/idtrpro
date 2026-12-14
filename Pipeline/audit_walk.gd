extends SceneTree
const Motion=preload("res://scripts/motion.gd")
func _initialize(): call_deferred("measure")
func measure():
 var a=preload("res://scripts/assets.gd").new()
 var hero=a.make(root,"man0")
 var b=hero.get_meta("rig")
 b.floor_sample=func(_q):return 0.
 var args=OS.get_cmdline_user_args()
 var prefix=args[0]
 var stride=float(args[1])
 var speed=float(args[2])
 var duration=stride/speed
 var capture=args.size()>4
 var camera=Camera3D.new()
 if not capture:camera.free()
 if capture:
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
  root.size=Vector2i(232,290)
  root.add_child(camera)
  camera.projection=Camera3D.PROJECTION_ORTHOGONAL
  camera.size=2.05
  var sun=DirectionalLight3D.new()
  root.add_child(sun)
  sun.rotation_degrees=Vector3(-36,128,0)
  var env=Environment.new()
  env.background_mode=Environment.BG_COLOR
  env.background_color=Color("97989a")
  env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
  env.ambient_light_color=Color("e3e3e3")
  env.ambient_light_energy=.69
  camera.environment=env
 var file=FileAccess.open(prefix+".csv",FileAccess.WRITE)
 file.store_line("frame,side,support,heel_mm,toe_mm,ankle_z,ankle_x,knee_forward,knee_angle,hand_z,hand_x,hip_y,delta_angle")
 var last={}
 for i in range(-47,48):
  var t=1.+i/47.
  hero.position=Vector3(0,0,-t*stride)
  Motion.pose(hero,t*duration,float(args[3]) if args.size()>3 else 1.,"walk",TAU*t)
  for side in 2:
   var k=str(side)
   var foot=b["ankle"+k]
   var heel=foot.to_global(Vector3(0,-.1095,.05))
   var toe=foot.to_global(Vector3(0,-.1095,-.13))
   var knee=b["knee"+k].global_position
   var hip=b["leg"+k].global_position
   var wrist=b["wrist"+k].global_position
   var ankle=foot.global_position
   var bend=rad_to_deg((knee-hip).angle_to(ankle-knee))
   var max_delta=0.
   for part in ["arm","elbow","leg","ankle","knee"]:
    var name=part+k
    var rot=b[name].quaternion
    if last.has(name):max_delta=maxf(max_delta,rad_to_deg(rot.angle_to(last[name])))
    last[name]=rot
   if i>=0:
    var support=Motion.contacts.walk[i][side]
    file.store_csv_line(PackedStringArray([i,side,support,heel.y*1000,toe.y*1000,ankle.z,ankle.x,(hip.z+ankle.z)*.5-knee.z,bend,wrist.z-hero.position.z,wrist.x,hip.y,max_delta]))
  if i>=0 and capture:
   var focus=hero.position+Vector3(0,.893,0)
   camera.look_at_from_position(focus+(Vector3(-3,0,-.7) if args.size()==5 else Vector3(-.1,0,-3)),focus)
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(prefix+"%02d.png"%i)
 file.close()
 quit()
