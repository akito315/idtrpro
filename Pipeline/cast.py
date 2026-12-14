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
for f in sorted(refs.glob('*.jpg'))+[Path(__file__).resolve().parents[1]/'Models'/'Wardrobe.png']:
 im=bpy.data.images.load(str(f))
 w,h=im.size
 pixels=np.empty(w*h*4,'f');im.pixels.foreach_get(pixels)
 studies[f.stem]=pixels.reshape(h,w,4)[::-1,:,:3].copy()**2.2
 bpy.data.images.remove(im)
print('Frame studies',len(studies))
sys.path.insert(0,str(Path(__file__).resolve().parent))
from surface import Draper
draper=Draper(studies)
draper.attach(mat)
for k in ['eat','fight','fall','run','jump','swim','smoke','walk','nimAg','MkSIS','sORyo','vzlnL','wVPor','eXpJz','FKrSK']:
 assert k+'_0' in studies,k
# Names, height factor, shoulder breadth, tunic, trousers, complexion, hair, face landmarks
cast=[
 ('Alex - traveller',1,1,'564d36','b1946d','bb7956','342320',('front',768,381,110,19)),
 ('Dev - wedding guest',1.045,1,'f4e6cc','f1eade','aa6640','181619',('nimAg_0',274,133,31,6.4)),
 ('Lata - commuter',.902,.82,'813e40','ab9882','895539','1e1a16',('MkSIS_0',274,131,41,6.5)),
 ('Meera - runner',.954,.85,'651c24','7e1e2c','b6784f','20181a',('vzlnL_0',274,128,27,6.7)),
 ('Amit - porter',.98,.97,'9e8c72','594d40','825135','241f1b',('wVPor_0',274,131,42,7)),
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
 ('Arvind - constable',1.02,1.06,'b6996f','aa8e66','9c6848','181618',('Wardrobe',1536,635,105,17)),
 ('Neel - college student',.986,.96,'23314b','344762','9a6844','191918',('Wardrobe',1536,160,84,17)),
 ('Kavya - doctor',.963,.87,'eae8e7','243455','aa6b47','271b1a',('Wardrobe',1536,403,127,14.5)),
 ('Viren - banker',1.045,1.035,'212939','1e2736','a27051','241c1a',('Wardrobe',1536,160,84,17)),
 ('Asha - constable',.975,.938,'b1966f','af916b','935f43','1a181a',('Wardrobe',1536,403,127,14.5))])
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
 if role not in cuts:return x,y,z,c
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
def ring(b,col,profile,n=16,waves=0,tex=None):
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
 for i in range(1,n-1):f.extend([(base,base+i+1,base+i),(top,top+i,top+i+1)])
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
def face(x,y,z,t,c):
 front=max(0,-cos(t))
 def bell(cx,cy,w,h):
  return exp(-((abs(x)-cx)/w)**2-((y-cy)/h)**2)
 z-=front*(.023*bell(0,.136,.011,.026)+.01*bell(0,.127,.014,.009)+.009*bell(.046,.133,.02,.019)-.008*bell(.033,.157,.02,.011)+.009*bell(0,.095,.032,.013))
 if src and front>.06:
  pic,scale,cx,cy,dist=src
  weight=min(1,(front-.06)*3.5)
  u=cx-x*dist/.033;vv=cy+(.157-y)*dist/.033*1.15
  tint=sample_color(pic,u,vv,scale)
  if not (tint[0]>.6 and tint[2]>.24 and tint[1]<.12) and min(tint)<.72:
   if role in [24,26] and y<.117:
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
 global key_part
 pivot('root','',0,0,0);pivot('body','root',0,0,0);pivot('chest','body',0,.973,0)
 pivot('neck','chest',0,.524,-.023);pivot('bag','chest',0,.459,.134)
 fem=id in (2,3,11,13) or role==27;sari=id in (2,3,13)
 gold='d2a453';edge='a46259' if id==2 else gold
 b='neck'
 ring(b,skin,[(-.05,.067,.065),(.047,.063,.062),(.104,.053,.055)])
 prof=[(.049,.021,.03,-.058),(.057,.041,.054,-.047),(.079,.058,.064,-.034),(.109,.069,.077,-.025),(.137,.076,.088,-.019),(.16,.077,.095,-.016),(.195,.078,.096,-.015),(.235,.074,.085,-.012),(.268,.051,.048,-.006),(.28,.009,.008,0)]
 profile=[(y,*[np.interp(y,[p[0] for p in prof],[p[k] for p in prof]) for k in (1,2)],0,np.interp(y,[p[0] for p in prof],[p[3] for p in prof])) for y in np.linspace(.049,.28,92 if hero else (44 if src else 17))]
 ring(b,skin,profile,148 if hero else (72 if src else 28),0,face)
 ring(b,hair,[(.09,.059,.056,0,.026),(.153,.079,.066,0,.014),(.196,.081,.09,0,-.006),(.222,.086,.106,0,-.016),(.258,.077,.088,0,-.012),(.287,.042,.056),(.293,.008,.019)],24,.003)
 if fem:
  oval(b,hair,0,.107,.083,.079,.08,.065,16)
  if id!=2:oval(b,'a32020',0,.18,-.112,.004,.005,.003)
 if not src:oval(b,'723834',0,.094,-.108,.026,.004,.004)
 for s in [-1,1]:
  oval(b,skin,.076*s,.139,-.003,.012,.026,.016)
  if fem:oval(b,gold,.081*s,.104,-.007,.01,.019,.011)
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
  ring(b,shirt,[(y,.164+.029*sin((y-.28)*13)+.012*cos(y*14),.125+.013*cos(15*y)) for y in np.linspace(-.034,.415,34)]+[(.45,.188,.116),(.488,.15,.094),(.502,.102,.084),(.525,.08,.078)],58,.003,stitched)
  if not sari:ring(b,shirt,[(.48,.106,.104),(.531,.079,.078)],22,.002)
  if not sari and role not in [24,25,26]:
   for j in range(7):oval(b,gold if id==1 else 'd2bea5',0,.073*j+.024,-.135-.009*sin(1.5*j),.009,.009,.007,6)
 if role>=23:uniform(b)
 if role in [3,22,2]:
  for j in range(23):
   u=(j-11)/11
   oval(b,('dbac64' if role==3 else '382c21'),.09*u,.386+.093*u*u,-.145+.034*u*u,.004,.005,.005,6)
  oval(b,gold,0,.38,-.15,.013,.017,.006)
 if role==6:
  for sign in [-1,1]:
   ring(b,'8f4a39',[(u,.022,.017,sign*(.096+.023*sin(7*u)),-.129+.066*max(0,u-.39)*5) for u in np.linspace(.111,.497,28)],14,.005)
 if id==1:
  ring(b,gold,[(.507,.095,.085),(.535,.092,.084)])
  for j in range(4):oval(b,gold,-.115+.021*j,.394,-.134,.012,.021,.009)
 if id in (9,10,11) and role<23:
  if id==9:ring(b,'334b4e',[(-.29,.198,.155,0,-.016),(.117,.185,.126,0,-.018),(.411,.126,.05,0,-.117)],20,.005)
  else:oval(b,'b98747',-.089,.34,-.123,.041,.028,.01)
 if sari:
  # Pleated pallu crossing the torso and flowing over one shoulder.
  for dx in ([0,.082,-.082] if role not in cuts else []):
   ring(b,pants if not dx else edge,[(u,.104 if not dx else .013,.032,.103-u*.49+dx,-.12-.025*sin(u*6)) for u in np.linspace(.01,.524,19)],14,.003)
  ring(b,pants,[(-.69,.101,.039,-.24,.124),(-.12,.094,.06,-.218,.132),(.24,.085,.067,-.173,.122),(.513,.069,.1,-.119,.038)],22,.012)
  ring(b,edge,[(-.69,.107,.048,-.24,.124),(-.639,.105,.046,-.235,.124)],22,.008)
 if sari or (id in [1,5,6,8,11] and role!=26):
  pivot('hem','body',0,1.,0)
  key_part='hem'
  length=.91 if sari else (.54 if id==1 or role==25 else .37)
  r=.167 if sari else .175
  drape=pants if sari else shirt
  ring('hem',drape,[(y,r+.065*(-y)+.013*cos(7*y),.139-.071*y) for y in np.linspace(-length,.06,91)],110,.01 if sari else .005,stitched)
  if sari or id==1:ring('hem',edge,[(-length,r+.05*length,.166+.068*length),(-length+.045,r+.048*length,.159+.068*length)],46,.009)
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
  pivot(arm,'chest',.18*s,.449,0);pivot(elbow,arm,.061*s,-.301,0);pivot(wrist,elbow,.006*s,-.231,0)
  pivot(leg,'body',.081*s,.939,0);pivot(knee,leg,.037*s,-.415,0);pivot(ankle,knee,.026*s,-.415,0)
  ring(arm,skin if (sari or id in [6,9,10,12]) else shirt,[(-.33,.043,.043,.061*s),(-.254,.047,.052,.052*s),(-.1,.054,.062,.034*s)])
  short=sari or id in [6,9,10,12]
  key_part='arm'
  if hero:
   ring(arm,shirt,[(-.334,.026,.028,s*.061)]+[(y,.065+.006*cos(y*29),.074+.007*cos(y*17),min(.058,max(.008,-y*.225))*s) for y in np.linspace(-.302,-.047,49)]+[(.003,.064,.071),(.03,.051,.059,-.009*s),(.051,.025,.035,-.023*s)],38,.003,sleeve)
  else:ring(arm,shirt,[(y,.065+.007*sin(-y*10),.074+.006*sin(-y*10),min(.061,max(0,-y*.266))*s) for y in np.linspace(-.155 if short else -.316,.014,18)]+[(.05,.032,.034,-.021*s)],20,.004)
  ring(elbow,skin if short or id==4 else shirt,[(-.255,.025,.03,.007*s),(-.152,.035,.041,.006*s),(-.067,.046,.048),(.012,.039,.04)])
  if not short:
   key_part='elbow'
   if hero:
    ring(elbow,shirt,[(y,.062+.094*y,.067+.102*y,.006*s) for y in np.linspace(-.209,.012,52)]+[(.042,.031,.036)],38,.003,sleeve)
    ring(elbow,'514637',[(-.234,.039,.04),(-.228,.043,.043),(-.202,.047,.047),(-.197,.043,.044)],32,.002)
   else:ring(elbow,shirt,[(y,.055+.033*y,.061+.049*y,.006*s) for y in np.linspace(-.125 if id==4 else -.229,.026,22)],20,.005)
   if id==1:ring(elbow,gold,[(-.23,.052,.056),(-.2,.05,.055)])
  if sari or id==1:ring(elbow,gold,[(-.228,.034,.036),(-.203,.035,.037)])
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
  include(wrist,13+6*i,dye(skin)/dye('b47a59'))
  ring(leg,pants,[(-.453,.063,.07,.037*s),(-.323,.074,.077,.032*s),(-.168,.085,.088,.022*s),(-.057,.09,.102,.009*s),(.052,.074,.077)],14,.004)
  ring(knee,skin if id in (6,8) and role!=26 else pants,[(-.45,.034,.039,.026*s),(-.22,.052,.062,.015*s),(-.034,.053,.065),(.016,.051,.064)])
  if id not in [6,8] or role==26:
   oval(knee,pants,0,0,0,.065,.072,.074)
   ring(knee,pants,[(-.422,.055,.061,.026*s),(-.38,.061,.063,.025*s),(-.336,.055,.058,.022*s),(-.147,.067,.08,.013*s),(.039,.065,.073)],16,.005)
  elif id==8:ring(knee,pants,[(-.205,.072,.078,.015*s),(.035,.072,.083)],15,.005)
  oval(ankle,('dad7cf' if role in (24,25) else '242227') if role>=23 else (skin if id in [2,4,5,6,8] else '33231a'),0,-.061,-.046,.056,.048,.122)
  if id in [1,3,7,9,10,11,12,13] or role>=23:oval(ankle,'241d1b',0,-.096,-.048,.061,.015,.13)

