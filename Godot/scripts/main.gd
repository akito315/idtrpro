extends Node3D
var a=preload("assets.gd").new()
var env=Environment.new()
var sun=DirectionalLight3D.new()
var cam=Camera3D.new()
var city=Node3D.new()
var player
var p=Vector2(-2.42,68)
var night=false
var sky=ShaderMaterial.new()
var lamps=[]
func lighting():
 var w=WorldEnvironment.new()
 add_child(w)
 w.environment=env
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky.shader=preload("res://shaders/sky.gdshader")
 sky.set_shader_parameter("clouds",a.tex("stucco","color"))
 env.sky.sky_material=sky
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.fog_enabled=true
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=.91
 var lens=MeshInstance3D.new()
 lens.mesh=QuadMesh.new()
 lens.mesh.size=Vector2(2,2)
 lens.extra_cull_margin=2048.
 lens.cast_shadow=0
 var grading=ShaderMaterial.new()
 grading.shader=preload("res://shaders/lens.gdshader")
 grading.render_priority=111
 lens.material_override=grading
 cam.add_child(lens)
 add_child(sun)
 var bounce=DirectionalLight3D.new()
 bounce.name="CoolSky"
 add_child(bounce)
 bounce.light_color=Color("e7ecff")
 bounce.light_energy=.31
 bounce.light_specular=.36
 bounce.look_at_from_position(Vector3(8,6,4),Vector3.ZERO)
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=62
 sun.shadow_bias=.043
 sun.shadow_normal_bias=.82
 sun.light_angular_distance=1.05
 sun.look_at_from_position(Vector3(-31,39,-100),Vector3.ZERO)
 for i in 7:
  var lamp=OmniLight3D.new()
  city.add_child(lamp)
  lamp.omni_range=13.
  lamp.light_color=Color("ffbc75") if i%3 else Color("87caff")
  lamp.light_energy=4.6
  lamp.omni_attenuation=1.22
  lamps.append(lamp)
 change_time(false)

func change_time(to_night):
 night=to_night
 a.night=1. if night else 0.
 sky.set_shader_parameter("dusk",a.night)
 for m in a.materials.values():m.set_shader_parameter("dusk",a.night)
 env.ambient_light_color=Color("8699d4") if night else Color("d6e4fc")
 env.ambient_light_energy=.28 if night else .321
 get_node("CoolSky").light_energy=.13 if night else .32
 env.fog_density=.011 if night else .0025
 env.fog_light_color=Color("263454") if night else Color("ffe6c2")
 env.fog_light_energy=.66 if night else .568
 env.fog_sun_scatter=.004 if not night else .03
 sun.light_color=Color("9cbcff") if night else Color("ffdfa9")
 sun.light_energy=.45 if night else .81
 place_lights()

func place_lights():
 for lamp in lamps:lamp.visible=night
 if not night:return
 var pool=a.plan.lamps.duplicate()
 pool.sort_custom(func(x,y):return p.distance_squared_to(Vector2(x[0],x[2]))<p.distance_squared_to(Vector2(y[0],y[2])))
 for i in lamps.size():
  lamps[i].position=a.at(Vector2(pool[i][0],pool[i][2]),pool[i][1]-.53)

