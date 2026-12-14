extends RefCounted
var radio=AudioStreamPlayer.new()
var engine=AudioStreamPlayer.new()
var tracks={}
var station=0
var mute=false
var parent
var beds=[]
var announce=15.
func _init(g):
 parent=g
 for k in ["dance","monsoon","gully","alert","horn","crash","beep","step","chime","engine","clap","wash","rainfall","clatter","current","passage","skid"]:
  var s=load("res://art/"+k+".wav")
  if k in ["dance","monsoon","gully","engine","current","passage"]:
   s.loop_mode=AudioStreamWAV.LOOP_FORWARD
   s.loop_end=roundi(s.get_length()*s.mix_rate)
  tracks[k]=s
 g.add_child(radio)
 g.add_child(engine)
 engine.stream=tracks.engine
 engine.volume_db=-11
 radio.volume_db=-8
 for key in ["passage","current"]:
  var bed=AudioStreamPlayer.new()
  g.add_child(bed)
  bed.stream=tracks[key]
  bed.volume_db=-46.
  if not g.in_test:bed.play()
  beds.append(bed)
func motor(on):
 if parent.in_test:return
 if on:engine.play()
 else:engine.stop()
func tune(dancing=false):
 if parent.in_test:return
 radio.stop()
 if station==0 and not dancing:return
 radio.stream=tracks.dance if dancing else tracks[["","monsoon","gully"][station]]
 radio.play()
func fx(k):
 if parent.in_test:return
 var v=AudioStreamPlayer.new()
 parent.add_child(v)
 v.stream=tracks[k]
 v.volume_db=-7 if k!="step" else -16
 v.finished.connect(v.queue_free)
 v.play()

func ambience(dt):
 var city=not parent.east and parent.trial.mode<0
 var water=parent.east or parent.afloat or parent.craft!=null or parent.trial.mode in [2,3]
 beds[0].volume_db=move_toward(beds[0].volume_db,-21. if city else -66.,dt*31.)
 beds[1].volume_db=move_toward(beds[1].volume_db,-15. if water else -66.,dt*31.)
 if station==0 or parent.trial.mode>=0:return
 announce-=dt
 if announce<=0. and parent.msg<=0. and parent.job<0:
  announce=randf_range(33.,54.)
  if station==1:
   parent.note("Monsoon FM　雨落得急，過橋記得收慢。" if parent.raining else "Monsoon FM　BKC 有音樂，河對面有熱奶茶。")
  else:
   parent.note("Gully After Dark　搵緊的士？行去路口按 K。" if parent.street.plates==0 else "Gully After Dark　有路口封咗，留意地圖。")
