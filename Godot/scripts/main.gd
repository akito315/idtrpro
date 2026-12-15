extends Node3D
var a=preload("assets.gd").new()
var env=Environment.new()
var sun=DirectionalLight3D.new()
var cam=Camera3D.new()
var contacts=preload("../physics/city_contacts.gd").new()
var city=Node3D.new()
var player
var story=preload("story.gd").new()
var market=preload("market.gd").new()
var p=Vector2(-2.42,68)
var night=false
var sky=ShaderMaterial.new()
var lamps=[]
func lighting():
 var w=WorldEnvironment.new()
 w.name='WorldEnvironment'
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
 env.tonemap_exposure=.94
 var lens=MeshInstance3D.new()
 lens.mesh=a.unit("screen")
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
 sun.shadow_normal_bias=.49
 sun.directional_shadow_blend_splits=true
 sun.shadow_blur=1.32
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
 env.fog_sun_scatter=.162 if not night else .042
 env.fog_aerial_perspective=.147 if not night else .065
 sun.light_color=Color("9cbcff") if night else Color("ffdfa9")
 sun.light_energy=.45 if night else .81
 if raining:
  env.fog_density+=.006
  sun.light_energy*=.56
  env.fog_light_color=Color("616875" if night else "bbbcb6")
 place_lights()

func place_lights():
 for lamp in lamps:lamp.visible=night
 if not night:return
 var pool=a.plan.lamps.duplicate()
 pool.sort_custom(func(x,y):return p.distance_squared_to(Vector2(x[0],x[2]))<p.distance_squared_to(Vector2(y[0],y[2])))
 for i in lamps.size():
  lamps[i].position=a.at(Vector2(pool[i][0],pool[i][2]),pool[i][1]-.53)

const Fleet=preload("fleet.gd")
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
var gait_speed=0.
var water_blend=0.
var paddle=0.
var step_out=false
var surface_splash=0.
var water_turn=0.
var air_y=0.
var flying=false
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
var detour=false
var declined=false
var itinerary=[]
var comfort=100.
var request_stop=false
var fare
var takeout=false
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
var panic_points=0
var knocked=0.
var length=0.
func forward(a0):return Vector2(-sin(a0),-cos(a0))
func angle(v):return atan2(-v.x,-v.y)
func key(k):return Input.is_physical_key_pressed(k)
func pad():
 var devices=Input.get_connected_joypads()
 return -1 if devices.is_empty() else devices[0]

func brake_held():
 var id=pad()
 return key(int(data.get("handbrake",KEY_CTRL))) or (id>=0 and Input.is_joy_button_pressed(id,JOY_BUTTON_B))

func input_axis():
 var keys=Vector2(int(key(KEY_D) or key(KEY_RIGHT))-int(key(KEY_A) or key(KEY_LEFT)),int(key(KEY_S) or key(KEY_DOWN))-int(key(KEY_W) or key(KEY_UP)))
 var id=pad()
 if id<0 or keys!=Vector2.ZERO:return keys
 var stick=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
 if street.driver or craft or (trial and trial.mode in [3,5]):
  var amount=clampf((absf(stick.x)-.135)/.865,0.,1.)
  var trigger=Input.get_joy_axis(id,JOY_AXIS_TRIGGER_LEFT)-Input.get_joy_axis(id,JOY_AXIS_TRIGGER_RIGHT)
  return Vector2(signf(stick.x)*pow(amount,1.42),trigger if absf(trigger)>.055 else 0.)
 return stick.normalized()*clampf((stick.length()-.17)/.83,0.,1.)

var binding_brake=false
func _ready():
 var args=OS.get_cmdline_user_args()
 in_test="--shots" in args or "--test" in args or "--travel" in args
 if in_test:seed(875)
 atlas=Atlas.new(a.plan,in_test or author)
 if author:
  atlas.data=official.data.duplicate(true)
  atlas.fog=official.atlas.fog.duplicate()
  atlas.ganga=official.atlas.ganga.duplicate()
  atlas.open_count=official.atlas.open_count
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
 rain_setup()
 a.make(city,"city")
 a.delivery.attach(city)
 preload("streetscape.gd").new().build(self)
 market.build(self)
 for c in a.plan.carts:
  var s=a.make(city,"cart")
  s.position=a.at(Vector2(c[0],c[1]))
  s.rotation.y=c[2]
  carts.append(s)
 player=a.make(self,"man0")
 player.position=a.at(p)
 street=preload("street.gd").new(self)
 contacts.install(self)
 for j in 4:
  var r=a.ring(self,Vector3.ZERO,1.,"d6ded2")
  r.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  r.material_override.emission_enabled=false
  r.visible=false
  wake.append(r)
 for path in a.plan.rivers:
  for j in range(1,path.size()):
   var l=path[j-1]
   var b=path[j]
   var at=Vector2(l[0],l[1]).lerp(Vector2(b[0],b[1]),.53)
   if atlas.depth(at)>2. and absf(at.x)<175 and absf(at.y)<145:launch("jet" if j%2 else "boat",city,at)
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
 if not author:get_window().files_dropped.connect(drop_files)
 if "gangaSeals" not in data:data.gangaSeals=0
 atlas.explore(p)
 contacts.sync()
 follow(0.)
 a.delivery.update_lod(cam)
 update_city()
 print("MITHI READY")
 if "--test" in args or "--shots" in args or "--travel" in args:
  frozen=true
  await preload("test.gd").new().run(self,args)