const Motion=preload("motion.gd")
const Wardrobe=preload("wardrobe.gd")
const Atlas=preload("atlas.gd")
const STEPS=[["tea","bazaar","mill","river","drive"],["bkc","bazaar","post","fort","rail"],["film","sion","rail","one"],["art","post","fort","station","gate","bazaar"],["mill","bazaar","kala","drive"],["one","bkc","rail"],["fort","sion","gate","mill","river"]]
const STATION=Vector2(80,99)
const GHAT=Vector2(-7,69)
const SWIM=Vector2(-4,-40)
var atlas
var street
var music
var data
var ui
var trial
var east=false
var river=Node3D.new()
var carts=[]
var reels=[]
var point_light
var aim
var yaw=0.
var view=0.
var pitch=.098
var manual=0.
var time=0.
var phase=0.
var jump=0.
var vy=0.
var velocity=Vector2.ZERO
var energy_lock=false
var vitals=[100.,100.,8.,100.]
var panel=""
var message=""
var msg=0.
var hidden=false
var aerial=false
var objective=-1
var job=-1
var stage=0
var timer=0.
var soup=100.
var beats=0
var dancing=0.
var zone=""
var next_save=0.
var in_test=false
var frozen=false
var visitors=[]
var arrive=0.
var boarded=0.
var reel_marker=[]
var river_stamps=[Vector2(-5,47),Vector2(-7,-77),Vector2(17,1)]
var last_night=false
var gesture=""
var length=0.
func forward(a0):return Vector2(-sin(a0),-cos(a0))
func angle(v):return atan2(-v.x,-v.y)
func key(k):return Input.is_physical_key_pressed(k)
func input_axis():
 return Vector2(int(key(KEY_D) or key(KEY_RIGHT))-int(key(KEY_A) or key(KEY_LEFT)),int(key(KEY_S) or key(KEY_DOWN))-int(key(KEY_W) or key(KEY_UP)))

func _ready():
 var args=OS.get_cmdline_user_args()
 in_test="--shots" in args or "--test" in args or "--travel" in args
 if in_test:seed(875)
 atlas=Atlas.new(a.plan,in_test)
 data=atlas.data
 music=preload("sound.gd").new(self)
 add_child(city)
 add_child(river)
 river.visible=false
 add_child(cam)
 cam.current=true
 cam.fov=56.
 cam.near=.084
 cam.far=520
 lighting()
 a.make(city,"city")
 preload("streetscape.gd").new().build(self)
 for c in a.plan.carts:
  var s=a.make(city,"cart")
  s.position=a.at(Vector2(c[0],c[1]))
  s.rotation.y=c[2]
  carts.append(s)
 player=a.make(self,"man0")
 player.position=a.at(p)
 street=preload("street.gd").new(self)
 for k in a.plan.films:
  var r=a.ring(city,a.at(atlas.point(k),.82),.225,"ffe49a")
  r.rotation.x=PI*.5
  reels.append(r)
 aim=a.ring(self,Vector3.ZERO,1.48,"ffd263")
 trial=preload("events.gd").new(self)
 var layer=CanvasLayer.new()
 add_child(layer)
 ui=preload("hud.gd").new()
 ui.g=self
 layer.add_child(ui)
 ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 get_window().files_dropped.connect(drop_files)
 if "gangaSeals" not in data:data.gangaSeals=0
 atlas.explore(p)
 follow(0.)
 update_city()
 print("MITHI READY")
 if "--test" in args or "--shots" in args or "--travel" in args:
  frozen=true
  await preload("test.gd").new().run(self,args)

func drop_files(paths):
 if paths.size()==1 and paths[0].get_extension()=="json":
  note("舊版進度已合併" if atlas.legacy(paths[0]) else "未能識別舊版進度檔")

func river_visit():
 if street.plates>0:
  note("通緝期間未能搭車")
  return
 if job>=0:end_task(false,"離開任務")
 if street.driver:
  street.speed=0.
  street.leave()
  if street.driver:return
 east=not east
 a.east=east
 city.visible=not east
 river.visible=east
 p=GHAT if east else STATION
 if east and river.get_child_count()==0:
  a.make(river,"riverfront")
  var plane=PlaneMesh.new()
  plane.size=Vector2(185,460)
  var surface=MeshInstance3D.new()
  surface.mesh=plane
  surface.material_override=a.mat("ganges")
  surface.position.x=72
  river.add_child(surface)
  for i in 24:
   var v=a.make(river,"man"+str(Wardrobe.GHATS[i%Wardrobe.GHATS.size()]))
   v.rotation.y=randf()*TAU
   v.position=a.at(Vector2(randf_range(-9.7,-1.2),-81.+i*7.+randf_range(-1.5,1.5)))
   visitors.append(v)
  for q in river_stamps:reel_marker.append(a.ring(river,a.at(q,.6),.37,"ffda81"))
 yaw=0.
 view=-.43 if east else 0.
 velocity=Vector2.ZERO
 jump=0.
 vy=0.
 objective=-1
 atlas.last=Vector2.INF
 atlas.explore(p,east)
 pay(1250)
 note("夜車抵達瓦拉納西　恒河河壇　　M 睇地圖" if east else "返到孟買　Sion 站")
 player.position=a.at(p)
 update_city()
 follow(0.)

