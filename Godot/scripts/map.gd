extends Control
var g
var large=false
var marks={}
var scale_m=2.
var centre
const FONT=preload("res://art/NotoHK.otf")
const GOLD=Color("ffc264")
const TEAL=Color("5ce1cb")
const PAPER=Color("f8efdc")
const INK=Color("0b1b25")
func xy(p):return size*.5+(p-centre)*scale_m
func line(a,b,c,w):draw_line(xy(a),xy(b),Color(c),w*scale_m,true)
func label(v,s,c,n=16):draw_string(FONT,v,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
func marker(p,i):
 var screen=xy(p)
 var active=g.objective==i or (g.job>=0 and i==g.job+6)
 var tone=GOLD if active or i==13 else (TEAL if i<6 else Color("ffa37a"))
 var r=14 if large else 10
 if not large:
  var rel=screen-size*.5
  var clip=maxf(absf(rel.x)/(size.x*.5-13.),absf(rel.y)/(size.y*.5-13.))
  if clip>1.:
   var edge=size*.5+rel/clip
   if active or i==13 or g.p.distance_squared_to(p)<7000:draw_circle(edge,4.,tone)
   return
 if i==0:screen.x-=30 if large else 17
 if i==2 and not g.east:screen.x+=30 if large else 17
 marks[i]=screen
 draw_circle(screen,r+2,INK)
 draw_circle(screen,r,tone)
 var name="↔" if i==13 else ("✓" if g.atlas.completed(i) else ("123456ABCDEFG"[i]))
 draw_string(FONT,screen+Vector2(-r,5),name,HORIZONTAL_ALIGNMENT_CENTER,2*r,16 if large else 12,INK)
func _draw():
 if not g:return
 marks.clear()
 var a=g.atlas
 var plan=g.a.plan
 scale_m=(3.45 if g.east else 2.) if large else (5.8 if g.east else 3.5)
 centre=(Vector2(33,0) if g.east else Vector2.ZERO) if large else g.p
 draw_rect(Rect2(Vector2.ZERO,size),Color("273941"))
 if g.east:
  draw_rect(Rect2(xy(Vector2(0,-130)),Vector2(84.15,260)*scale_m),Color("176079"))
  for i in 14:line(Vector2(-i*.71,-87),Vector2(-i*.71,87),"908878",.55)
  line(Vector2(0,2),Vector2(20,2),"ad9469",14.)
 else:
  var points=PackedVector2Array()
  for a0 in plan.green:points.append(xy(Vector2(a0[0],a0[1])))
  draw_colored_polygon(points,Color("33634d"))
  for span in plan.rivers:
   for j in range(1,span.size()):
    var p=span[j-1]
    var q=span[j]
    line(Vector2(p[0],p[1]),Vector2(q[0],q[1]),"216380",p[2]+q[2])
  for lot in plan.lots:
   var pos=Vector2(lot.x,lot.z)
   if not g.author and not a.seen(pos):continue
   draw_set_transform(xy(pos),-lot.a)
   var h=Vector2(lot.w,lot.d)*scale_m
   draw_rect(Rect2(-h,2*h),Color("445159"))
  draw_set_transform(Vector2.ZERO)
  for e in plan.roads:
   line(Vector2(e.x,e.z),Vector2(e.u,e.v),"8a9191",e.width*.73)
 var idx=a.ganga if g.east else a.fog
 var corner=xy(-a.OFFSET)
 var step=a.CELL*scale_m
 var fog=Color("11242e")
 for y in (0 if g.author else a.HEIGHT):
  if corner.y+(y+1)*step<0 or corner.y+y*step>size.y:continue
  var start=-1
  for x in a.WIDTH+1:
   if x<a.WIDTH and not idx[y*a.WIDTH+x]:
    if start<0:start=x
   elif start>=0:
    draw_rect(Rect2(corner+Vector2(start,y)*step,Vector2(x-start,1)*step+Vector2(.7,.7)),fog)
    start=-1
 if large:
  for x in range(0,751,50):draw_line(Vector2(x,0),Vector2(x,size.y),Color("ffffff0c"))
  for y in range(0,640,50):draw_line(Vector2(0,y),Vector2(size.x,y),Color("ffffff0c"))
  if not g.east:
   for place in a.PLACES:
    var p=a.point(place)
    if g.author or a.seen(p):label(xy(p)+Vector2(-31,-19),a.PLACES[place],PAPER,14)
 for dock in g.moorings:
  if dock.east==g.east and (g.author or a.seen(dock.p,g.east)):
   var pt=xy(dock.p)
   draw_circle(pt,4.,Color("64cfee"))
   draw_line(pt-Vector2(5,4),pt+Vector2(5,-4),PAPER,2.)
 if g.east:
  for i in 3:
   if not (int(g.data.gangaSeals)&(1<<i)):draw_circle(xy(g.river_stamps[i]),5.,GOLD)
 else:
  for i in plan.stamps.size():
   var stamp=a.point(plan.stamps[i])
   if (g.author or a.seen(stamp)) and not (g.data.stamps&(1<<i)):draw_arc(xy(stamp)+Vector2(11,-12),5,0,TAU,16,GOLD,2)
  for i in plan.films.size():
   var p=a.point(plan.films[i])
   if (g.author or a.seen(p)) and not (g.data.reels&(1<<i)):draw_circle(xy(p)+Vector2(-12,-12),5.,GOLD)
  for room in plan.workrooms:
   var point=Vector2(room[0],room[1])
   if g.author or a.seen(point):
    var visited=(int(g.data.workshops)&(1<<int(room[4])))!=0
    draw_rect(Rect2(xy(point)-Vector2(4,4),Vector2(8,8)),TEAL,visited,1.6)
  for cop in g.street.cops:draw_circle(xy(cop.p),5,Color("ff5356"))
 var q=g.target()
 if q!=Vector2.INF:
  if g.east:draw_dashed_line(xy(g.p),xy(q),GOLD,3,8)
  else:
   var route=a.route(g.p,a.nearest(q))
   for i in range(1,route.size()):
    if not g.author and not a.seen(route[i]):
     draw_dashed_line(xy(route[i-1]),xy(q),GOLD,2,7)
     break
    line(route[i-1],route[i],GOLD,1.21)
  draw_arc(xy(q),18,0,TAU,36,GOLD,2,true)
 if g.east:
  marker(g.SWIM,2)
  marker(g.GHAT,13)
 else:
  for i in 13:marker(g.STATION if i==2 else a.point(a.VENUES[i]),i)
  marker(g.STATION,13)
 var here=xy(g.p)
 var tri=PackedVector2Array()
 for v in [Vector2(0,-13),Vector2(9,10),Vector2(0,6),Vector2(-9,10)]:tri.append(here+v.rotated(-g.yaw))
 draw_circle(here,13,INK)
 draw_colored_polygon(tri,Color.WHITE)
 label(Vector2(11,23),"N ↑",PAPER,14)
 draw_rect(Rect2(Vector2.ZERO,size),Color("b9d8cd73"),false,2)