func drop_files(paths):
 if not is_processing():return
 if paths.size()==1 and paths[0].get_extension()=="json":
  note("舊版進度已合併" if atlas.legacy(paths[0]) else "未能識別舊版進度檔")

func river_visit():
 street.stop_ride()
 if street.plates>0:
  note("通緝期間未能搭車")
  return
 if job>=0:end_task(false,"離開任務")
 if street.driver:
  street.speed=0.
  street.leave(true)
  if street.driver:return
 clear_transit()
 east=not east
 a.east=east
 city.visible=not east
 if east:a.delivery.suspend()
 river.visible=east
 p=GHAT if east else STATION
 shore=p
 if east and river.get_child_count()==0:
  a.make(river,"riverfront")
  for z in [-71.,-45.,-9.,11.,31.,56.,69.,81.]:
   launch("jet" if z in [-45.,11.,69.] else "boat",river,Vector2(2.24,z))
  var surface=MeshInstance3D.new()
  surface.mesh=a.unit("surface")
  surface.scale=Vector3(185,1,460)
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
 if job>=0:return atlas.point(itinerary[stage])
 if objective==13:return GHAT if east else STATION
 if objective>=0:
  if east:return SWIM if objective==2 else GHAT
  return STATION if objective==2 else atlas.point(Atlas.VENUES[objective])
 if not east and street and not street.favour.is_empty():return street.favour.to
 return Vector2.INF

func near_activity():
 if east:
  if p.distance_to(GHAT)<5:return 13
  if p.distance_to(SWIM)<5:return 2
  return -1
 if objective>=0 and target().distance_to(p)<6:return objective
 if p.distance_to(STATION)<6:return 13
 for i in Atlas.VENUES.size():
  if i==2:continue
  if p.distance_to(atlas.point(Atlas.VENUES[i]))<5.8:return i
 return -1

func title(i):
 if i==13:return "夜車往孟買" if east else "夜車往瓦拉納西"
 return Atlas.GAMES[i] if i<6 else Atlas.TASKS[i-6]

func doctor_near():
 if east or job>=0 or street.driver or not street:return false
 var doctor=street.local_cast[1][0]
 if not doctor.visible:return false
 var loc=Vector2(doctor.position.x,doctor.position.z)
 if p.distance_to(loc)>=3.2:return false
 for h in street.people:
  if h.ob==doctor:return not h.dead and h.down<=0 and h.run<=0
 return false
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
 street.favour.clear()
 toggle("")
 street.stop_ride()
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
 if east or craft or afloat:
  note("返到孟買陸地先可以開始呢段任務")
  return
 job=id-6
 itinerary=STEPS[job].duplicate()
 if job==1 and randf()<.5:
  itinerary[1]="mill"
  itinerary[3]="art"
 if job==5:
  itinerary[1]=["bkc","station","gate","film"].pick_random()
  comfort=100.
  request_stop=false
 if job==4:
  itinerary[1]=["bazaar","tea","gate"].pick_random()
  itinerary[2]=["kala","school","art"].pick_random()
 if job==6:
  var entries=["fort","sion","gate","mill","river"]
  entries.shuffle()
  itinerary=entries
 if job==3:
  itinerary[2]=["rail","fort","mill"].pick_random()
  itinerary[4]=["d","gate","kala"].pick_random()
 takeout=false
 detour=false
 declined=false
 stage=0
 beats=0
 soup=100.
 timer=[90.,165.,140.,100.,140.,140.,85.][job]
 street.garage([0,1,0,3,0,1,1][job])
 story.begin(self)
 if job==3:street.wanted(3)
 note(Atlas.TASKS[job]+"　跟住地圖行")

func end_task(won,why):
 if is_instance_valid(fare):
  for vehicle in street.cars:
   if vehicle.guest==fare:vehicle.guest=null
  fare.queue_free()
 fare=null
 if not won:story.remaining=0.
 if job>=0 and won:
  story.finish(self)
  if job<4:data.stories|=1<<job
  else:data.jobs|=1<<(job-4)
  music.fx("chime")
  vitals[3]=100.
  pay(0)
 if job>=0 and not won and why.begins_with("挑戰失敗"):
  vitals[3]=maxf(0.,vitals[3]-10.)
 if job==3:street.clear_heat()
 job=-1
 stage=0
 objective=-1
 note(why)