func note(t):
 message=t
 msg=3.1

func pay(v):
 data.paid+=v
 atlas.changes=true
 atlas.save()

func target():
 if job>=0:return atlas.point(STEPS[job][stage])
 if objective==13:return GHAT if east else STATION
 if objective>=0:
  if east:return SWIM if objective==2 else GHAT
  return STATION if objective==2 else atlas.point(Atlas.VENUES[objective])
 return Vector2.INF

func near_activity():
 if east:
  if p.distance_to(GHAT)<5:return 13
  if p.distance_to(SWIM)<5:return 2
  return -1
 if objective>=0 and target().distance_to(p)<6:return objective
 for i in Atlas.VENUES.size():
  if i==2:continue
  if p.distance_to(atlas.point(Atlas.VENUES[i]))<5.8:return i
 return -1

func title(i):
 if i==13:return "夜車往孟買" if east else "夜車往瓦拉納西"
 return Atlas.GAMES[i] if i<6 else Atlas.TASKS[i-6]

func doctor_near():
 return not east and job<0 and not street.driver and p.distance_to(atlas.point("sion")+Vector2(3.55,-.83))<3.2
func checkpoint():
 if doctor_near():
  vitals[0]=100.
  vitals[3]=100.
  pay(350)
  note("Sion 診站　生命及理智回滿　−₹350")
  return
 if near_activity()>=0 and job<0:
  var id=near_activity()
  if id==2 and not east:id=13
  activate(id)

func activate(id):
 toggle("")
 if id==13:
  if east and p.distance_to(GHAT)<5 or not east and p.distance_to(STATION)<6:river_visit()
  else:
   objective=13
   note("跟住黃色路線到車站，按 E 搭夜車")
  return
 if job!=-1:end_task(false,"轉換行程")
 objective=-1
 if id<6:
  trial.start(id)
  return
 if east:
  note("返到孟買先可以開始呢段任務")
  return
 job=id-6
 stage=0
 beats=0
 soup=100.
 timer=[90.,165.,140.,100.,140.,140.,85.][job]
 street.garage([0,1,0,3,0,1,1][job])
 if job==3:street.wanted(3)
 note(Atlas.TASKS[job]+"　跟住地圖行")

func end_task(won,why):
 if job>=0 and won:
  if job<4:data.stories|=1<<job
  else:data.jobs|=1<<(job-4)
  music.fx("chime")
  vitals[3]=100.
  pay(0)
 if job==3:street.clear_heat()
 job=-1
 stage=0
 objective=-1
 note(why)

func task(dt,old_speed):
 if job<0:return
 timer-=dt
 if job==0:
  soup-=maxf(0.,absf(street.lean)-.168)*dt*10.+maxf(0,absf(street.speed-old_speed)-dt*14)*.51
 if timer<0 or soup<80:
  end_task(false,"挑戰失敗　按 J 再試")
  return
 if p.distance_to(target())>5.1:return
 if job==1:return
 if job==2 and stage==2:
  trial.start(0)
  return
 if job==2 and stage==3:return
 advance()

func advance():
 stage+=1
 music.fx("chime")
 if stage>=STEPS[job].size():end_task(true,"完成　"+Atlas.TASKS[job])

