extends RefCounted
var radio=AudioStreamPlayer.new()
var engine=AudioStreamPlayer.new()
var tracks={}
var station=0
var mute=false
var parent
func _init(g):
 parent=g
 for k in ["dance","monsoon","gully","alert","horn","crash","beep","step","chime","engine","clap","wash","rainfall","clatter"]:
  var s=load("res://art/"+k+".wav")
  if k in ["dance","monsoon","gully","engine"]:
   s.loop_mode=AudioStreamWAV.LOOP_FORWARD
   s.loop_end=roundi(s.get_length()*s.mix_rate)
  tracks[k]=s
 g.add_child(radio)
 g.add_child(engine)
 engine.stream=tracks.engine
 engine.volume_db=-11
 radio.volume_db=-8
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