func task(dt,old_speed):
 if job<0:return
 timer-=dt
 if job==5 and stage>0:
  comfort-=maxf(0.,absf(street.speed-old_speed)-dt*10.)*1.87+maxf(0.,absf(street.lean)-.1)*dt*12.
  if comfort<=0. or street.plates>=2:
   end_task(false,"乘客要求即時落車")
   return
 if job==0:
  soup-=maxf(0.,absf(street.lean)-.168)*dt*10.+maxf(0,absf(street.speed-old_speed)-dt*14)*.51
 if timer<0 or soup<80:
  end_task(false,"挑戰失敗　按 J 再試")
  return
 if p.distance_to(target())>5.1:return
 if job==1:return
 if job==4 and (absf(street.speed)>1.6 or street.plates>0):
  if msg<=0:note("擺脫追捕，停低交貨")
  return
 if job==5:
  if not street.driver or street.driver.i!=1 or absf(street.speed)>1.:
   if msg<=0:note("停低的士先可以接送客人")
   return
  if stage==0:
   if street.driver.guest:return
   fare=Fleet.occupant(a,street.driver.ob,1,[18,19,20,26].pick_random(),true)
   street.driver.guest=fare
   note("乘客上車　趕時間，請跟住導航")
  elif not is_instance_valid(fare) or street.driver.guest!=fare:
   end_task(false,"乘客仲喺原本架的士")
   return
  elif stage==1 and not request_stop:
   if msg<=0:note("乘客想買茶　Y 繞去茶檔恢復舒適度　X 直去火車站")
   return
  elif stage==1 and itinerary[1]=="tea":
   comfort=minf(100.,comfort+35.)
   pay(30)
   note("已買奶茶　乘客舒適度 +35")
  elif stage==2:
   fare.reparent(city)
   fare.position=a.at(p+forward(yaw+PI*.5)*1.78)
   street.resident(fare,"wave")
   street.driver.guest=null
   fare=null
 if job==0 and stage==1 and not takeout:
  if msg<=0:note("揀送餐路線　Y 捷徑送熱飯　X 經工場沖菲林")
  return
 if job==2 and stage==2:
  trial.start(0)
  return
 if job==2 and stage==3:return
 advance()

func advance():
 stage+=1
 story.beat(self)
 music.fx("chime")
 if stage>=itinerary.size():
  end_task(true,"完成　"+Atlas.TASKS[job]+("　加演路線" if detour else ""))
 elif stage==1 and job in [1,3,4,6]:
  note(option_text())

func option_text():
 return {1:"Y 去藝術中心加演　X 原定拍攝",3:"Y 轉入市集躲避　X 繼續追逐",4:"Y 加送茶檔　X 原定派送",6:"Y 改跑河岸段　X 原定環城線"}.get(job,"")

func branch(accept):
 if stage!=1 or job not in [1,3,4,6] or detour or declined:return false
 if not accept:
  declined=true
  note("照原定路線")
  return true
 detour=true
 match job:
  1:
   itinerary[1]="art" if itinerary[1]!="art" else "film"
   itinerary[3]="fort"
   timer+=9.
   beats=0
  3:
   itinerary[1]="bazaar"
   timer-=6.
   street.heat=maxf(0.,street.heat-5.)
   street.plates=maxi(1,street.plates-1)
  4:
   itinerary.insert(2,"tea" if itinerary[1]!="tea" else "mill")
   timer+=18.
  6:
   itinerary[1]="drive" if itinerary[0]!="drive" else "bkc"
   timer-=4.
 note("已改路　跟住地圖到下一站")
 return true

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
 if stage!=4 or beats>=(4 if detour else 3):advance()

func tea():
 if not east:
  var ok=p.distance_to(market.tea_counter)<3.45
  if ok:
   market.tea_time=1.7
   if market.tea_host and not market.tea_host.dead:
    market.tea_host.pause=1.72
    market.tea_host.activity="carry"
    market.tea_host.ob.get_meta("rig").talk_until=time+1.7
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
 if player.has_meta("impact_active"):return
 var run=(key(KEY_SHIFT) or (pad()>=0 and Input.is_joy_button_pressed(pad(),JOY_BUTTON_A))) and not energy_lock and vitals[2]<96
 var move=(forward(view)*(-axis.y)+forward(view-PI*.5)*axis.x).limit_length(1.)
 if street.exiting>0 or street.travel>0:return
 if knocked>0 and not afloat:
  knocked=maxf(0.,knocked-dt)
  velocity=Vector2.ZERO
  player.position=a.at(p)
  Motion.pose(player,time,0.,"fall" if knocked>.9 else "recover",clampf((1.83-knocked)/.82 if knocked>.9 else 1.-knocked/.9,0.,.999))
  return
 if dizzy>0:move=move.rotated(dizzy*.26*sin(time*3.17))
 var maxv=(3.7 if run else 1.93) if afloat else (5.85 if run else 1.65)
 if vitals[3]<16:maxv*=.68
 if key(KEY_CTRL) and not afloat:maxv*=.33
 if not immersed:velocity=velocity.move_toward(move*maxv,dt*(19. if move!=Vector2.ZERO else 23.))
 var prev=p
 var q=p+velocity*dt
 if east:
  var edge=87.+15.*smoothstep(-.1,14.,q.x)
  q.y=clampf(q.y,-edge,edge)
  q.x=clampf(q.x,-10.43,114.82)
  for i in range(0,16,3):
   var center=Vector2(-12.16,i*11-82.5)
   if q.distance_to(center)<1.95:q=center+center.direction_to(q)*1.95
  p=q
 else:
  # Railings on a bridge do not extend down into the river.
  p=atlas.slide(p,velocity*dt,.347,immersed and atlas.depth(q,true)>.15 and a.bridge(q)>1.3)
 if not flying and not immersed and (vy>0. or player.position.y-a.ground(p)>.57):
  flying=true
  air_y=player.position.y
 if flying:
  var level=a.water(p) if water_depth(p)>0. else a.ground(p)
  vy-=19.1*dt
  air_y+=vy*dt
  jump=maxf(0.,air_y-level)
  if air_y<=level:
   flying=false
   vy=0.
 else:
  jump=0.
  vy=0.
 if swim(dt,run,move):return
 dock_exit=maxf(0.,dock_exit-dt)
 var distance=p.distance_to(prev)
 var v=distance/maxf(dt,.00001)
 var moving=distance>.0001
 if moving:yaw=lerp_angle(yaw,angle(p-prev),1.-exp(-dt*13.))
 gait_speed=move_toward(gait_speed,v,dt*23.)
 var old=phase
 var stride=lerpf(1.32,2.94,smoothstep(1.65,5.85,v))
 phase=fposmod(phase+distance*TAU/stride,TAU)
 if int(old/PI)!=int(phase/PI) and jump==0:music.fx("step")
 if flying:player.position=Vector3(p.x,air_y,p.y)
 else:player.position=player.position.lerp(a.at(p),1.-exp(-dt*22))
 player.position.x=p.x
 player.position.z=p.y
 player.rotation=Vector3(0,yaw,0)
 if key(KEY_CTRL) and jump==0:
  Motion.pose(player,time,.0,"crouch")
 elif key(KEY_Z) and jump==0:
  Motion.pose(player,time,.0,"guard")
 elif dock_exit>0 and not flying:
  Motion.pose(player,time,1.,"bank",1.-dock_exit/.64)
 elif length>0 and v<.3 and jump==0:
  Motion.pose(player,time,0.,gesture,clampf(1.-length/2.,0,.999))
 else:
  length=0
  Motion.pose(player,time if dancing<=0 else time*2,smoothstep(.03,1.52,gait_speed)+smoothstep(1.82,4.4,gait_speed),"dance" if dancing>0 else ("jump" if jump>0 else "walk"),clampf((6.5-vy)/13.,0,.999) if jump>0 else phase)
 if v>3.1:vitals[1]=maxf(0,vitals[1]-dt*6)
 if vitals[1]<2:energy_lock=true
 if vitals[1]>19:energy_lock=false

