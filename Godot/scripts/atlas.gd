extends RefCounted
const CELL=4
const WIDTH=94
const HEIGHT=80
const OFFSET=Vector2(188,160)
const SAVE="user://passport.json"
const GAMES=["外掛火車跑酷","街頭小食","恒河 100 米","河上電單車","印度熱舞 Battle","嘟嘟車突圍"]
const TASKS=["一滴不漏","臨時男主角","最後一卷","全城逃走中","市集速遞","的士生意","環城挑戰"]
const VENUES=["station","bazaar","post","drive","kala","gate","tea","bkc","film","art","mill","one","fort"]
const PLACES={"bazaar":"達拉維市集","bkc":"BKC 金融區","fort":"Sion 山丘","drive":"Jio 河畔","park":"自然公園","station":"Sion 車站","d":"達拉維西","rail":"Kurla","art":"藝術中心","mall":"Bandra East"}
var data={"chapters":{},"workshops":0,"favours":0,"explored":[],"stamps":0,"paid":0,"score":0,"record":0,"mods":{},"reels":0,"stories":0,"events":0,"best":{},"combo":0,"offset":0,"deal":false,"jobs":0}
var ganga=PackedByteArray()
var fog=PackedByteArray()
var open_count=0
var grid={}
var channels={}
var decks={}
var plan
var ids=[]
var paths=AStar2D.new()
var net={}
var changes=false
var last=Vector2.INF
var test=false

func _init(info,testing):
 plan=info
 test=testing
 ganga.resize(HEIGHT*WIDTH)
 fog.resize(WIDTH*HEIGHT)
 if not test and FileAccess.file_exists(SAVE):
  var old=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
  if old is Dictionary:
   merge(old)
   for index in old.get("explored",[]):
    if index is float and index>=0 and index<fog.size():fog[int(index)]=1
   for index in old.get("ganga",[]):
    if index is float and index>=0 and index<ganga.size():ganga[int(index)]=1
   open_count=fog.count(1)
 for key in plan.nodes:
  paths.add_point(ids.size(),point(key))
  ids.append(key)
  net[key]=[]
 for path in plan.rivers:
  for j in range(1,path.size()):
   var l=path[j-1]
   var r=path[j]
   water_segment(channels,Vector2(l[0],l[1]),Vector2(r[0],r[1]),l[2],r[2])
 for e in plan.roads:
  water_segment(decks,Vector2(e.x,e.z),Vector2(e.u,e.v),e.width*.5+.2,e.width*.5+.2)
  paths.connect_points(ids.find(e.a),ids.find(e.b))
  net[e.a].append(e.b)
  net[e.b].append(e.a)
 for b in plan.solids:
  var r=Vector2.ONE*(sqrt(b.w*b.w+b.d*b.d)+2.6)
  var lo=cell(Vector2(b.x,b.z)-r)
  var hi=cell(Vector2(b.x,b.z)+r)
  for x in range(lo.x,hi.x+1):
   for y in range(lo.y,hi.y+1):
    var k=Vector2i(x,y)
    if not grid.has(k):grid[k]=[]
    grid[k].append(b)

func merge(old):
 if old.has("handbrake") and int(old.handbrake) in [KEY_CTRL,KEY_ALT,KEY_SHIFT,KEY_COMMA,KEY_PERIOD,KEY_SLASH,KEY_SEMICOLON]:
  data.handbrake=int(old.handbrake)
 data.gangaSeals=int(data.get("gangaSeals",0))|int(old.get("gangaSeals",0))
 for k in ["stamps","reels","stories","events","jobs","workshops"]:
  data[k]=int(data[k])|int(old.get(k,0))
 for k in ["paid","record","score","combo","favours"]:data[k]=max(data[k],old.get(k,0))
 for k in old.get("best",{}):
  var score=old.best[k]
  data.best[k]=max(score,data.best.get(k,0)) if k=="dance" else min(score,data.best.get(k,INF))
 for k in old.get("mods",{}):
  if not data.mods.has(k):data.mods[k]=old.mods[k]
 data.deal=data.deal or old.get("deal",false)
 if old.get("chapters") is Dictionary:
  for k in ["curry","film","reel","chase","parcel","fare","lap"]:
   if old.chapters.get(k) is String:data.chapters[k]=old.chapters[k]
 if data.deal and not data.chapters.has("reel"):data.chapters.reel="exclusive"
 data.offset=clamp(int(old.get("offset",data.offset)),-250,250)
 changes=true

func legacy(path):
 var old=JSON.parse_string(FileAccess.get_file_as_string(path))
 if not old is Dictionary or not (old.has("bharat06") or old.has("its-passport")):return false
 for k in ["bharat06","its-passport"]:
  var sub=old.get(k,{})
  if sub is String:sub=JSON.parse_string(sub)
  if sub is Dictionary:merge(sub)
 save()
 return true

