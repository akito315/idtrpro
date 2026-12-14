"""blender -b -t 4 -P Pipeline/cast.py -- /tmp/its/raw /tmp/its/ref /tmp/its/Cast.blend
Build fitted characters, rigged meshes, Blender Actions and the runtime joint streams.
The local frame directory never enters the blend or the game.
"""
import bpy,sys,json,math,random
from math import pi,sin,cos,exp
from mathutils import Vector,Matrix
import numpy as np
from pathlib import Path
raw,refs,dest=map(Path,sys.argv[sys.argv.index('--')+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
scene.frame_end=48
catalog=json.loads((raw/'mesh.json').read_text())
buf=(raw/'mesh.bin').read_bytes()
info={'sections':{},'meshes':[],'clips':{}}
out=(raw/'actors.bin').open('wb')
axis=Matrix.Rotation(pi/2,4,'X')
mat=bpy.data.materials.new('Dyed cotton and skin')
mat.use_nodes=True
nodes=mat.node_tree.nodes
a=nodes.new("ShaderNodeVertexColor");a.layer_name='Dye';a.location=(-480,150)
mat.node_tree.links.new(a.outputs[0],nodes['Principled BSDF'].inputs['Base Color'])
nodes['Principled BSDF'].inputs['Roughness'].default_value=.75
# The library of video studies stays external. Read all available samples into Blender.
studies={}
for f in sorted(refs.glob('*.png'))+[Path(__file__).resolve().parents[1]/'Models'/'Wardrobe.png']:
 im=bpy.data.images.load(str(f))
 w,h=im.size
 pixels=np.empty(w*h*4,'f');im.pixels.foreach_get(pixels)
 studies[f.stem]=pixels.reshape(h,w,4)[::-1,:,:3].copy()**2.2
 bpy.data.images.remove(im)
assert len(studies)>=116
studies['front']=studies['walk_0']
cuts_report=json.loads((refs/'cuts.json').read_text())
assert len(cuts_report)>=23
print('Blender MovieClip samples',len(studies)-2)
sys.path.insert(0,str(Path(__file__).resolve().parent))
from anatomy import sculpt
from retarget import fit,plant
from surface import Draper
from performance import controls,shapes
draper=Draper(studies)
draper.attach(mat)
for k in ['eat','fight','fall','run','jump','swim','smoke','walk','nimAg','MkSIS','sORyo','vzlnL','wVPor','eXpJz','FKrSK']:
 assert k+'_0' in studies,k
# Names, height factor, shoulder breadth, tunic, trousers, complexion, hair, face landmarks
cast=[
 ('US Traveller',1,1,'564d36','b1946d','bb7956','342320',('front',768,381,110,19)),
 ('Dev - wedding guest',1.045,1,'f4e6cc','f1eade','aa6640','181619',('nimAg_3',448,228,61.5,11.1)),
 ('Lata - commuter',.902,.82,'813e40','ab9882','895539','1e1a16',('MkSIS_0',448,211,68,11.9)),
 ('Meera - runner',.954,.85,'651c24','7e1e2c','b6784f','20181a',('vzlnL_0',448,207,47,12.25)),
 ('Amit - porter',.98,.97,'9e8c72','594d40','825135','241f1b',('wVPor_0',448,199,63,11.2)),
 ('Bal - sparring club',1.04,1.14,'518fac','f2e7d5','925637','201d1a',None),
 ('Ravi - street poet',.937,.85,'55483c','514336','67402d','514941',None),
 ('Isha - pursuit',1.02,.97,'242830','1c2026','965a39','141313',None),
 ('Sam - sparring club',.99,.94,'bcab92','455461','754328','151517',None),
 ('Arun - tea stall',.972,1.08,'e4b161','394042','824728','312722',None),
 ('Noor - station staff',1.01,.94,'e0e3d8','242c41','a46549','29201d',None),
 ('Tara - architect',.95,.86,'1b686a','163d46','995b40','211812',None),
 ('Rohit - auto driver',.98,1.02,'b2a688','675743','76432c','231916',None),
 ('Nila - florist',.91,.83,'833d58','b45626','9b6347','1b1310',None)]
# Regional wardrobe variants. Reuse clothing cuts, not the face image.
cast.extend([
 ('Kiran - boatman',.957,.97,'ca7239','47453c','70432e','2a2119',None),
 ('Preeti - ghat visitor',.938,.84,'28505e','408280','985434','241d1c',None),
 ('Anil - ferryman',1.,1.06,'e0c493','946b45','865132','362920',None),
 ('Rina - ghat visitor',.97,.84,'984635','d59c3c','9d664a','31211a',None),
 ('Adil - office commuter',.995,.98,'bfdaea','2d3948','96563a','181415',None),
 ('Nita - business district',.97,.84,'8b4f69','3d3648','9d6849','2d241e',None),
 ('Vijay - market shopper',.982,1.014,'6b8671','39352a','885736','221811',None),
 ('Reva - market visitor',.96,.85,'28394d','426486','965e44','201715',None)])
cast.append(('Mina - riverside',.92,.85,'b8652b','253251','895539','6c665c',('Wardrobe',1536,1374,161,15.5)))
cast.extend([
 ('Arvind - constable',1.02,1.06,'b6996f','aa8e66','9c6848','181618',('XcYbi_0',448,236,61,10.5)),
 ('Neel - college student',.986,.96,'23314b','344762','9a6844','191918',('O5aSz_0',448,223,56.5,10.6)),
 ('Kavya - doctor',.963,.87,'eae8e7','243455','aa6b47','271b1a',('O1LGk_0',448,221,60,12.2)),
 ('Viren - banker',1.045,1.035,'212939','1e2736','a27051','241c1a',('unD3A_0',448,211.5,54,11.8)),
 ('Asha - constable',.975,.938,'b1966f','af916b','935f43','1a181a',('XWzpv_0',448,213,53,11.7))])
def uniform(b):
 # Hand-cut collar points, pockets, breast plaques, piping and belt.
 if role in [23,27]:
  for s in [-1,1]:
   ring(b,'a48c68',[(.398,.003,.005,.082*s,-.136),(.468,.043,.015,.069*s,-.114),(.513,.032,.02,.06*s,-.076),(.54,.014,.019,.057*s,-.038)],18,.002)
   ring(b,'b89e76',[(.197,.028,.005,s*.087,-.106),(.216,.049,.009,s*.09,-.114),(.314,.051,.015,s*.091,-.125)],12,.002)
   ring(b,'c5a878',[(.284,.006,.006,s*.091,-.144),(.303,.052,.012,s*.09,-.137),(.325,.051,.013,s*.09,-.133)],12)
   oval(b,'584836',.089*s,.298,-.152,.005,.006,.003)
   oval(b,'a18460',.141*s,.483,0,.067,.012,.056)
   for j in range(2):oval(b,'c1beb7',(.12+.027*j)*s,.495,-.017,.01,.005,.01)
   oval(b,'282b32',.087*s,.361,-.135,.048,.016 if s==-1 else .011,.005,16)
   for j in range(7):oval(b,'dedbce',(.056+j*.01)*s,.363,-.14,.002,.005,.002,5)
   oval(b,'222129',.177*s,-.05,.016,.033,.08,.055)
  ring(b,'211e1c',[(-.034,.19,.142),(.016,.189,.146)],30)
  oval(b,'9a9081',0,-.007,-.146,.034,.027,.006,16)
  if role==23:
   ring('neck','242524',[(.185,.091,.115,0,-.015),(.228,.103,.12,0,-.017)],26)
   ring('neck','b29a70',[(.217,.104,.122,0,-.02),(.263,.122,.147,0,-.035),(.277,.104,.123,0,-.029),(.284,.011,.01)],32)
   oval('neck','232124',0,.19,-.125,.099,.009,.069,24)
   oval('neck','c3c2b4',0,.238,-.16,.019,.027,.008,16)
   for s in [-1,1]:oval('neck','181717',s*.015,.112,-.114,.022,.008,.005,12)
 elif role in [24,25,26]:
  white='edebe6'
  doctor=role==25
  student=role==24
  front=pants if doctor else white
  if student:
   include('bag',6,[.17,.2,.24])
   ring(b,shirt,[(.278,.084,.049,0,.136),(.407,.144,.062,0,.135),(.55,.159,.076,0,.073),(.59,.109,.071,0,.054)],24,.008)
   for j in range(31):
    u=j*2*pi/31
    oval('neck',hair,.071*sin(u),.256+.017*sin(3*u),.097*cos(u)-.023,.029,.04,.036,10)
  ring(b,front,[(-.052,.074,.014,0,-.118),(.052,.071,.025,0,-.132),(.216,.065,.024,0,-.119),(.331,.07,.022,0,-.132),(.438,.081,.019,0,-.116),(.508,.067,.013,0,-.084)],22,.002)
  for s in [-1,1]:
   ring(b,shirt,[(-.055,.067,.041,s*.129,-.082),(.061,.057,.045,s*.119,-.088),(.246,.081,.046,s*.112,-.081),(.389,.061,.048,s*.13,-.085),(.477,.047,.037,s*.111,-.073)],20,.003)
   if student:
    ring(b,'272626',[(.17,.016,.014,.143*s,-.12),(.399,.02,.017,.128*s,-.133),(.497,.023,.052,.124*s,-.052),(.514,.022,.059,.117*s,.014)],14)
    ring(b,'18202e',[(.274,.003,.003,.091*s,-.152),(.448,.004,.005,.084*s,-.14),(.532,.005,.007,.086*s,-.06)],8)
   else:
    ring(b,'30384c' if not doctor else 'fffcf9',[(.209,.001,.002,s*.046,-.153),(.396,.036,.01,s*.093,-.137),(.419,.016,.014,s*.086,-.134),(.444,.031,.009,s*.093,-.128),(.512,.014,.015,s*.071,-.09)],14)
   if doctor:
    ring(b,'28272b',[(.223,.005,.005,.103*s,-.151),(.366,.005,.005,.111*s,-.143),(.477,.005,.005,.093*s,-.103),(.518,.005,.005,.086*s,-.05)],8)
    oval(b,'aaa8a4',s*.103,.218,-.154,.018,.019,.005,12)
  if role==26:
   ring(b,'393747',[(.11,.012,.003,0,-.139),(.309,.034,.007,0,-.156),(.422,.017,.009,0,-.146),(.453,.024,.009,0,-.139),(.485,.011,.008,0,-.117)],12)
   ring(b,'1b2335',[(-.072,.178,.142),(.083,.165,.136),(.207,.083,.017,0,-.141)],22,.002)


# Wardrobe study coordinates, fitted to the rest mesh. Only bake covered fabric.
cuts={1:(159,497,198,730),2:(882,511,267,892),3:(399,474,235,908),4:(635,501,206,501),6:(1138,540,243,761),22:(1387,522,253,887)}
def dress(x,y,z,t,c):
 if role in (1,2,3,4) or role not in cuts:return x,y,z,c
 cx,waist,collar,hem=cuts[role]
 u=cx-x*395
 if y<0:
  d=.91 if id in (2,3,13) else (.54 if id==1 else .37)
  v=waist-y*(hem-waist)/d
 else:v=waist-y*(waist-collar)/.5
 if role==3:
  v=586-min(y,.06)*341 if key_part=='hem' else 374-max(0,y)*276
  u=399-x*319
 if role in [2,22,6]:u=cx-x*245
 if role==6:u=1160-x*122
 color=sample_color('Wardrobe',u,v,1536)
 blend=.86*min(1,max(0,-cos(t))*2.7)
 if min(color)<.82 and not (role==3 and y>.35):c=c*(1-blend)+color*blend
 return x,y,z,c
def dye(h):
 if not isinstance(h,str):return np.array(h)
 return (np.array(list(bytes.fromhex(h)))/255.)**2.2
def v(x,y,z):return Vector((x,-z,y))
def ring(b,col,profile,n=16,waves=0,tex=None,cap=True):
 p,f,c=parts[b];base=len(p)
 for i,row in enumerate(profile):
  y,w,d,x,z=(*row,0,0)[:5]
  for j in range(n):
   t=2*pi*j/n
   dr=waves*(.58*sin(13*t+5*y)+.46*sin(7*t-2*y)+.46*cos(3*t+56*y))
   X=x+(w+dr)*sin(t);Z=z+(d+dr)*cos(t)
   Y=y+waves*.51*sin(5*t+y*41)
   rgb=dye(col)
   if tex:X,Y,Z,rgb=tex(X,Y,Z,t,rgb)
   p.append((X,Y,Z));c.append(rgb*(1+waves*6*sin(5*t+37*y)))
   k=base+i*n+j;l=base+i*n+(j+1)%n
   if i:f.extend([(k-n,l-n,k),(l-n,l,k)])
 top=base+(len(profile)-1)*n
 for i in range(1,n-1):
  if cap:f.append((base,base+i+1,base+i))
  f.append((top,top+i,top+i+1))
def oval(b,col,x,y,z,w,h,d,n=10):
 ring(b,col,[(y+h*sin(a),w*cos(a),d*cos(a),x,z) for a in np.linspace(-1.54,1.54,7)],n)
def from_old(name):
 ent=catalog['sections']['man0'][name];me=catalog['meshes'][ent['id']]
 start=me['start'];r={}
 for k,size in me['attrs'].items():
  r[k]=np.frombuffer(buf,np.int32 if k=='idx' else np.float32,size,start).copy()
  start+=size*4
 return r['pos'].reshape(-1,3)+np.array(ent['m'][12:15]),r['idx'].reshape(-1,3),r['rgb'].reshape(-1,3)
def include(b,id,factor):
 p,f,c=parts[b];x,m,r=from_old(id)
 f.extend(m+len(p));p.extend(x);c.extend(r*factor)
def sample_color(source,x,y,scale):
 im=studies[source];h,w=im.shape[:2]
 return im[min(h-1,max(0,round(y*w/scale))),min(w-1,max(0,round(x*w/scale)))]
def throat(x,y,z,t,c):
 # Colour under the jaw and along the sternocleidomastoids.
 s=.7+.16*sin(2*t+16*y)**2-.26*max(0,-cos(t))*min(1,max(0,y/.045))
 return x,y,z-.008*sin(t)**2,c*s
def face(x,y,z,t,c):
 front=max(0,-cos(t))
 def bell(cx,cy,w,h):
  return exp(-((abs(x)-cx)/w)**2-((y-cy)/h)**2)
 z-=front*(.018*bell(0,.137,.012,.028)+.009*bell(0,.122,.013,.01)
          +.006*bell(.014,.121,.007,.006)+.007*bell(.044,.133,.023,.019)
          -.006*bell(.033,.157,.022,.012)+.004*bell(.03,.171,.024,.01)
          +.009*bell(0,.096,.033,.012)+.007*bell(0,.067,.032,.012)
          +.003*bell(.008,.099,.012,.003)+.003*bell(0,.089,.018,.004)-.0018*bell(0,.093,.02,.0018)
          +.004*bell(.032,.17,.026,.007)-.002*bell(.036,.147,.013,.005))
 if src and front>.06 and y<.208:
  pic,scale,cx,cy,dist=src
  weight=min(1,(front-.06)*3.5)
  if id in (2,3,11,13) or role==27:
   weight*=min(1,max(0, (.031+.045*min(1,max(0,(y-.096)/.045))-abs(x))*75))
   weight*=min(1,max(0,(y-.057)*52))
  weight*=min(1,max(0,(.069-abs(x))*53))
  u=cx-x*dist/.033;vv=cy+(.157-y)*dist/.033*1.15
  tint=sample_color(pic,u,vv,scale)
  if not (tint[0]>.6 and tint[2]>.24 and tint[1]<.12) and min(tint)<.72:
   if role in [24,26] and y<.068:
    tint=tint*.25+c*.75
   c=c*(1-weight)+tint*weight*1.12
 return x,y,z,c
def coat(x,y,z,t,c):
 if cos(t)<-.37 and hero:
  tx=380-x*595
  ty=519-y*589
  if abs(tx-380)<107 and ty>177:
   rgb=sample_color('front',tx,ty,768)
   if rgb[2]<rgb[0] and rgb[1]>.009 and rgb[2]<rgb[1]*1.14:c=rgb*.81
   if abs(x)<.045 and y>.425 and rgb[2]<rgb[1]*1.12:c=rgb*.58
 return x,y,z,c
def stitched(x,y,z,t,c):
 if role==25:
  if y<.10 and z<-.068 and abs(x)<.052-.04*y:c=dye(pants)
  return x,y,z,c
 if role>=23:return x,y,z,c
 if id in (2,3,13):
  # Alternating block-printed gold motifs in the sari pleats.
  q=cos(26*t+pi*round(y*12))+cos(2*pi*y*12)
  if q>1.14:c=c*.45+dye('c3995c')*.55
  c=c*(.85+.18*cos(13*t+5*y))
 if role in cuts:return dress(x,y,z,t,c)
 if src:
  pic,scale,cx,cy,dist=src
  px={1:(132,208,76),4:(127,176,91),2:(133,330,186),3:(123,347,177)}.get(id)
  if px:
   # Planar cloth study on the front, fade into hand-dyed colour at the side seams.
   tx,ty,top=px
   v=ty-y*185 if y>=0 else ty-y*143
   rgb=sample_color(pic,tx-140*x,v,scale)
   if max(rgb)-min(rgb)>.018:
    alpha=min(.79,max(0,-cos(t))*.86)
    c=c*(1-alpha)+rgb*alpha
 return x,y,z,c
def trousers(k,t):
 p,f,c=parts[k]
 v=np.array(p);x,y,z=v.T
 X=300-np.clip((abs(x)-.026)*455,-30,34)
 Y=np.clip((780 if t else 552)-y*(470 if t else 541),567,961)
 rgb=studies['front'][Y.astype(int),X.astype(int)]
 ok=(rgb[:,1]>.025)&(rgb[:,2]<rgb[:,1])
 c[:]=np.where(ok[:,None],np.array(c)*.21+rgb*.79,np.array(c))
def sleeve(x,y,z,t,c):
 is_low=key_part=='elbow'
 px=(226 if is_low else 247)+(0 if is_low else (y+.17)*106)+sin(t)*23
 py=(404 if is_low else 252)-y*(553 if is_low else 495)
 rgb=sample_color('front',px,py,768)
 if rgb[1]>.012 and rgb[2]<rgb[1]*1.12 and rgb[0]<.37:c=.88*rgb+.12*c
 fold=.005*sin(104*y+2*sin(4*t+8*y))+.003*cos(7*t+23*y)
 return x+fold*sin(t),y,z+fold*cos(t),c
def pivot(name,parent,x,y,z):
 bones[name]=(parent,Vector((x,y,z)))
 parts[name]=([],[],[])
def model():
 global key_part,tags
 pivot('root','',0,0,0);pivot('body','root',0,0,0);pivot('chest','body',0,.973,0)
 pivot('neck','chest',0,.524 if hero else (.49 if id in [2,3,11,13] else .499),-.019);pivot('bag','chest',0,.459,.134)
 fem=id in (2,3,11,13) or role==27;sari=id in (2,3,13)
 gold='d2a453';edge='a46259' if id==2 else gold
 b='neck'
 ring(b,skin,[(-.05,.078,.074),(.009,.065,.063),(.047,.049 if fem else .058,.056),(.102,.057,.053)],40,0,throat)
 neck_start=len(parts[b][0])
 prof=[(.049,.021,.036,-.051),(.057,.038,.056,-.039),(.079,.056,.068,-.032),(.109,.069,.079,-.025),(.137,.076,.088,-.019),(.16,.077,.095,-.016),(.195,.078,.096,-.015),(.222,.069,.079,-.012),(.24,.045,.05,-.006),(.249,.009,.008,0)]
 profile=[(y,*[np.interp(y,[p[0] for p in prof],[p[k] for p in prof]) for k in (1,2)],0,np.interp(y,[p[0] for p in prof],[p[3] for p in prof])) for y in np.linspace(.049,.249,92 if hero else (68 if src else 17))]
 if hero:ring(b,skin,profile,148,0,face)
 else:socket=sculpt(parts[b],role,fem,dye(skin),dye(hair),face)
 hair_start=len(parts[b][0])
 # Swept hairline with lower temples and irregular ridges. The roots turn
 # into the occipital mass instead of ending in a horizontal rim.
 def hairline(a):
  front=-cos(a)
  brow=.202+.007*abs(sin(4*a))-.004*cos(13*a+role*.13)
  behind=.102+.078*min(1,max(0,(front+.53)*2.8))
  if front<.24:return behind-.025*exp(-((front-.2)/.12)**2)
  amt=min(1,(front-.24)*2.23)
  return (behind-.022*exp(-((front-.2)/.12)**2))*(1.-amt)+amt*brow
 def scalp(a,f):
  # Contour the temple independently from the crown. Short, swept quiff
  # on the guest, centre part on the bun, soft fringe on the student.
  f=min(1.,max(0.,f))
  lower=hairline(a)
  part=.0035*exp(-(sin(a)/.091)**2) if fem else 0.
  h=lower+(.269+(.006 if role==1 else 0.)-lower)*sin(pi*.5*f)
  h+=.004*sin(3*a+role)*sin(pi*f)-part+.004*f
  half=1 if h<.203 else max(.016,cos((h-.203)*1.43/(.077 if role==1 else .071)))
  width=(.079+.005*sin(f*4.6))*half
  depth=(.102-.012*max(0,-cos(a))*(1-f)**7+.003*sin(f*5.3))*half
  x=width*sin(a)+(.009 if role==1 else .002)*f
  z=-.013+depth*cos(a)
  if not hero and role not in (10,12,23,27):
   curl=role in (4,5,8,13,14,21,24)
   fl=(.013 if curl else .006)*sin(pi*f)*(.76+.24*cos(18*a+15*f))
   h+=fl+(.004 if curl else .001)*sin(19*a+9*f)*sin(pi*f)
   x+=fl*sin(a)+sin(role*4)*.012*f*f
   z+=fl*cos(a)
  return x,h,z
 def crown(x,y,z,t,c):
  f=y
  x,y,z=scalp(t,f)
  flow=65*t+19*f+2*sin(7*t+8*f)
  dr=.001*sin(flow)+.0006*cos(flow*.46)
  return x+dr*sin(t),y,z+dr*cos(t),c*(1.04+.22*cos(flow)+.24*sin(122*t+29*f))
 ring(b,hair,[(f,1,1) for f in np.linspace(0,1,17)],96,0,crown,False)
 lock_start=len(parts[b][0])
 rng=random.Random(role*742+31)
 if not hero and role not in (10,12,23):
  for i in range(108+role%5*9):
   angle=rng.random()*2*pi
   ringlet=role in (4,5,8,13,14,21,24)
   ray=rng.uniform(.00039,.00148) if ringlet else rng.uniform(.00022,.00094)
   strand=[]
   for t in np.linspace(0,1,10):
    a=angle+(.21*sin(angle) if fem else (.22+.34*sin(role)))*t
    xx,yy,zz=scalp(a,t*.94)
    if ringlet:
     xx+=.0035*cos(i+28*t)*sin(pi*t)
     zz+=.0035*sin(i+28*t)*sin(pi*t)
     yy+=.005*sin(20*t+i)*sin(pi*t)
    strand.append((yy+.0017*sin(pi*t),ray*(1.08-.96*t),ray*(1.08-.96*t),xx+.0007*sin(a),zz+.0007*cos(a)))
   ring(b,dye(hair)*rng.uniform(.88,3.1),strand,5)
  if fem:
   for sign in [-1,1]:
    for i in range(3):
     offset=rng.uniform(-.001,.001)
     ring(b,hair,[(.078+.118*t,.0003+.0008*t,.0004+.0009*t,sign*(.072+offset+.005*sin(t*8+i*.4)),-.03-.017*t+.009*sin(t*9)) for t in np.linspace(0,1,14)],6)
 sections[b]=[(neck_start,hair_start,'face'),(hair_start,lock_start,'hair'),(lock_start,len(parts[b][0]),'lock')]
 # Separate sclera, iris, lash line and eyelid rims follow the curvature of
 # each eye socket. All offsets use the actual head profile in local space.
 def eye_depth(x,y):
  if not hero:return socket(x,y)
  row=min(len(profile)-1,max(0,round((y-.049)/.2*(len(profile)-1))))
  _,width,depth,_,cz=profile[row]
  t=pi-math.asin(x/width)
  return face(x,y,cz+depth*cos(t),t,dye(skin))[2]
 def aperture(s,feature,rows):
  p,f,c=parts[b]
  first=len(p)
  count=36
  for j in range(rows+1):
   v=j/rows
   for i in range(count+1):
    u=i*2/count-1
    x=s*.032+u*.0146
    arc=(1-u*u)**.72
    mid=.1568+s*u*(.0012 if hero else .0016+.0014*sin(role*2.3))
    bottom=mid-.00294*arc
    top=mid+.00412*arc
    if feature=='eye':
     y=bottom+(top-bottom)*v
     r=math.hypot(x-s*.032,y-.1578)
     iris=math.atan2(y-.1578,x-s*.032)
     # Shadow from the lid, radial striations, dark limbus and catchlight.
     col=dye('ae9787')*(.89-.49*v**2-.28*u*u)
     if r<.00635:col=dye('422e24')*(.76+.2*sin(31*iris)+.11*cos(46*iris))
     if r<.0036 or .0053<r<.00625:col=dye('110d0d')
     if math.hypot(x-s*.032+.0019,y-.1591)<.00084:col=dye('ded5b9')
     depth=.00092+.0019*(1-u*u)*sin(pi*v)
    else:
     high=feature=='upper'
     y=(top+.0049*v*arc) if high else (bottom-.0035*v*arc)
     depth=.0020*(1-v)+.0017*sin(pi*v)-.0003*v
     tint=face(x,y,0.,pi,dye(skin))[3]
     col=.68*tint+.32*dye(skin)*(.5 if high else .84)
     if high and j in [0,1]:col=dye(hair)*.38
     elif j==0:col=dye(skin)*.23
    p.append((x,y,eye_depth(x,y)-depth));c.append(col)
    k=len(p)-1
    if j and i:
     tri=[(k-count-2,k,k-count-1),(k-count-2,k-1,k)]
     f.extend([tuple(reversed(q)) for q in tri] if feature=='lower' else tri)
  sections[b].append((first,len(p),feature))
 for sign in [-1,1]:
  for label,rows in [('eye',17),('upper',5),('lower',4)]:aperture(sign,label,rows)
 if fem:
  oval(b,hair,0,.132,.074,.074,.067,.063,28)
  if id!=2:oval(b,'a32020',0,.18,-.112,.003,.004,.002)
  if role==3:
   for i in range(9):oval(b,'bb8a40',-.003,.193+i*.006,-.121+.003*i,.0022,.0032,.003,8)
   oval(b,'d6a556',-.003,.197,-.122,.008,.011,.004,14)
 if not src:oval(b,'723834',0,.094,-.108,.026,.004,.004)
 for s in [-1,1]:
  if hero:oval(b,dye(skin)*.78,.076*s,.139,-.006,.011,.026,.016,16)
  if hero:oval(b,dye(skin)*.48,.081*s,.14,-.016,.006,.014,.009,12)
  if hero:ring(b,dye(skin)*.69,[(.115+.04*t,.0027,.0021,s*(.081+.004*sin(t*pi)),-.009-.007*sin(t*5)) for t in np.linspace(0,1,12)],8)
  if fem:
   ring(b,'c58e46',[(.092,.011,.01,.082*s,-.016),(.099,.012,.01,.082*s,-.016),(.116,.002,.004,.081*s,-.016)],18)
   oval(b,gold,.081*s,.115,-.018,.006,.006,.006,12)
  if not src:
   oval(b,'d2b8a1',.032*s,.155,-.1,.015,.005,.004)
   oval(b,'251e18',.032*s,.155,-.103,.006,.006,.003)
   oval(b,hair,.033*s,.168,-.106,.024,.004,.004)
  if id in (4,6,8,12) and role<23:
   for i in range(15):
    u=i*.22
    oval(b,hair,.079*s*sin(u),.21+random.uniform(-.035,.034),.096*cos(u)-.01,.013,.029,.012,6)
  if id in (5,6,9,10,12) and role<23:oval(b,hair,s*.018,.107,-.11,.021,.009,.007)
 if id==6:
  oval(b,hair,0,.056,-.071,.049,.036,.036)
  for j in range(18):
   u=j*2*pi/18
   oval(b,'767067',.078*sin(u),.213+.024*cos(3*u),.093*cos(u),.022,.029,.019,8)
 if hero or (id in (10,12) and role<23):
  ring(b,'1b2c51',[(.184,.089,.106,0,-.016),(.22,.091,.11,0,-.017),(.251,.083,.099,0,-.015),(.279,.062,.076,0,-.015),(.294,.04,.045,0,-.015),(.301,.006,.007,0,-.015)],38,.001)
  oval(b,'1b2b49',0,.193,-.116,.088,.008,.078,32)
  oval(b,'334a72',0,.301,-.015,.007,.006,.007)
 if id==7:
  for s in [-1,1]:oval(b,'141923',.038*s,.154,-.11,.039,.024,.008)
 b='chest'
 key_part='chest'
 if hero:include('bag',6,[.86,.83,.82])
 if hero:
  # One continuous surface from hem up into the shoulders and stand collar.
  prof=[(-.067,.209,.144),(.01,.198,.14),(.125,.179,.125),(.237,.173,.126),(.326,.19,.14),(.412,.207,.136),(.45,.201,.123),(.488,.152,.1),(.511,.112,.082),(.536,.083,.073)]
  ring(b,shirt,[(y,*[np.interp(y,[p[0] for p in prof],[p[k] for p in prof]) for k in (1,2)]) for y in np.linspace(-.067,.536,126)],152,.004,coat)
  for s in [-1,1]:
   ring(b,'524733',[(.363,.003,.003,s*.057,-.139),(.468,.025,.013,s*.078,-.108),(.52,.022,.018,s*.088,-.055),(.557,.011,.018,s*.07,-.031)],16,.002)
   ring(b,'543427',[(.197,.011,.007,s*.159,-.080),(.264,.012,.01,s*.147,-.092),(.383,.017,.011,s*.144,-.106),(.44,.018,.018,s*.133,-.103),(.491,.019,.029,s*.117,-.064),(.504,.018,.05,s*.105,-.01),(.482,.02,.03,s*.112,.069)],16,.001)
   for y in [.33,.342,.418,.438]:
    oval(b,'9b7349',.143*s,y,-.12,.017,.002,.003,14)
   for y in np.linspace(.351,.414,16):
    oval(b,'917959',.153*s,y,-.121,.0009,.0015,.001,5)
   for y in np.linspace(.001,.382,66):
    ox=.061+.024*cos(y*8)
    oval(b,'7c6b48',s*ox,y,-.121-.006*cos(15*y),.002,.002,.002,5)
  # Small side-loaded pack with canvas grain and shaded seams.
  p,f,c=parts['bag'];xyz=np.array(p)
  c[:]=np.array(c)*(.8+.105*np.sin(44*xyz[:,1]+np.sin(xyz[:,0]*16))+.075*np.sin(xyz[:,0]*245))[:,None]
 else:
  # Smooth side seams from the hem to the collar. The original full-body cuts
  # use the calibrated torso width, rather than a sinusoidal waist.
  wf=.154 if role==1 else (.164 if sari else .17)
  prof=[(-.048,.15 if id in [1,2,3,13] else .173,.102 if id in [1,2,3,13] else .129),(.038,.154 if id in [1,2,3,13] else .169,.111 if id in [1,2,3,13] else .125),(.133,wf,.116),(.203,wf+.002,.12),
        (.305,.18,.134),(.361,.19,.141 if fem else .137),(.407,.193,.129),
        (.453,.192,.114),(.477,.176,.099),(.494,.139,.087),(.511,.09,.073),(.515,.067,.068)]
  ring(b,shirt,[(y,*[np.interp(y,[p[0] for p in prof],[p[k] for p in prof]) for k in (1,2)]) for y in np.linspace(-.048,.515,65)],72,.0017,stitched)
  if not sari and role!=1:ring(b,shirt,[(.473,.102,.091),(.52,.08,.075),(.533,.072,.075)],32,.001)
  if not sari and role not in [1,24,25,26]:
   for j in range(7):
    h=.071*j+.027
    oval(b,'bfa784',0,h,-np.interp(h,[p[0] for p in prof],[p[2] for p in prof]),.005,.005,.004,10)
  if role in (7,10,11,18,19):
   for side in (-1,1):
    ring(b,'173749' if role!=11 else 'a06734',[(h,.004,.003,side*(.007+.265*(h-.246)),-np.interp(h,[r[0] for r in prof],[r[2] for r in prof])-.004+.019*((h-.246)/.26)**3) for h in np.linspace(.246,.506,22)],7)
   ring(b,'e5dfce',[(.173,.035,.006,0,-.126),(.247,.035,.006,0,-.126)],14)
   for t in (.191,.201,.212):ring(b,'32516c',[(t,.023,.002,0,-.132),(t+.004,.023,.002,0,-.132)],10)
  if role in (4,9,12,14,16,20):
   ring(b,'903626' if role%2 else 'c3a989',[(h,.033+.007*sin(9*h),.014,-.108+.009*cos(18*h),-.115+.041*max(0,(h-.39)*8)) for h in np.linspace(.125,.497,29)],22,.0045)
  if role in (5,8,24):
   for sign in (-1,1):
    for j in (0,1):
     ring(b,'dbd9bf',[(h,.004,.004,sign*(.095+j*.016),-.109+.041*max(0,(h-.39)*9)+.016*cos(8*h)) for h in np.linspace(.015,.474,26)],6)
 if role>=23:uniform(b)
 if role in [22,2]:
  for j in range(23):
   u=(j-11)/11
   oval(b,('dbac64' if role==3 else '382c21'),.092*u,.401+.068*u*u,-.135+.046*u*u,.004,.005,.005,6)
  oval(b,gold,0,.397,-.138,.009,.014,.006)
 if role==6:
  for sign in [-1,1]:
   ring(b,'8f4a39',[(u,.022,.017,sign*(.096+.023*sin(7*u)),-.129+.066*max(0,u-.39)*5) for u in np.linspace(.111,.497,28)],14,.005)
 if id==1:
  ring(b,'dcc6a2',[(.491,.092,.093,0,-.006),(.509,.085,.085,0,-.008),(.541,.078,.078,0,-.013)],48)
  ring(b,'ac7b42',[(.54,.079,.079,0,-.013),(.545,.078,.078,0,-.013)],48)
 if id in (9,10,11) and role<23:
  if id==9:ring(b,'334b4e',[(-.29,.198,.155,0,-.016),(.117,.185,.126,0,-.018),(.411,.126,.05,0,-.117)],20,.005)
  else:oval(b,'b98747',-.089,.34,-.123,.041,.028,.01)
 if sari:
  # Keep the outer border clear of the arm. It is attached at the shoulder,
  # flares over the forearm, then hangs as a free, pleated end.
  side=1 if id==2 else -1
  def silk(x,y,z,t,c):
   return x,y,z+.009*sin((x+.01*sin(y*9))*177),c
  wrap_start=len(parts[b][0])
  ring(b,pants,[(y,.083+.011*cos(y*9),.044,side*(.16+.10*min(1,(.49-y)*2.95)+.045*max(0,-y)),.019+.098*min(1,(.49-y)*2.85)) for y in np.linspace(-.832,.49,85)]+[(.497,.043,.048,.148*side,-.002),(.501,.016,.021,.142*side,.001)],36,.004,silk)
  sections['chest']=[(wrap_start,len(parts[b][0]),'wrap')]
 if sari or (id in [1,5,6,8,11] and role!=26):
  pivot('hem','body',0,1.,0)
  key_part='hem'
  length=.91 if sari else (.54 if id==1 or role==25 else .37)
  drape=pants if sari else shirt
  def pleat(x,y,z,t,c):
   fall=max(0,-y/length)
   if sari:
    fold=(.008+.012*fall)*sin(38*t+y*3)*max(0,-cos(t))**12
    z+=fold
    x+=.023*sin(y*5)
   if id==1 and cos(t)<-.87 and y<-.12:
    z+=.023*exp(-abs(x)*115)
   return stitched(x,y,z,t,c)
  ring('hem',drape,[(y,.164+.029*min(1,max(0,-y*7))+.026*max(0,-y),.125+.026*min(1,max(0,-y*6))-.043*y) for y in np.linspace(-length,.025,79)],100,.006 if sari else .0025,pleat)
  if sari and role not in (2,3):ring('hem',edge,[(-length,.228,.198),(-length+.046,.227,.195)],54,.007)
 if role==25:
  for s in [-1,1]:
   ring('hem','e9e8e5',[(-.52,.061,.026,s*.151,-.102),(-.185,.071,.026,s*.125,-.12),(.055,.065,.026,s*.116,-.106)],16,.002)
   ring('hem','dadada',[(-.29,.053,.011,.136*s,-.148),(-.21,.055,.011,.128*s,-.145),(-.2,.05,.012,.128*s,-.149)],14)
 if id==6:
  for j in range(25):
   t=j*2*pi/25
   ring('hem',shirt,[(-random.uniform(.4,.57),.006,.003,.23*sin(t),.176*cos(t)),(-.32,.039,.017,.214*sin(t),.15*cos(t))],6,.006)
 if hero:include('body',21,[1.55,1.49,1.44])
 else:ring('body',pants,[(.838,.124,.089),(.919,.172,.123),(1.03,.149,.11)])
 for i,s in enumerate([-1,1]):
  arm,elbow,wrist,leg,knee,ankle=[k+str(i) for k in ['arm','elbow','wrist','leg','knee','ankle']]
  pivot(arm,'chest',.18*s,.449,0)
  pivot(elbow,arm,(.061 if hero else .043)*s,-.301,0)
  pivot(wrist,elbow,(.006 if hero else -.006)*s,-.231,0)
  pivot(leg,'body',.081*s,.939,0);pivot(knee,leg,.037*s,-.415,0);pivot(ankle,knee,.026*s,-.415,0)
  if hero:ring(arm,shirt,[(-.33,.043,.043,.061*s),(-.254,.047,.052,.052*s),(-.1,.054,.062,.034*s)])
  else:ring(arm,skin if (sari or id in [6,9,10,12]) else shirt,[(-.336,.033,.037,.043*s),(-.308,.039,.042,.043*s),(-.254,.041,.047,.04*s),(-.18,.046,.051,.034*s),(-.1,.049,.054,.024*s)],24)
  short=sari or id in [6,9,10,12]
  key_part='arm'
  if hero:
   ring(arm,shirt,[(-.334,.026,.028,s*.061)]+[(y,.065+.006*cos(y*29),.074+.007*cos(y*17),min(.058,max(.008,-y*.225))*s) for y in np.linspace(-.302,-.047,49)]+[(.003,.064,.071),(.03,.051,.059,-.009*s),(.051,.025,.035,-.023*s)],38,.003,sleeve)
  else:
   ring(arm,shirt,[(y,.055+.002*sin(-y*17),.062+.004*sin(-y*13),min(.043,max(0,-y*.18))*s)
                   for y in np.linspace(-.177 if short else -.318,-.015,29)]
                   +[(.008,.052,.056,-.005*s),(.028,.041,.044,-.01*s),(.04,.027,.03,-.018*s),(.047,.008,.011,-.028*s)],32,.002)
   if sari:ring(arm,'b98d50',[(-.179,.058,.067,.031*s),(-.157,.059,.069,.029*s)],28,.001)
  ring(elbow,skin if short or id==4 else shirt,[(-.245,.024,.029,-.005*s),(-.152,.032,.038,-.004*s),(-.076,.043,.044),(-.038,.043,.046),(.019,.037,.041)],24)
  if not short:
   key_part='elbow'
   if hero:
    ring(elbow,shirt,[(y,.062+.094*y,.067+.102*y,.006*s) for y in np.linspace(-.209,.012,52)]+[(.042,.031,.036)],38,.003,sleeve)
    ring(elbow,'514637',[(-.234,.039,.04),(-.228,.043,.043),(-.202,.047,.047),(-.197,.043,.044)],32,.002)
   else:ring(elbow,shirt,[(y,.054+.061*y,.059+.073*y,-.005*s) for y in np.linspace(-.125 if id==4 else -.226,.028,32)],32,.003)
   if id==1:
    ring(elbow,'c39551',[(-.226,.042,.045,-.005*s),(-.22,.043,.044,-.005*s)],28)
  if sari:
   for u in range(4):
    ring(elbow,'bc843d' if u%2 else 'e8be70',[(v,.033,.037,-.006*s) for v in [-.232+u*.008,-.226+u*.008]],24)
  if not hero:
   ring(elbow,skin,[(-.252,.022,.028,-.006*s),(-.225,.027,.032,-.006*s),(-.162,.032,.035,-.004*s)],20)
  if hero:
   include(wrist,13+6*i,.83)
   include(leg,27+i*6,[1.48,1.45,1.41]);include(knee,26+i*6,[1.48,1.45,1.41]);include(ankle,25+i*6,[1.28,.77,.45])
   trousers(leg,False);trousers(knee,True)
   p,f,c=parts[ankle];c[:]=np.minimum(np.array(c)*[1.15,1.24,1.53],[.17,.091,.052])
   ring(ankle,'523827',[(-.056,.062,.075),(.024,.061,.069),(.077,.059,.068)],22,.003)
   continue
  if role in [23,27]:
   ring(arm,'b3996e',[(-.177,.074,.077,s*.042),(-.141,.076,.081,s*.04)],19,.001)
  if role==6 and i==0:
   ring(wrist,'826544',[(-.18,.041,.038,0,-.058),(-.113,.079,.076,0,-.058),(-.107,.078,.077,0,-.058)],24)
  if role==22 and i==1:
   ring(wrist,'a08668',[(-.375,.075,.073),(-.32,.109,.108),(-.28,.103,.09),(-.14,.033,.03),(-.085,.02,.03)],28,.009)
  # Thenar pad and four individually tapered, relaxed fingers.
  ring(wrist,skin,[(-.094,.015,.032,-.006*s),(-.083,.019,.041,-.004*s),(-.044,.024,.039),(-.009,.025,.031)],24)
  for j,length in enumerate((.068,.077,.073,.056)):
   z=-.028+j*.018
   ring(wrist,skin,[(-.081-length*t,w,w,-s*(.004+.026*t*t),z*(1+.08*t)) for t,w in [(1,.003),(.95,.007),(.7,.008),(.5,.009),(.31,.008),(0,.010)]],10)
  ring(wrist,skin,[(-.098,.006,.006,-.031*s,-.047),(-.086,.011,.011,-.028*s,-.049),(-.056,.016,.015,-.018*s,-.038),(-.027,.012,.016,-.009*s,-.027)],14)
  if i==0 and role in (1,7,10,11,18,19,23,25,26,27):
   ring(wrist,'372522',[(-.007,.029,.035),(.014,.029,.035)],24)
   oval(wrist,'bfa578',s*.027,.004,0,.006,.017,.018,16)
   oval(wrist,'e3dacc',s*.032,.004,0,.002,.014,.015,16)
  ring(wrist,skin,[(-.057,.021,.032),(-.03,.024,.033),(.009,.025,.031),(.038,.024,.029)],22)
  ring(leg,pants,[(-.453,.061,.068,.037*s),(-.323,.068,.075,.032*s),(-.168,.079,.087,.022*s),(-.057,.088,.097,.009*s),(.052,.074,.077)],24,.003)
  ring(knee,skin if id in (6,8) and role!=26 else pants,[(-.45,.034,.039,.026*s),(-.22,.052,.062,.015*s),(-.034,.053,.065),(.016,.051,.064)])
  if id not in [6,8] or role==26:
   oval(knee,pants,0,0,0,.065,.072,.074)
   ring(knee,pants,[(-.422,.055,.061,.026*s),(-.38,.061,.063,.025*s),(-.336,.055,.058,.022*s),(-.147,.067,.08,.013*s),(.039,.065,.073)],16,.005)
  elif id==8:ring(knee,pants,[(-.205,.072,.078,.015*s),(.035,.072,.083)],15,.005)
  oval(ankle,('dad7cf' if role in (24,25) else '242227') if role>=23 else (skin if id in [2,4,5,6,8] else '33231a'),0,-.061,-.046,.056,.048,.122)
  if id in [1,3,7,9,10,11,12,13] or role>=23:
   ring(ankle,'241d1b',[(-.109,.055,.125,0,-.051),(-.098,.061,.137,0,-.05),(-.084,.06,.136,0,-.05),(-.08,.057,.13,0,-.05)],32)
   ring(ankle,'30231b' if role not in [24,25] else 'e1d8cc',[(-.089,.06,.132,0,-.052),(-.067,.058,.126,0,-.054),(-.051,.054,.116,0,-.053),(-.028,.048,.081,0,-.025),(-.009,.042,.062,0,-.004)],32)
   if id==1:oval(ankle,'aa844f',0,-.033,-.113,.036,.007,.008,16)

import subprocess
from mathutils import Euler
track=subprocess.check_output(['ffmpeg','-v','error','-i',str(dest.parent/'Rehearsal.mp4'),'-map','0:s','-f','srt','-']).decode()
for line in track.splitlines():
 if line.startswith('['):
  k,j,val=json.loads(line)
  info['clips'].setdefault(k,[]).append(val)
assert len(info['clips'])==26 and all(len(t)==48 for t in info['clips'].values())
order=['body','chest','neck','bag','hem']+[s+str(i) for pair in [('arm','elbow','wrist'),('leg','knee','ankle')] for i in range(2) for s in pair]
info['order']=order
fit(info['clips'],dest.parent/'captures.json')
info['contacts']=plant(info['clips'])
actions=[]
for role,(name,height,width,shirt,pants,skin,hair,src) in enumerate(cast):
 id=role if role<14 else [8,2,5,13,10,11,4,2,2,12,4,11,8,12][role-14]
 if role==6:src=('Wardrobe',1536,1112,141,16)
 if role==22:shirt='b5692d'
 if role in (5,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21):
  study={5:(634,106,17),7:(403,127,14.5),8:(634,106,17),9:(160,84,17),10:(634,106,17),11:(403,127,14.5),12:(634,106,17),13:(877,163,15)}
  src=('Wardrobe',1536,*study.get(id,(159,84,17)))
 random.seed(role)
 bones={};parts={};sections={};hero=id==0
 model()
 if 'hem' not in bones:pivot('hem','body',0,1.,0)
 arm=bpy.data.armatures.new(name)
 actor=bpy.data.objects.new(name,arm);scene.collection.objects.link(actor)
 bpy.context.view_layer.objects.active=actor
 bpy.ops.object.mode_set(mode='EDIT')
 world={};idx={};sec=info['sections']['man'+str(role)]=[]
 def write_node(key,par,m,mesh=-1):
  sec.append(dict(name=key,parent=par,m=sum([list(col) for col in m.col],[]),id=mesh,override=''))
 for key,(parent,translation) in bones.items():
  bone=arm.edit_bones.new(key)
  world[key]=(world[parent] if parent else Vector())+translation
  bone.head=v(*world[key]);bone.tail=bone.head+Vector((0,.085,0))
  if parent:bone.parent=arm.edit_bones[parent]
  idx[key]=len(sec)
  trans=Matrix.Translation(translation)
  if key=='root':trans=Matrix.Diagonal((width*height,height,height,1))
  write_node(key,idx.get(parent,-1),trans)
 bpy.ops.object.mode_set(mode='OBJECT')
 actor.location=((role%6-2.5)*1.32,(role//6)*2.5,0)
 actor.scale=(width*height,height,height)
 # Measured arm span at elbow height sets a small individual fit correction.
 if role in (1,2,3,4,23,24,25,26,27):
  ref=src[0].split('_')[0]
  a,b=cuts_report[ref]['spans'][0][1]
  actor['SourceSpanPx']=b-a
  actor['Study']=ref
  width*=float(np.clip((b-a)/(178 if role!=2 else 157),.965,1.035))
  actor.scale.x=width*height
 sec[0]["m"][0]=float(actor.scale.x)
 actor.rotation_euler.z=pi
 surface=dict(uv=[],field=[],details=[],pos=[],normal=[],rgb=[],idx=[],bones=[],weights=[])
 offset=0
 for key,(p,f,c) in parts.items():
  if not p:continue
  me=bpy.data.meshes.new(name.split()[0]+'.'+key)
  pts=(np.array(p,'f')+world[key])[:,[0,2,1]]*[1,-1,1]
  me.from_pydata(pts.tolist(),[],np.array(f).tolist());me.update()
  me.polygons.foreach_set('use_smooth',np.ones(len(f),dtype=bool))
  attr=me.color_attributes.new(name='Dye',type='FLOAT_COLOR',domain='POINT')
  attr.data.foreach_set('color',np.array(np.c_[c,np.ones(len(c))],'f').ravel())
  tags=np.full(len(p),'base',dtype='<U5')
  for begin,end,tag in sections.get(key,[]):tags[begin:end]=tag
  uv,detail=draper.project(role,key,p,src,tags)
  field=controls(key,p,tags)
  me.uv_layers.new(name='Tailored').data.foreach_set('uv',np.array(uv[np.array(f).flatten()],'f').ravel())
  me.attributes.new(name='Fabric',domain='POINT',type='FLOAT').data.foreach_set('value',np.array(detail[:,0],'f'))
  me.materials.append(mat)
  ob=bpy.data.objects.new(me.name,me);scene.collection.objects.link(ob);ob.parent=actor
  if key=='neck':shapes(ob,field)
  group=ob.vertex_groups.new(name=key);group.add(list(range(len(p))),1.,'REPLACE')
  # Smooth elbow, shoulder and knee seams using shared weights on each side of a joint.
  indices=np.zeros((len(p),4),np.int32);weights=np.zeros((len(p),4),'f')
  indices[:,0]=idx[key];weights[:,0]=1
  y=np.array(p)[:,1]
  def transition(other,influence):
   sel=influence>0
   weights[sel,1]=influence[sel];weights[sel,0]=1-influence[sel];indices[sel,1]=idx[other]
   dest_group=ob.vertex_groups.new(name=other)
   t=np.round(influence*32).astype(int)
   for value in np.unique(t):
    if not value:continue
    subset=np.where(t==value)[0].tolist()
    dest_group.add(subset,value/32,'REPLACE');group.add(subset,1-value/32,'REPLACE')
  if key.startswith('arm'):
   transition('elbow'+key[-1],np.clip(.5-(y+.301)*6.4,0,1))
   transition('chest',np.clip(.36+y*4.3,0,.66))
  if key.startswith('elbow'):transition('arm'+key[-1],np.clip(.5+y*6.4,0,1))
  if key.startswith('knee'):transition('leg'+key[-1],np.clip(.5+y*6.5,0,1))
  if key.startswith('leg'):transition('knee'+key[-1],np.clip(.5-(y+.415)*6.5,0,1))
  if key=='hem':
   x=np.array(p)[:,0]
   for j in [0,1]:transition('leg'+str(j),np.where((x>0)==bool(j),np.clip(-y*.74,0,.56),0))
  mod=ob.modifiers.new('Joint','ARMATURE');mod.object=actor
  # Export from the Blender mesh and pose data, in Godot's right-handed Y-up basis.
  arr=np.empty(len(p)*3,'f')
  def read(attr):
   me.vertices.foreach_get(attr,arr);return arr.reshape(-1,3)[:,[0,2,1]]*[1,1,-1]
  rgb=np.empty(len(p)*4,'f');me.color_attributes['Dye'].data.foreach_get('color',rgb)
  assert np.allclose(rgb.reshape(-1,4)[:,:3],c)
  for k,vec in dict(uv=uv,field=field,details=detail,pos=read('co'),normal=read('normal'),rgb=rgb.reshape(-1,4)[:,:3],idx=np.array(f)+offset,bones=indices,weights=weights).items():surface[k].append(vec)
  offset+=len(p)
 item={'start':out.tell(),'attrs':{},'type':'tailored'}
 write_node('',0,Matrix.Identity(4),len(info['meshes']))
 for k,values in surface.items():
  data=np.array(np.concatenate(values),'<i4' if k in ['idx','bones'] else '<f4');out.write(data.tobytes());item['attrs'][k]=data.size
 info['meshes'].append(item)
 actor.animation_data_create()
 if hero:
  for k,frames in info['clips'].items():
   act=bpy.data.actions.new(k);act.use_fake_user=True;actor.animation_data.action=act;actions.append(act)
   for frame,sample in enumerate(frames,1):
    for key,ang in zip(order,sample[1:]):
     bone=actor.pose.bones[key]
     bone.rotation_quaternion=(axis.to_3x3()@Euler(ang,'YXZ').to_matrix()@axis.to_3x3().inverted()).to_quaternion()
     bone.keyframe_insert('rotation_quaternion',frame=frame,group=key)
     if key=='body':
      bone.location.z=sample[0];bone.keyframe_insert('location',frame=frame,group=key)
 actor.animation_data.action=actions[{1:0,3:0,5:24,8:25,23:1,24:21,25:0,26:2,27:1}.get(role,[1,1,1,2,13,7,12,2,6,20,19,21,11,22][id])]
 print('Actor',name,len(sec))
out.close()
draper.finish(raw/'Tailor.png')
(raw/'actors.json').write_text(json.dumps(info,separators=(',',':')))
scene.frame_set(8)
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  area.spaces.active.overlay.show_overlays=False
  area.spaces.active.shading.color_type='VERTEX'
  area.spaces.active.region_3d.view_location=(0,5,1)
  area.spaces.active.region_3d.view_distance=14
  area.spaces.active.region_3d.view_rotation=Euler((1.18,0,-.22)).to_quaternion()
bpy.ops.wm.save_as_mainfile(filepath=str(dest.resolve()),compress=True)