func follow(dt):
 var v=street.driver!=null
 if manual<=0 and (v or street.travel>0 or craft):view=lerp_angle(view,yaw,1.-exp(-4.1*dt))
 if aerial:
  contacts.free_camera()
  cam.look_at_from_position(a.at(p,97)+Vector3(0,0,46),a.at(p+Vector2(0,-13)))
  return
 var f=forward(view)
 var dir=Vector3(f.x,0,f.y)
 var base=a.at(p,1.54+minf(.49,jump*.55) if not v else 1.88)
 if afloat or craft:
  base=Vector3(p.x,(.49 if afloat else 1.22)+a.water(p),p.y)
 if v and street.cabin:
  contacts.free_camera()
  var mount=street.driver.ob.to_global(Fleet.SEAT[street.driver.i]+Vector3(.0,.734,-.265))
  cam.look_at_from_position(mount,mount+dir*4.-Vector3.UP*(pitch*3.))
  return
 var s=Vector3(-f.y,0,f.x)*(.49 if not v else 0.)
 var dist=6.48 if v or craft else 3.45
 if not east:
  var samples=ceili(dist/.095)
  for i in range(1,samples+1):
   var length=i*dist/samples
   if atlas.solid(p-f*length+Vector2(s.x,s.z),.15,immersed or craft!=null):
    dist=maxf(.12,length-.17)
    break
 elif p.x-f.x*dist< -14.2:dist=clampf((p.x+14.2)/maxf(.02,f.x),.56,dist)
 var look=dir*cos(pitch)-Vector3.UP*sin(pitch)
 var pos=base+s-look*dist+Vector3.UP*(.76 if v else 0.)
 var eye=Vector2(pos.x,pos.z)
 if not east and (immersed or craft or afloat):
  # Keep the camera under the soffit while either end enters a bridge.
  if a.bridge(eye)>.63 or a.bridge(p)>.63:
   pos=base+s-look*minf(dist,2.48)
   pos.y=clampf(pos.y,a.water(p)+.31,a.water(p)+1.78)
  else:pos.y=maxf(pos.y,a.water(eye)+.38)
 else:pos.y=maxf(a.ground(eye)+.38,pos.y)
 contacts.boom(base+s,pos,base+s+look*4.7)
 if dizzy>0:cam.rotate_object_local(Vector3.FORWARD,.041*dizzy*sin(time*2.))

func toggle(name):
 binding_brake=false
 panel="" if panel==name else name
 music.radio.stream_paused=panel!=""
 music.engine.stream_paused=panel!=""
 if panel!="":atlas.save()
 ui.queue_redraw()