import subprocess
from mathutils import Euler
track=subprocess.check_output(['ffmpeg','-v','error','-i',str(dest.parent/'Rehearsal.mp4'),'-map','0:s','-f','srt','-']).decode()
for line in track.splitlines():
 if line.startswith('['):
  k,j,val=json.loads(line)
  info['clips'].setdefault(k,[]).append(val)
assert len(info['clips'])==24 and all(len(t)==48 for t in info['clips'].values())
order=['body','chest','neck','bag','hem']+[s+str(i) for pair in [('arm','elbow','wrist'),('leg','knee','ankle')] for i in range(2) for s in pair]
info['order']=order
actions=[]
for role,(name,height,width,shirt,pants,skin,hair,src) in enumerate(cast):
 id=role if role<14 else [8,2,5,13,10,11,4,2,2,12,4,11,8,12][role-14]
 if role==6:src=('Wardrobe',1536,1112,141,16)
 if role==22:shirt='b5692d'
 if role in (5,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21):
  study={5:(634,106,17),7:(403,127,14.5),8:(634,106,17),9:(160,84,17),10:(634,106,17),11:(403,127,14.5),12:(634,106,17),13:(877,163,15)}
  src=('Wardrobe',1536,*study.get(id,(159,84,17)))
 random.seed(id)
 bones={};parts={};hero=id==0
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
 actor.rotation_euler.z=pi
 surface=dict(uv=[],details=[],pos=[],normal=[],rgb=[],idx=[],bones=[],weights=[])
 offset=0
 for key,(p,f,c) in parts.items():
  if not p:continue
  me=bpy.data.meshes.new(name.split()[0]+'.'+key)
  pts=(np.array(p,'f')+world[key])[:,[0,2,1]]*[1,-1,1]
  me.from_pydata(pts.tolist(),[],np.array(f).tolist());me.update()
  me.polygons.foreach_set('use_smooth',np.ones(len(f),dtype=bool))
  attr=me.color_attributes.new(name='Dye',type='FLOAT_COLOR',domain='POINT')
  attr.data.foreach_set('color',np.array(np.c_[c,np.ones(len(c))],'f').ravel())
  uv,detail=draper.project(role,key,p,src)
  me.uv_layers.new(name='Tailored').data.foreach_set('uv',np.array(uv[np.array(f).flatten()],'f').ravel())
  me.attributes.new(name='Fabric',domain='POINT',type='FLOAT').data.foreach_set('value',np.array(detail[:,0],'f'))
  me.materials.append(mat)
  ob=bpy.data.objects.new(me.name,me);scene.collection.objects.link(ob);ob.parent=actor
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
  for k,vec in dict(uv=uv,details=detail,pos=read('co'),normal=read('normal'),rgb=rgb.reshape(-1,4)[:,:3],idx=np.array(f)+offset,bones=indices,weights=weights).items():surface[k].append(vec)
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
 actor.animation_data.action=actions[[1,1,1,2,13,7,12,2,6,20,19,21,11,22][id]]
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
