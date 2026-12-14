extends RefCounted
func snap(g,k):
 g.ui.queue_redraw()
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 g.get_viewport().get_texture().get_image().save_png("/tmp/its/shots/"+k+".png")
 print(k)
func run(g,args):
 if "--shots" in args:
  g.street.tick(.025)
  g.walk(.01,Vector2.ZERO)
  g.follow(0)
  await snap(g,"City")
  g.press(KEY_J)
  await snap(g,"Journal")
  g.press(KEY_J)
  g.hidden=true
  g.cam.look_at_from_position(g.a.at(g.p+Vector2(.53,-1.83),1.47),g.a.at(g.p,1.25))
  await snap(g,"Traveller")
  g.hidden=false
  g.press(KEY_M)
  await snap(g,"Map")
  g.press(KEY_M)
  g.test_mode()
  g.toggle("settings")
  await snap(g,"Settings")
  g.press(KEY_M)
  await snap(g,"Full")
  g.press(KEY_M)
  g.activate(4)
  g.trial.tick(.39)
  await snap(g,"Game4")
  g.trial.leave()
  g.warp(0)
  g.street.tick(.024)
  g.hidden=true
  var q=g.p+Vector2(2.62,1.17)
  g.cam.look_at_from_position(g.a.at(q+Vector2(.29,2.27),1.27),g.a.at(q,1.08))
  await snap(g,"BKCguests")
  g.warp(9)
  g.street.tick(.025)
  q=g.p+Vector2(3.55,-.83)
  g.cam.look_at_from_position(g.a.at(q+Vector2(.54,2.15),1.36),g.a.at(q,1.03))
  await snap(g,"Clinic")
 if "--travel" in args:await travel(g)
 if "--test" in args:verify(g)
 g.get_tree().quit(int(errors>0))
var errors=0
var n=0
func check(ok,s):
 n+=1
 if not ok:
  errors+=1
  push_error("CHECK "+s)
func travel(g):
 g.street.tick(.03)
 g.walk(.03,Vector2.ZERO)
 g.follow(0)
 await snap(g,"City")
 g.press(KEY_J)
 await snap(g,"Journal")
 g.press(KEY_M)
 await snap(g,"Map")
 g.press(KEY_M)
 g.hidden=true
 for shot in [["Park",Vector3(4,3.4,12),Vector3(16,5,-6)],["BKC",Vector3(-15,1.4,-62),Vector3(27,9,-67)],["Air",Vector3(-31,62,46),Vector3(-9,0,-24)]]:
  g.cam.look_at_from_position(shot[1],shot[2])
  await snap(g,shot[0])
 g.river_visit()
 g.cam.look_at_from_position(Vector3(-6,3.1,37),Vector3(1,1.,16))
 await snap(g,"River")
 g.river_visit()
 g.hidden=false
 for i in [4,0,2,1,5,3]:
  g.activate(i)
  g.trial.tick(.38)
  await snap(g,"Game"+str(i))
  g.trial.leave()