func _input(e):
 if frozen or not ui:return
 if binding_brake and e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_ESCAPE:
   binding_brake=false
  elif e.physical_keycode in [KEY_CTRL,KEY_ALT,KEY_SHIFT,KEY_COMMA,KEY_PERIOD,KEY_SLASH,KEY_SEMICOLON]:
   data.handbrake=e.physical_keycode
   atlas.changes=true
   binding_brake=false
  return
 if e is InputEventJoypadButton and e.pressed and trial.mode>=0:
  var buttons={JOY_BUTTON_START:KEY_ESCAPE,JOY_BUTTON_BACK:KEY_Q,JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_LEFT_STICK:KEY_SPACE,JOY_BUTTON_LEFT_SHOULDER:KEY_A,JOY_BUTTON_RIGHT_SHOULDER:KEY_D,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_Y:KEY_W,JOY_BUTTON_X:KEY_R}
  if buttons.has(e.button_index):press(buttons[e.button_index])
  return
 if e is InputEventJoypadButton and e.pressed and trial.mode<0:
  if e.button_index==JOY_BUTTON_START:press(KEY_ESCAPE)
  elif panel=="":
   match e.button_index:
    JOY_BUTTON_Y:press(KEY_F)
    JOY_BUTTON_X:press(KEY_E)
    JOY_BUTTON_LEFT_STICK:press(KEY_H)
    JOY_BUTTON_RIGHT_STICK:press(KEY_C)
    JOY_BUTTON_RIGHT_SHOULDER:press(KEY_K)
    JOY_BUTTON_B:
     if not street.driver and not craft:press(KEY_SPACE)
 if e is InputEventMouseMotion and panel=="" and trial.mode<0 and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
  view-=e.relative.x*.005
  pitch=clampf(pitch+e.relative.y*.003,-.28,.69)
  manual=2.
 if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:ui.choose(e.position)
 if e is InputEventKey and e.pressed and not e.echo:press(e.keycode)

func press(k):
 if (player.has_meta("impact_active") or player.has_meta("panic_dive")) and k in [KEY_F,KEY_K,KEY_E,KEY_SPACE]:return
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
  KEY_I:
   if street.favour.is_empty() and street.workshop()>=0:street.service()
   else:street.talk()
  KEY_DELETE:street.favour.clear()
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:
   gesture=["wave","spar","smoke","bow","phone","eat"][k-KEY_1]
   length=2.
   if gesture=="eat":
    pay(65)
    vitals[2]=maxf(0,vitals[2]-16)
    note("外賣小食　−₹65")
  KEY_7,KEY_8,KEY_9,KEY_0:
   gesture=["cheer","stretch","point","dance"][k-KEY_7 if k!=KEY_0 else 3]
   length=3.
  KEY_BACKSPACE:
   var car=street.driver if street.driver else street.close_car()
   if car and car.overturned!=0.:
    car.overturned=0.
    car.roll=0.
    car.pivoting=false
    car.tip=0.
    car.sway=0.
    car.pitch=0.
    car.ob.rotation=Vector3(0,car.yaw,0)
    car.ob.position=a.at(car.p)
    Fleet.reset_wheels(car)
    street.speed=0.
    note("車輛已扶正")
  KEY_C:
   if street.driver:street.cabin=not street.cabin
  KEY_K:street.hail()
  KEY_F:
   if knocked>0:return
   if street.ride:street.hail()
   elif not street.driver and (craft or near_boat()):embark()
   elif not east and not afloat:
    if street.driver:street.leave()
    else:street.board(street.close_car())
  KEY_H:
   if street.driver:street.sound()
  KEY_U:street.mod_car()
  KEY_Y:
   if branch(true):return
   if job==5 and stage==1 and not request_stop and p.distance_to(target())<5.1 and absf(street.speed)<1.:
    itinerary[1]="tea"
    request_stop=true
    timer+=21.
    note("送去茶檔，停車畀乘客買茶")
   elif job==0 and stage==1 and p.distance_to(target())<5.1:
    takeout=true
    story.alternate=true
    timer-=12.
    soup-=5.
    stage=3
    note("跳過工場　咖哩灑咗少少，限時縮短 12 秒")
   elif job==2 and stage==3 and p.distance_to(target())<5.1:
    story.alternate=false
    end_task(true,"導演收到膠卷　街坊放映會")
   elif job!=3:street.settle()
  KEY_X:
   if branch(false):return
   if job==5 and stage==1 and not request_stop and p.distance_to(target())<5.1 and absf(street.speed)<1.:
    request_stop=true
    comfort-=12.
    note("直接去車站　乘客舒適度 −12")
   elif job==0 and stage==1 and p.distance_to(target())<5.1:
    takeout=true
    timer+=8.
    note("保溫袋裝好　加時 8 秒")
   elif job==2 and stage==3 and p.distance_to(target())<5.1:
    story.alternate=true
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
  KEY_L:weather(not raining)
  KEY_G:aerial=not aerial
  KEY_B:activate(5)
  KEY_SPACE:
   if job==1:film_beat()
   elif street.driver:street.sound()
   elif not street.ride and not craft and not immersed and jump==0 and vitals[1]>8:
    vy=6.5
    vitals[1]-=8