func film_beat():
 if job!=1 or p.distance_to(target())>5.1 or abs(street.speed)>1.6:return
 if stage==4 and street.driver:
  note("按 F 落車再跳舞")
  return
 if absf(fposmod(timer+.5,1)-.5)>.185:
  note("等光點入到中間金色格再按")
  return
 if dancing>0:return
 dancing=.51
 if stage==4:beats+=1
 if stage!=4 or beats>=3:advance()

func tea():
 if not east:
  var ok=false
  for ob in carts:
   if ob.visible and ob.position.distance_to(a.at(p))<5.1:ok=true
  if not ok:note("行近茶檔先可以買奶茶");return
 pay(15)
 gesture="eat"
 length=2.
 vitals=[min(100,vitals[0]+15),100.,max(0,vitals[2]-37),min(100,vitals[3]+30)]
 note("奶茶　−₹15　耐力回滿")

func update_city():
 var q=target()
 aim.visible=q!=Vector2.INF
 if aim.visible:aim.position=a.at(q,.19)
 atlas.explore(p,east)
 if east:
  for i in river_stamps.size():
   reel_marker[i].visible=not (int(data.gangaSeals)&(1<<i))
   if reel_marker[i].visible and p.distance_to(river_stamps[i])<2.8:
    data.gangaSeals=int(data.gangaSeals)|(1<<i)
    music.fx("chime")
    note("恒河印章　%d / 3"%atlas.count(data.gangaSeals))
    pay(0)
  return
 for i in a.plan.films.size():
  var k=a.plan.films[i]
  reels[i].rotation.y=time
  reels[i].visible=not (data.reels&(1<<i))
  if reels[i].visible and p.distance_to(atlas.point(k))<3.1:
   data.reels|=1<<i
   note("拾到膠卷　%d / 10"%atlas.count(data.reels))
   music.fx("chime")
   pay(0)
 for i in a.plan.stamps.size():
  if not (data.stamps&(1<<i)) and p.distance_to(atlas.point(a.plan.stamps[i]))<6.6:
   data.stamps|=1<<i
   note("新地標　%d / 9"%atlas.count(data.stamps))
   music.fx("chime")
   pay(0)

func walk(dt,axis):
 var run=key(KEY_SHIFT) and not energy_lock and vitals[2]<96
 var move=(forward(view)*(-axis.y)+forward(view-PI*.5)*axis.x).limit_length(1.)
 var maxv=6.7 if run else 2.84
 if vitals[3]<16:maxv*=.68
 velocity=velocity.move_toward(move*maxv,dt*(19. if move!=Vector2.ZERO else 23.))
 var q=p+velocity*dt
 if east:
  q.y=clampf(q.y,-87.,87.)
  q.x=clampf(q.x,-13.2,20.42 if absf(q.y-2.)<7.2 else -.22)
  if p.x>0 and absf(q.y-2.)>=7.2:q=p
  for i in range(0,16,3):
   var center=Vector2(-12.16,i*11-82.5)
   if q.distance_to(center)<1.95:q=center+center.direction_to(q)*1.95
  p=q
 else:p=atlas.slide(p,velocity*dt,.347)
 vy-=19.1*dt
 jump=maxf(0.,jump+vy*dt)
 if jump==0:vy=0.
 var v=velocity.length()
 if v>.12:yaw=lerp_angle(yaw,angle(velocity),1.-exp(-dt*12.))
 var old=phase
 phase+=v*dt*lerpf(3.39,2.29,min(1.,v/6.7))
 if int(old/PI)!=int(phase/PI) and jump==0:music.fx("step")
 player.position=player.position.lerp(a.at(p,jump),1.-exp(-dt*22))
 player.position.x=p.x
 player.position.z=p.y
 player.rotation=Vector3(0,yaw,0)
 if length>0 and v<.3 and jump==0:
  Motion.pose(player,time,0.,gesture,clampf(1.-length/2.,0,.999))
 else:
  length=0
  Motion.pose(player,time if dancing<=0 else time*2,min(2.,v*.38),"dance" if dancing>0 else ("jump" if jump>0 else "walk"),clampf((6.5-vy)/13.,0,.999) if jump>0 else phase)
 if v>3.1:vitals[1]=maxf(0,vitals[1]-dt*6)
 if vitals[1]<2:energy_lock=true
 if vitals[1]>19:energy_lock=false