func verify(g):
 var a=g.atlas
 var st=g.street
 var t=g.trial
 var original=g.p
 var blocked=0
 for e in g.a.plan.roads:
  var u=Vector2(e.x,e.z)
  var v=Vector2(e.u,e.v)
  var steps=ceili(e.len/.35)
  for j in steps+1:
   if a.solid(u.lerp(v,float(j)/steps),1.27):blocked+=1
 check(blocked==0,"roads obstructed "+str(blocked))
 check(a.seen(original) and not a.seen(g.STATION),"fog")
 var fog=a.fog.duplicate()
 var ganga=a.ganga.duplicate()
 var paid=g.data.paid
 g.press(KEY_J)
 g.toggle("settings")
 check(g.panel=="settings","settings")
 g.test_mode()
 check(g.author and g.atlas.test and g.atlas!=a,"author")
 for i in g.Wardrobe.LABELS.size():
  g.warp(i)
  check(g.east if i==g.Wardrobe.NODES.size() else g.p==a.point(g.Wardrobe.NODES[i]),"warp")
 g.toggle("")
 g.warp(9)
 g.p+=Vector2(3.55,-.83)
 g.vitals[0]=42.
 g.press(KEY_E)
 check(g.vitals[0]==100.,"clinic")
 g.pay(100)
 g.test_mode()
 check(not g.author and g.p==original and g.atlas==a and g.data.paid==paid and a.fog==fog and a.ganga==ganga,"restore atlas")
 g.toggle("")
 var protagonist=g.player
 check(g.Motion.moves.size()>=17,"clips")
 check(g.city.get_node("StreetDetails").get_child_count()>0,"batched street details")
 check(g.Motion.moves.has("counter") and g.Motion.moves.has("evade"),"paired actions")
 check(st.local_cast[6][0].get_meta("rig").fabric!=st.local_cast[7][0].get_meta("rig").fabric,"independent guest uniforms")
 for i in 28:
  var person=g.player if i==0 else g.a.make(g.city,"man"+str(i))
  for style in g.Motion.moves:
   var ok=true
   for k in [0.,.21,.53,.83]:
    g.Motion.pose(person,k*2,1.,style,k)
    for joint in g.Motion.joints:
     if not person.get_meta("rig")[joint].global_transform.is_finite():ok=false
   check(ok,"actor %d %s"%[i,style])
  var rig=person.get_meta("rig")
  var moment=8.*(3.22+.11*(i%8))+.16-rig.offset
  g.Motion.pose(person,moment,0.,"idle")
  var close_lids=rig.fabric.get_shader_parameter("expression").x
  g.Motion.pose(person,moment+.19,0.,"idle")
  var open_lids=rig.fabric.get_shader_parameter("expression").x
  check(close_lids>.99 and open_lids<.01,"blink %d"%i)
  if i:
   person.position.z+=.072
   g.Motion.pose(person,moment+.21,1.1,"walk")
   var response=rig.hang.length()
   for j in 60:g.Motion.pose(person,moment+.23+j*.02,0.,"idle")
   check(response>.001 and response<.149 and rig.hang.length()<.001,"spring settling %d"%i)
   person.position.x+=10.
   g.Motion.pose(person,moment+1.43,0.,"idle")
   check(rig.hang.is_zero_approx(),"warp reset %d"%i)
   person.queue_free()
 g.press(KEY_F)
 check(st.driver!=null,"board")
 for i in 5:
  st.garage(i)
  g.press(KEY_U)
  st.drive(.031,Vector2(0,-1))
  check(st.upgraded() and st.driver.i==i and st.speed>0,"garage")
 var h=st.people[0]
 h.p=g.p+g.forward(g.yaw)*.9
 st.sound()
 check(h.run>0,"horn")
 st.speed=7.
 st.tick(.022)
 check(st.injuries>0 and h.down>0,"injury")
 h.down=0.
 h.p=g.p+g.forward(g.yaw)*.8
 st.speed=16.
 for j in 7:st.tick(.025)
 check(st.deaths>=1 and st.plates==3 and st.cops.size()==5,"collision")
 st.speed=0
 st.settle()
 st.leave()
 check(not st.driver and st.plates==0,"leave")
 g.p=g.STATION
 g.activate(13)
 check(g.east and a.seen(g.GHAT,true) and a.seen(original),"first trip")
 g.p=g.river_stamps[0]
 g.update_city()
 g.p=g.GHAT
 g.press(KEY_E)
 check(not g.east and g.data.gangaSeals==1,"return trip")
 for i in 6:
  g.activate(i)
  t.tick(.02)
  check(t.mode==i,"trial "+str(i))
  if i==0:
   t.press(KEY_D)
   t.press(KEY_SPACE)
   check(t.d.lane==0 and t.d.jump>0,"rooftop")
  if i==1:
   for z in 8:
    t.d.delay=0
    t.d.bar=.5
    t.press(KEY_SPACE)
   check(t.d.won and t.d.n==8,"food")
  if i==2:
   t.press(KEY_A)
   t.tick(.3)
   t.press(KEY_D)
   check(t.d.v>1 and t.d.side==1,"swim")
  if i==3:
   t.d.x=t.objects[0].x
   t.d.dist=t.objects[0].z
   t.tick(.03)
   check(t.d.n==1,"jet")
  if i==4:
   for j in 8:
    t.beat=.1
    for k in t.keys:t.press([KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN][k])
    t.beat=4.
    t.press(KEY_SPACE)
    t.next_phrase()
   check(t.d.won and t.wins==2,"battle")
  if i==5:
   for o in t.objects:
    o.x=0.
    o.z=8.
   t.press(KEY_SPACE)
   for o in t.objects:check((o.duck>0)==(o.kind not in ["cow","truck"]),"sonic wave")
   t.objects[0].z=.2
   t.tick(.016)
   check(t.d.plates==1,"cattle")
  t.press(KEY_Q)
  check(g.p==g.STATION and t.mode<0,"return")
 for i in 7:
  g.activate(i+6)
  for j in g.STEPS[i].size():
   g.p=g.target()
   g.task(.01,0.)
   if i==1:
    if j==4:st.leave()
    for k in (3 if j==4 else 1):
     g.timer=30.
     g.dancing=0.
     g.film_beat()
   if i==2 and j==2:
    t.finish(true,"train")
    t.leave()
   if i==2 and j==3:g.press(KEY_Y)
  check(g.job==-1 and a.completed(i+6),"mission "+str(i))
 check(g.player==protagonist and g.player.get_meta("cast")==0,"one protagonist")
 print("VERIFIED ",n," tests, errors ",errors)