func _physics_process(delta):
 if frozen:return
 ui.queue_redraw()
 if panel!="":return
 var dt=minf(delta,.12)
 time+=dt
 music.ambience(dt)
 if not east:market.tick(dt)
 if raining:storm.position=player.position+Vector3(0,7.,0)
 story.remaining-=dt
 msg-=dt
 manual-=dt
 dancing-=dt
 length-=dt
 if trial.mode>=0:
  contacts.free_camera()
  trial.tick(dt)
  return
 var axis=input_axis()
 var device=pad()
 if device>=0:
  var look=Vector2(Input.get_joy_axis(device,JOY_AXIS_RIGHT_X),Input.get_joy_axis(device,JOY_AXIS_RIGHT_Y))
  if look.length()>.18:
   view-=look.x*dt*2.61
   pitch=clampf(pitch+look.y*dt*1.76,-.28,.69)
   manual=1.6
 var old_speed=street.speed
 var n=maxi(1,ceili(dt/.02))
 for _i in n:
  if craft:sail(dt/n,axis)
  elif street.driver:street.drive(dt/n,axis)
  elif not contacts.panic_step(dt/n,axis):
   walk(dt/n,axis)
   contacts.after_walk(dt/n)
  if not east:street.tick(dt/n)
  contacts.sync()
 if east:
  for i in visitors.size():
   var v=visitors[i]
   var active=sin(time*.55+i)>.21
   var pilgrim=v.get_meta("cast")
   if active:
    var base=-81.+i*7.
    var path=Vector2(-4.87+3.31*sin(time*.24+i),base+2.33*cos(time*.42+i))
    var old=Vector2(v.position.x,v.position.z)
    var q=old.move_toward(path,dt*(1.44 if pilgrim in [14,16] else .91))
    v.rotation.y=lerp_angle(v.rotation.y,angle(q-old),dt*5.)
    v.position=a.at(q)
    Motion.pose(v,time+i,.91,"walk",time*5.1+i)
   else:
    var ritual=Wardrobe.SOCIAL[(i+int(time/5.))%Wardrobe.SOCIAL.size()]
    if raining:ritual="shield"
    Motion.pose(v,time+i,0.,ritual,fposmod(time*.48,1.))
  contacts.sync()
 if not craft and not afloat and (not immersed or velocity.length()<.12):
  for r in wake:r.visible=false
 wet=move_toward(wet,1. if raining else 0.,dt*.053)
 player.get_meta("rig").fabric.set_shader_parameter("wetness",wet)
 dizzy=maxf(0.,dizzy-dt*.085)
 if not afloat:vitals[1]=minf(100,vitals[1]+(dt*10. if velocity.length()<3.1 or street.driver else 0.))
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

func _process(_delta):
 if not frozen and panel=="" and trial.mode<0 and city.visible:
  a.delivery.update_lod(cam)

func _exit_tree():
 a.delivery.finish()
 if atlas:atlas.save()

# Author mode uses a temporary passport. No write-through into the travel save.
var author=false
var official
var sleeping=false
var paused_audio=[]
func test_mode():
 if trial.mode>=0 or sleeping:return
 sleeping=true
 call_deferred("switch_passport")

func switch_passport():
 # Freeze the complete running scene, including timers, tweens, traffic and job state.
 if author:
  process_mode=Node.PROCESS_MODE_DISABLED
  visible=false
  ui.get_parent().visible=false
  get_node("WorldEnvironment").environment=null
  official.restore_game()
  queue_free()
  return
 atlas.save()
 get_window().files_dropped.disconnect(drop_files)
 process_mode=Node.PROCESS_MODE_DISABLED
 visible=false
 ui.get_parent().visible=false
 get_node("WorldEnvironment").environment=null
 for sound in find_children("*","AudioStreamPlayer",true,false):
  if sound.playing and not sound.stream_paused:
   sound.stream_paused=true
   paused_audio.append(sound)
 var other=load("res://Mumbai.tscn").instantiate()
 other.author=true
 other.official=self
 other.a.meshes=a.meshes.duplicate()
 other.p=p if not east else Vector2(-2.42,68.)
 get_tree().root.add_child(other)
 if east:other.river_visit()
 other.p=p
 other.yaw=yaw
 other.view=view
 other.pitch=pitch
 other.music.mute=music.mute
 other.change_time(night)
 other.reset_pose()
 other.panel="settings"
 other.note("TEST MODE　兩區全圖已解鎖　退出時還原正式行程")
 other.follow(0.)

func restore_game():
 get_node("WorldEnvironment").environment=env
 get_window().files_dropped.connect(drop_files)
 for sound in paused_audio:
  if is_instance_valid(sound):sound.stream_paused=false
 paused_audio.clear()
 sleeping=false
 process_mode=Node.PROCESS_MODE_INHERIT
 visible=true
 cam.make_current()
 ui.get_parent().visible=true
 AudioServer.set_bus_mute(0,music.mute)
 note("正式行程已恢復　任務、乘客、通緝同地圖進度保留")
func clear_transit():
 street.favour.clear()
 street.stop_ride()
 if street.parked and is_instance_valid(street.parked.ob):
  Fleet.door(street.parked.ob,0.)
  Fleet.passenger_door(street.parked.ob,0.)
 street.guest_exit=false
 street.parked=null
 street.exiting=0.
 street.seated=0.
 street.cabin=false
 street.stopping=false
 street.pickup_time=0.
 street.speed=0.
 street.lean=0.
 street.collision=0.
 for ring in wake:ring.visible=false
 ferry_speed=0.
 music.motor(false)
 dock_exit=0.
 paddle=0.
 water_blend=0.
 surface_splash=0.
 flying=false
 gait_speed=0.
 player.get_meta("rig").wading=false
 immersed=false
 player.visible=true
 knocked=0.
 dizzy=0.
 length=0.
 velocity=Vector2.ZERO
 jump=0.
 vy=0.
 afloat=false
 craft=null