func save():
 if test or not changes:return
 data.ganga=[]
 data.explored.clear()
 for i in fog.size():
  if ganga[i]:data.ganga.append(i)
  if fog[i]:data.explored.append(i)
 var f=FileAccess.open(SAVE,FileAccess.WRITE)
 if f:
  f.store_string(JSON.stringify(data))
  f.close()
  changes=false

func cell(p):return Vector2i((p/12.).floor())

func obstacle(p,half,angle):
 var shape={"type":"prop","x":p.x,"z":p.y,"c":cos(angle),"s":sin(angle),"w":half.x,"d":half.y}
 var lo=cell(p-Vector2.ONE*(half.length()+1.3))
 var hi=cell(p+Vector2.ONE*(half.length()+1.3))
 for x in range(lo.x,hi.x+1):
  for z in range(lo.y,hi.y+1):
   var k=Vector2i(x,z)
   if not grid.has(k):grid[k]=[]
   grid[k].append(shape)

func solid(p,r=.36,ignore_fence=false):
 for b in grid.get(cell(p),[]):
  if ignore_fence and b.type=="wall":continue
  var x=p.x-b.x
  var y=p.y-b.z
  var u=maxf(0,absf(x*b.c-y*b.s)-b.w)
  var v=maxf(0,absf(x*b.s+y*b.c)-b.d)
  if u*u+v*v<r*r:return true
 return false

func slide(pos,delta,r,under_bridge=false):
 var q=pos+delta
 if not solid(q,r,under_bridge):return q
 q=Vector2(pos.x+delta.x,pos.y)
 if not solid(q,r,under_bridge):return q
 q=Vector2(pos.x,pos.y+delta.y)
 return q if not solid(q,r,under_bridge) else pos

func point(k):
 var v=plan.nodes[k]
 return Vector2(v[0],v[1])

func nearest(p):return ids[paths.get_closest_point(p)]

func route(p,k):
 var path=paths.get_point_path(paths.get_closest_point(p),ids.find(k))
 if path.size()>1 and p.distance_to(path[1])<path[0].distance_to(path[1]):path.remove_at(0)
 path.insert(0,p)
 return path

func explore(pos,east=false):
 var cells=ganga if east else fog
 if last.distance_squared_to(pos)<.65:return
 last=pos
 var c=(pos+OFFSET)/CELL
 for y in range(maxi(0,int(c.y)-7),mini(HEIGHT,int(c.y)+8)):
  for x in range(maxi(0,int(c.x)-7),mini(WIDTH,int(c.x)+8)):
   var i=x+WIDTH*y
   if cells[i]==0 and Vector2(x+.5,y+.5).distance_squared_to(c)<42.25:
    cells[i]=1
    if not east:open_count+=1
    changes=true

func seen(p,east=false):
 var cells=ganga if east else fog
 var c=Vector2i(((p+OFFSET)/CELL).floor())
 return c.x>=0 and c.y>=0 and c.x<WIDTH and c.y<HEIGHT and cells[c.x+WIDTH*c.y]!=0

func count(mask):
 var n=0
 for i in 16:n+=(int(mask)>>i)&1
 return n

func medals():return int(data.record>=30)+int(data.record>=60)+int(data.score>=500)
func progress():return roundi((count(data.events)+medals()/3.)*100./6.)
func completed(i):
 if i==5:return medals()==3
 if i<5:return (data.events&(1<<i))!=0
 if i<10:return (data.stories&(1<<(i-6)))!=0
 return (data.jobs&(1<<(i-10)))!=0

func water_segment(table,a,b,r1,r2):
 var reach=Vector2.ONE*(maxf(r1,r2)+.8)
 var lo=cell(a.min(b)-reach)
 var hi=cell(a.max(b)+reach)
 for x in range(lo.x,hi.x+1):
  for z in range(lo.y,hi.y+1):
   var k=Vector2i(x,z)
   if not table.has(k):table[k]=[]
   table[k].append([a,b-a,1./maxf((b-a).length_squared(),.01),r1,r2])

func clearance(p,segments):
 var best=-INF
 for edge in segments:
  var delta=p-edge[0]
  var u=clampf(delta.dot(edge[1])*edge[2],0.,1.)
  best=maxf(best,lerpf(edge[3],edge[4],u)-(delta-edge[1]*u).length())
 return best

func depth(p,below=false):
 var k=cell(p)
 if not channels.has(k):return -INF
 var dist=clearance(p,channels[k])
 if not below and dist>-.4 and decks.has(k) and clearance(p,decks[k])>0:return -1.
 return dist