func follow(dt):
 var v=street.driver!=null
 if manual<=0 and v:view=lerp_angle(view,yaw,1.-exp(-4.1*dt))
 if aerial:
  cam.look_at_from_position(a.at(p,97)+Vector3(0,0,46),a.at(p+Vector2(0,-13)))
  return
 var f=forward(view)
 var dir=Vector3(f.x,0,f.y)
 var base=a.at(p,1.54+minf(.49,jump*.55) if not v else 1.88)
 var s=Vector3(-f.y,0,f.x)*(.49 if not v else 0.)
 var dist=6.48 if v else 3.45
 if not east:
  for i in range(2,14):
   var length=i*dist/13.
   if atlas.solid(p-f*length+Vector2(s.x,s.z),.21,true):
    dist=maxf(.57,length-.36)
    break
 elif p.x-f.x*dist< -14.2:dist=clampf((p.x+14.2)/maxf(.02,f.x),.56,dist)
 var look=dir*cos(pitch)-Vector3.UP*sin(pitch)
 var pos=base+s-look*dist+Vector3.UP*(.76 if v else 0.)
 pos.y=maxf(a.ground(Vector2(pos.x,pos.z))+.38,pos.y)
 cam.look_at_from_position(pos,base+s+look*4.7)

func toggle(name):
 panel="" if panel==name else name
 music.radio.stream_paused=panel!=""
 music.engine.stream_paused=panel!=""
 if panel!="":atlas.save()
 ui.queue_redraw()

func _input(e):
 if frozen or not ui:return
 if e is InputEventMouseMotion and panel=="" and trial.mode<0 and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
  view-=e.relative.x*.005
  pitch=clampf(pitch+e.relative.y*.003,-.28,.69)
  manual=2.
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:ui.choose(e.position)
 if e is InputEventKey and e.pressed and not e.echo:press(e.keycode)

func press(k):
 if k==KEY_F11:
  var full=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
  return
 if k==KEY_P:hidden=not hidden;return
 if k==KEY_ESCAPE:
  if panel!="":toggle("")
  elif trial.mode>=0:toggle("pause")
  else:toggle("book")
  return
 if trial.mode>=0:
  if panel=="" :trial.press(k)
  elif k==KEY_Q:toggle("");trial.leave()
  return
 if k==KEY_M:toggle("map");return
 if k==KEY_J:toggle("book");return
 if panel!="":return
 match k:
  KEY_E:checkpoint()
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
   gesture=["wave","spar","smoke","bow","phone","eat"][k-KEY_1]
   length=2.
   if gesture=="eat":
    pay(65)
    vitals[2]=maxf(0,vitals[2]-16)
    note("外賣小食　−₹65")
  KEY_F:
   if not east:
    if street.driver:street.leave()
    else:street.board(street.close_car())
  KEY_H:
   if street.driver:street.sound()
  KEY_U:street.mod_car()
  KEY_Y:
   if job==2 and stage==3 and p.distance_to(target())<5.1:
    end_task(true,"導演收到膠卷　"+("交易曝光" if data.deal else "誠信結局"))
   elif job!=3:street.settle()
  KEY_X:
   if job==2 and stage==3 and p.distance_to(target())<5.1:
    data.deal=true
    end_task(true,"將膠卷交畀製片人　秘密結局")
  KEY_T:tea()
  KEY_R:
   music.station=(music.station+1)%3
   music.tune()
   note(["收音機關閉","Monsoon FM　雨停咗，跟住海風過橋。","Gully After Dark　尾班車之前，再嚟一首！"][music.station])
  KEY_V:
   music.mute=not music.mute
   AudioServer.set_bus_mute(0,music.mute)
  KEY_N:change_time(not night)
  KEY_G:aerial=not aerial
  KEY_B:activate(5)
  KEY_SPACE:
   if job==1:film_beat()
   elif street.driver:street.sound()
   elif jump==0 and vitals[1]>8:
    vy=6.5
    vitals[1]-=8