func reset_pose():
 clear_transit()
 afloat=false
 craft=null
 shore=p
 knocked=0.
 dizzy=0.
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
 street.stop_ride()
 street.clear_heat()
 if job>=0:end_task(false,"結束測試行程")
 if street.driver:
  street.speed=0.
  street.leave(true)
  if street.driver:return
 var to_ghat=i==Wardrobe.NODES.size()
 if east!=to_ghat:river_visit()
 p=GHAT if east else atlas.point(Wardrobe.NODES[i])
 yaw=-.43 if east else (PI if i in [0,1,4,5,6] else 0.)
 view=yaw
 pitch=.098
 reset_pose()
 note("TEST MODE　"+Wardrobe.LABELS[i])

# Free water traversal shares the same avatar and passport as the land controller.
var afloat=false
var craft
var moorings=[]
var shore=Vector2(-2.42,68.)
var wet=0.
var wake=[]
var dizzy=0.
var raining=false
var ferry_speed=0.
var stroke_angle=0.
var dock_exit=0.
var immersed=false
# Edge clearance on a plan is horizontal. Convert the first metre of
# shoreline to a wading slope, independently of the navigable boat channel.
func river_clearance(q):
 if east:
  if q.x<0 or (absf(q.y-2.)<=7.22 and q.x<20.6):return -1.
  return minf(q.x,84.15-q.x)
 var raw=atlas.depth(q,true)
 if raw<=0.:return raw
 if not (immersed or afloat or craft) and atlas.depth(q)<=0.:return -1.
 return raw

func water_depth(q):
 var gap=river_clearance(q)
 if gap<=0.:return gap
 var bank=1.06 if east and q.x>80 else (.82 if east else 1.14)
 return 1.8*smoothstep(0.,bank*1.54,gap)

func launch(kind,parent,at):
 var boat=a.make(parent,kind)
 boat.position=Vector3(at.x,0. if parent==river else a.water(at),at.y)
 moorings.append({"ob":boat,"p":at,"id":5 if kind=="jet" else 6,"east":parent==river})

func near_boat():
 for mooring in moorings:
  if mooring.east==east and p.distance_to(mooring.p)<3.5:return mooring
 return null

func embark():
 if craft:
  var side=forward(yaw-PI*.5)
  var q=p+side*1.37
  if not east and atlas.solid(q):q=p-side*1.37
  if not east and atlas.solid(q):return
  p=q
  immersed=true
  craft=null
  ferry_speed=0.
  velocity=Vector2.ZERO
  music.motor(false)
  afloat=water_depth(p)>.78
  paddle=0.
  surface_splash=.51
  music.fx("wash")
  return
 var dock=near_boat()
 if dock:
  if flying or (not east and a.bridge(p)>1. and not immersed):return
  craft=dock
  p=dock.p
  yaw=dock.ob.rotation.y
  velocity=Vector2.ZERO
  jump=0.
  vy=0.
  immersed=false
  water_blend=0.
  afloat=false
  music.motor(craft.id==5)
  note("W 前進　S 減速　A / D 轉向　F 落水")

func sail(dt,axis):
 var jet=craft.id==5
 var accel=5.1 if jet else 2.4
 ferry_speed=move_toward(ferry_speed,-axis.y*(13. if jet else 4.6),dt*accel)
 yaw-=axis.x*dt*(1.42 if jet else .91)
 var q=p+forward(yaw)*ferry_speed*dt
 var safe=river_clearance(q)>.77 and (not east or absf(q.y)<99.)
 var tip=forward(yaw)*signf(ferry_speed)*(1.56 if jet else 2.42)
 for pos in [q,q+tip,q+tip*.51]:
  if river_clearance(pos)<.22 or (not east and atlas.solid(pos,.67,a.bridge(pos)>1.3)):
   safe=false
 if safe:
  p=q
 else:ferry_speed*=.54
 craft.p=p
 craft.ob.position=Vector3(p.x,a.water(p)+.034*sin(time*3.76),p.y)
 craft.ob.rotation=Vector3(.031*sin(time*2.),yaw,-axis.x*ferry_speed*.013)
 player.position=craft.ob.to_global(Fleet.anchor(player,craft.id))
 player.rotation=craft.ob.rotation
 var rig=craft.ob.get_meta("rig")
 if jet:
  rig.handle.rotation.y=-axis.x*.33
  Fleet.sit(player,craft.id,time,axis.x*.33)
 else:
  stroke_angle=fposmod(stroke_angle+dt*ferry_speed*1.37,TAU)
  var sweep=.47*sin(stroke_angle)
  for side in 2:
   var oar=rig["oar"+str(side)]
   oar.rotation.y=(2*side-1)*sweep
   oar.rotation.x=-.18*maxf(0.,-cos(stroke_angle))
  Fleet.sit(player,craft.id,time,sweep)
 music.engine.pitch_scale=.72+absf(ferry_speed)*.061
 ripples(ferry_speed)

func ripples(speed):
 for j in wake.size():
  var r=wake[j]
  var u=fposmod(time*1.16+j*.25,1.)
  var v=p-forward(yaw)*u*minf(5.,absf(speed)*.69)
  r.position=Vector3(v.x,.027+a.water(v),v.y)
  r.scale=Vector3(.26+1.13*u,.018,.19+.67*u)
  if surface_splash>0.:
   r.scale*=1.+surface_splash
   r.position.y+=.12*surface_splash*sin(u*PI)
  r.visible=true
  r.material_override.albedo_color=Color(.73,.81,.73,.48*(1.-u))