func _process(delta):
 if frozen:return
 ui.queue_redraw()
 if panel!="":return
 var dt=minf(delta,.12)
 time+=dt
 msg-=dt
 manual-=dt
 dancing-=dt
 length-=dt
 if trial.mode>=0:
  trial.tick(dt)
  return
 var axis=input_axis()
 var old_speed=street.speed
 var n=ceili(dt/.03)
 for _i in n:
  if street.driver:street.drive(dt/n,axis)
  else:walk(dt/n,axis)
  if not east:street.tick(dt/n)
 if east:
  for i in visitors.size():Motion.pose(visitors[i],time+i,0.,["point","bow","serve","wave"][i%4] if sin(time*.55+i)>.55 else "idle")
 vitals[1]=minf(100,vitals[1]+(dt*10. if velocity.length()<3.1 or street.driver else 0.))
 vitals[2]=minf(100,vitals[2]+dt*.139)
 vitals[3]=clampf(vitals[3]+dt*(-1.45 if street.plates>0 and not (street.driver and street.driver.i==1 and street.upgraded()) else .4),0.,100.)
 vitals[0]=minf(100,vitals[0]+dt*(-2. if vitals[2]>=99 else .128))
 if vitals[0]<=0:
  street.clear_heat()
  pay(900)
  vitals=[100.,100.,12.,100.]
  end_task(false,"急救完成　−₹900")
 task(dt,old_speed)
 update_city()
 if time>=next_save:
  place_lights()
  next_save=time+1.26
  atlas.save()
 follow(dt)

func _exit_tree():
 if atlas:atlas.save()

# Author mode uses a temporary passport. No write-through into the travel save.
var author=false
var real_atlas
var home={}
func test_mode():
 if trial.mode>=0:return
 if job>=0:end_task(false,"已取消行程")
 street.clear_heat()
 if street.driver:
  street.speed=0.
  street.leave()
  if street.driver:
   note("請先喺空曠位置落車")
   return
 if not author:
  atlas.save()
  home={"pos":p,"east":east,"night":night,"vitals":vitals.duplicate(),"yaw":yaw,"view":view,"pitch":pitch}
  real_atlas=atlas
  atlas=Atlas.new(a.plan,true)
  atlas.data=data.duplicate(true)
  atlas.fog=real_atlas.fog.duplicate()
  atlas.ganga=real_atlas.ganga.duplicate()
  atlas.open_count=real_atlas.open_count
  data=atlas.data
  author=true
  note("TEST MODE　兩區全圖已解鎖　進度不會儲存")
 else:
  if east!=home.east:river_visit()
  p=home.pos
  vitals=home.vitals
  yaw=home.yaw
  view=home.view
  pitch=home.pitch
  change_time(home.night)
  atlas=real_atlas
  real_atlas=null
  data=atlas.data
  author=false
  note("已還原正式行程及地圖迷霧")
 reset_pose()
func reset_pose():
 objective=-1
 velocity=Vector2.ZERO
 jump=0.
 vy=0.
 length=0.
 player.position=a.at(p)
 player.rotation=Vector3(0,yaw,0)
 update_city()
 follow(0.)
 ui.queue_redraw()
func warp(i):
 if not author or trial.mode>=0:return
 street.clear_heat()
 if job>=0:end_task(false,"結束測試行程")
 if street.driver:
  street.speed=0.
  street.leave()
  if street.driver:return
 var to_ghat=i==Wardrobe.NODES.size()
 if east!=to_ghat:river_visit()
 p=GHAT if east else atlas.point(Wardrobe.NODES[i])
 yaw=-.43 if east else (PI if i in [0,1,4,5,6] else 0.)
 view=yaw
 pitch=.098
 reset_pose()
 note("TEST MODE　"+Wardrobe.LABELS[i])