func swim(dt,boost,move):
 var depth=water_depth(p)
 if flying:return false
 var b=player.get_meta("rig")
 if depth<=0.:
  if immersed:
   immersed=false
   b.wading=false
   if step_out and east and p.x>0. and p.x<21.:dock_exit=.64
   step_out=false
   wet=1.
   paddle=0.
   water_blend=0.
   velocity*=.57
   note("已上岸")
  afloat=false
  if a.bridge(p)<.4:shore=p
  return false
 if not immersed:
  music.fx("wash")
  surface_splash=.51
  dock_exit=0.
  immersed=true
  step_out=false
  paddle=0.
  gait_speed=0.
  knocked=0.
  length=0.
 b.wading=true
 surface_splash=maxf(surface_splash-dt,0.)
 wet=1.
 var sprint=boost and vitals[1]>16 and move.length()>.2
 var tainted=east and (p.x<9. or sin(p.y*.32+p.x*.71)>.57)
 var drifting=Vector2(.03,-.22) if east else Vector2(-.21,.072)
 var level=a.water(p)
 var was_afloat=afloat
 afloat=depth>(.64 if afloat else .79)
 var speed=(3.7 if sprint else 1.93) if afloat else 1.31
 var flow=drifting if afloat else Vector2.ZERO
 velocity=velocity.move_toward(move*speed+flow,dt*(7.3 if afloat else 12.))
 var v=(velocity-flow).length()
 if move.length()>.1:
  var desired=angle(move)
  water_turn=lerpf(water_turn,clampf(wrapf(desired-yaw,-PI,PI),-.74,.74),1.-exp(-dt*7.))
  yaw=lerp_angle(yaw,desired,1.-exp(-dt*(4.4 if afloat else 10.)))
 else:water_turn=move_toward(water_turn,0.,dt*3.)
 player.rotation=Vector3(0,yaw,0)
 if not afloat:
  phase+=v*dt*TAU/1.32
  player.position=Vector3(p.x,level-minf(.71,depth),p.y)
  Motion.pose(player,time,smoothstep(.025,.84,v),"walk",phase)
  if was_afloat:music.fx("wash")
  if v>.12:ripples(v)
  return true
 if not was_afloat:
  step_out=true
  music.fx("wash")
  note("自由游泳　放手踩水　Shift 加速　F 上船")
 step_out=true
 water_blend=move_toward(water_blend,smoothstep(.15,1.63,v),dt*2.64)
 var stroke=paddle
 paddle+=dt*(.51+v*.227)
 if int(stroke)!=int(paddle) and water_blend>.43:music.fx("wash")
 b.swim_turn=water_turn
 Motion.pose(player,time,water_blend,"swim",paddle)
 # The root rotates at the feet. Keep the ribcage at the waterline while
 # changing from upright treading to the horizontal crawl.
 var torso=b.body.transform*Vector3(0,lerpf(1.37,1.15,water_blend),0)
 var bob=.026*sin(time*3.7)+.021*sin(paddle*TAU*2.)
 var line=lerpf(-.09,.003,water_blend)+bob
 player.position=Vector3(p.x,level+line,p.y)-torso.rotated(Vector3.UP,yaw)
 ripples(v)
 vitals[1]=minf(100.,vitals[1]-dt*((7. if sprint else (1.52 if v>.34 else -.75))+(2.67 if tainted else 0.)))
 if tainted:
  vitals[2]+=dt*.94
  vitals[3]-=dt*1.47
  dizzy=minf(1.,dizzy+dt*.16)
  if dizzy>.75:vitals[0]-=dt*1.22
 if vitals[1]<15 and msg<=0:note("耐力不足　立即靠岸")
 if vitals[1]<=0 or vitals[0]<=0:
  p=shore
  b.wading=false
  paddle=0.
  water_blend=0.
  immersed=false
  afloat=false
  velocity=Vector2.ZERO
  vitals[1]=24.
  vitals[0]=maxf(10.,vitals[0]-12.)
  player.position=a.at(p)
  pay(470)
  note("救生員帶你返岸　−₹470")
 return true


var storm=CPUParticles3D.new()
var rain_loop=AudioStreamPlayer.new()
func rain_setup():
 add_child(storm)
 storm.emitting=false
 storm.amount=2120
 storm.lifetime=.76
 storm.local_coords=false
 storm.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 storm.emission_box_extents=Vector3(10.,1.8,10.)
 storm.direction=Vector3(-.16,-1.,.06)
 storm.spread=4.
 storm.initial_velocity_min=14.
 storm.initial_velocity_max=17.
 var m=StandardMaterial3D.new()
 m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.albedo_color=Color(.8,.89,.98,.24)
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 storm.material_override=m
 storm.cast_shadow=0
 storm.scale_amount_min=.004
 storm.scale_amount_max=.009
 storm.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY,true)
 storm.mesh=a.unit("rain")
 add_child(rain_loop)
 rain_loop.stream=music.tracks.rainfall
 rain_loop.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 rain_loop.stream.loop_end=roundi(rain_loop.stream.get_length()*rain_loop.stream.mix_rate)
 rain_loop.volume_db=-13

func weather(on):
 raining=on
 storm.emitting=on
 if on:rain_loop.play()
 else:rain_loop.stop()
 change_time(night)
 for mat in a.materials.values():mat.set_shader_parameter("rain",1. if on else 0.)
 note("季候雨　濕地煞車距離增加" if on else "雨停")

