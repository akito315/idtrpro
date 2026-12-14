"""Vehicle workshop and streetscape kit. All dimensions in metres, -Z points forward."""
import bpy,sys,json,math,shutil,random
from mathutils import Vector,Quaternion
from pathlib import Path
import numpy as np
from math import sin,cos,pi,sqrt
src,dst,blend=map(Path,sys.argv[sys.argv.index('--')+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
dst.mkdir(parents=True,exist_ok=True)
for path in src.iterdir():
    if path.is_file():shutil.copyfile(path,dst/path.name)
catalog=json.loads((dst/'mesh.json').read_text())
stream=(dst/'mesh.bin').open('ab')
sections=catalog['sections']
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
mat=bpy.data.materials.new('Factory paint')
mat.use_nodes=True
node=mat.node_tree.nodes.new('ShaderNodeVertexColor')
node.layer_name='Finish'
mat.node_tree.links.new(node.outputs['Color'],mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
black='191b20';steel='a2a5a6';dark='30343a';tan='8e6950';gold='ffb715';red='b81b19';light='f3edcf';ivory='d9d7c9';blue='134d62'
def start(name):
    global kind,groups,sockets
    kind=name;groups={};sockets={}
    part('chassis')
def part(key,pivot=(0,0,0),surface='paint'):
    global verts,faces,colors,offset
    if key not in groups:groups[key]=([],[],[],np.array(pivot),surface)
    verts,faces,colors,offset,_=groups[key]
def geo(col,points,polys):
    i=len(verts)
    verts.extend(points)
    colors.extend([col]*len(points))
    faces.extend(tuple(i+n for n in f) for f in polys)
def shell(col,rings,capped=True):
    n=len(rings[0]);end=n*(len(rings)-1);f=[]
    for j in range(0,end,n):
        for k in range(n):
            a=j+k;b=j+(k+1)%n
            f.extend([(a,b,a+n),(b,b+n,a+n)])
    if capped:
        for k in range(1,n-1):f.extend([(0,k+1,k),(end,end+k,end+k+1)])
    geo(col,[p for r in rings for p in r],f)
def form(col,rows,ex=.34,n=24):
    def curve(x):return math.copysign(abs(x)**ex,x)
    angles=[(curve(sin(i*2*pi/n)),curve(cos(i*2*pi/n))) for i in range(n)]
    shell(col,[[(x+a*w,y,z+b*d) for a,b in angles] for y,w,d,x,z in [(*r,0,0)[:5] for r in rows]])
def cushion(col,x,y,z,w,h,d):
    form(col,[(y+h*k,w*r,d*r,x,z) for k,r in [(-.5,.382),(-.38,.486),(0,.506),(.38,.486),(.5,.38)]],.31,16)
def box(col,x,y,z,w,h,d):
    p=[(x+a*w*.5,y+b*h*.5,z+c*d*.5) for b in [-1,1] for a,c in [(-1,1),(1,1),(1,-1),(-1,-1)]]
    for face in [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:
        geo(col,[p[j] for j in face],[(0,1,2),(0,2,3)])
def rod(col,a,b,r,n=10):
    d=Vector(b)-Vector(a)
    rot=Vector((0,1,0)).rotation_difference(d)
    ring=[rot@Vector((r*sin(2*pi*j/n),0,r*cos(2*pi*j/n))) for j in range(n)]
    shell(col,[[tuple(Vector(p)+q) for q in ring] for p in [a,b]])
def torus(col,center,normal,r,t,n=32,m=8):
    rot=Vector((1,0,0)).rotation_difference(Vector(normal))
    rings=[]
    for i in range(n+1):
        a=2*pi*i/n;ring=[]
        for j in range(m):
            b=-j*2*pi/m;d=r+t*cos(b)
            ring.append(tuple(Vector(center)+rot@Vector((t*sin(b),d*cos(a),d*sin(a)))))
        rings.append(ring)
    shell(col,rings,False)
def finish(place):
    sec=sections[kind]=[]
    parent=bpy.data.objects.new(kind,None);scene.collection.objects.link(parent)
    parent.location=(place%4*6,place//4*14,0)
    for key,(x,y,z) in sockets.items():
        pin=bpy.data.objects.new(kind+'.'+key,None);scene.collection.objects.link(pin)
        pin.parent=parent;pin.location=(x,-z,y);pin.empty_display_size=.044
        m=np.eye(4);m[3,:3]=[x,y,z]
        sec.append(dict(id=-1,parent=-1,name=key,m=m.ravel().tolist(),override=''))
    for key,(pts,idx,col,org,surf) in groups.items():
        if not pts:continue
        me=bpy.data.meshes.new(kind+'.'+key)
        p=(np.array(pts)-org)[:,[0,2,1]]*[1,-1,1]
        me.from_pydata(p.tolist(),[],idx);me.update()
        me.polygons.foreach_set('use_smooth',np.ones(len(idx),dtype=bool))
        attr=me.color_attributes.new(name='Finish',type='FLOAT_COLOR',domain='POINT')
        rgb=(np.frombuffer(bytes.fromhex(''.join(col)),dtype=np.uint8).reshape(-1,3)/255.)**2.2
        attr.data.foreach_set('color',np.asarray(np.c_[rgb,np.ones(len(col))],'f').ravel())
        ob=bpy.data.objects.new(kind+'.'+key,me)
        scene.collection.objects.link(ob);ob.parent=parent;ob.location=(org[0],-org[2],org[1])
        me.materials.append(mat)
        item={'start':stream.tell(),'type':surf,'attrs':{}}
        position=np.eye(4);position[3,:3]=org
        sec.append(dict(id=len(catalog['meshes']),parent=-1,name=key,m=position.ravel().tolist(),override=''))
        catalog['meshes'].append(item)
        def read(k):
            values=np.empty(len(pts)*3,'f')
            me.vertices.foreach_get(k,values)
            return values.reshape(-1,3)[:,[0,2,1]]*[1,1,-1]
        uv=np.array(pts)[:,[0,1]]+[.5,1.]
        if kind=='surface':uv=np.array(pts)[:,[0,2]]+[.5,.5]
        data_fields=dict(pos=read('co'),normal=read('normal'),rgb=rgb,uv=uv,idx=idx)
        if (key in ('chassis','bumper','lamps','glass','doorL','doorR','rearL','rearR') and kind in ('taxi','police','truck','auto','cycle','bike')):
            ob.shape_key_add(name='Basis')
            x,y,z=np.asarray(pts).T
            half,length={'taxi':(.89,2.14),'police':(.89,2.14),'truck':(1.09,2.81),'auto':(.75,1.35),'cycle':(.66,1.31),'bike':(.39,1.04)}[kind]
            for zone in ('','Rear','Side'):
              for side,label in [(-1,'Left'),(1,'Right')]:
                keyname=zone+label
                sign=-1 if zone=='Rear' else 1
                flank=np.clip(side*x/half*.92+.513,0,1)
                crush=np.clip((-sign*z/length-.29)*1.53,0,1)**1.37
                ripple=np.sin(19*y+7*x-4*z)
                if zone=='Side':
                    w=flank*np.clip((side*x/half-.16)*1.29,0,1)*np.clip((1-abs(z)/length)*2.5,0,1)
                    delta=np.stack([side*(-.189+.037*ripple),.048*np.sin(7*z),.029*ripple],axis=1)*w[:,None]
                else:
                    delta=np.stack([-.106*side+.024*ripple,.075*np.cos(14*z+x),sign*(.31+.043*ripple)],axis=1)*(flank*crush)[:,None]
                bent=ob.shape_key_add(name=keyname,from_mix=False)
                bent.data.foreach_set('co',np.asarray(p+delta[:,[0,2,1]]*[1,-1,1],'f').ravel())
                data_fields[keyname]=delta
        for k,v in data_fields.items():
            data=np.array(v,'<i4' if k=='idx' else '<f4')
            item['attrs'][k]=data.size;stream.write(data.tobytes())
def wheel(x,z,r,tyre,j,spokes=7):
    part('wheel'+str(j),(x,r,z),'trim')
    torus(black,(x,r,z),(1,0,0),r-tyre,tyre,40,12)
    rim=r-1.84*tyre
    rod(dark,(x-tyre*.58,r,z),(x+tyre*.58,r,z),rim*.53,20)
    for s in [-1,1]:
        xx=x+s*tyre*.72
        torus('787d83',(xx,r,z),(1,0,0),rim,.013)
        torus(dark,(xx,r,z),(1,0,0),r-tyre*.44,.006)
        for k in range(spokes):
            a=k*2*pi/spokes
            rod(steel,(xx,r,z),(xx,r+rim*sin(a),z+rim*cos(a)),.019 if spokes<10 else .006,6)
        rod(steel,(x,r,z),(xx+s*.016,r,z),rim*.26,12)
    part('chassis')
    if kind!='coach':
        part('strut'+str(j),(x*.84,r+.33,z),'metal')
    rod(dark,(x,r,z),(x*.72,r+.33,z+.08),.028)
    for k in range(5):torus('6a6964',(x*.84,r+.07+.034*k,z),(0,1,0),.042,.009,12,5)
    part('chassis')
    if kind in ('auto','bike','taxi','truck','police','cycle'):
        # Folded lip and rolled outer fender, with different overhang per axle.
        angles=np.linspace(-1.29,1.27,17)
        for k in range(1,len(angles)):
            def lip(a):return (x,r+(r+.089)*cos(a),z+(r+.089)*sin(a))
            tint=blue if kind=='truck' else ('e1ded6' if kind=='police' else ('782320' if kind=='bike' else dark))
            rod(tint,lip(angles[k-1]),lip(angles[k]),tyre*.79,7)
def seat(x,y,z,w=.51):
    cushion('383633',x,y-.06,z,w,.16,.45)
    cushion('4d4843',x,y+.25,z+.22,w,.56,.132)
    cushion('262324',x,y+.61,z+.239,w*.66,.188,.126)
    for s in [-1,1]:rod(tan,(x+s*w*.41,y+.02,z+.129),(x+s*w*.41,y+.46,z+.144),.009)
def helm(x,y,z):
    rod(dark,(x,y-.25,z-.22),(x,y,z),.039)
    for i in [-1,1]:
        box(black,x+i*.093,y-.461,z-.081,.089,.031,.14)
    part('steering',(x,y,z))
    for s in [-1,1]:
        rod(steel,(x,y,z),(x+s*.159,y,z),.018)
    rod(black,(x,y,z),(x,y-.151,z+.056),.022)
    torus('292628',(x,y,z),(0,.37,1),.172,.018)
    cushion(dark,x,y,z,.162,.115,.069)
    part('chassis')
    for i in [-1,0,1]:
        rod(steel,(x+i*.114,y+.033,z-.261),(x+i*.114,y+.033,z-.229),.053)
        rod(black,(x+i*.114,y+.033,z-.224),(x+i*.114,y+.033,z-.217),.047)
        rod(red,(x+i*.114,y+.033,z-.214),(x+i*.114+.022,y+.058,z-.214),.004)
def mirror(x,y,z):
    s=1 if x>0 else -1
    rod(black,(x-s*.14,y-.073,z),(x,y,z),.018)
    cushion(dark,x,y,z,.206,.146,.109)
    cushion('98b5bd',x,y,z+.045,.174,.109,.021)
def bumper(w,y,z):
    part('bumper',(0,y,z))
    cushion('4a5055',0,y,z,2*w,.147,.181)
    box(gold,0,y,z-.1,.4,.13,.016)
    for i in range(8):box(black,i*.042-.15,y,z-.11,.015,.072,.004)
    part('chassis')
def glass(points):
    geo('9eafbe',points,[(0,1,2),(0,2,3)])
def van(truck=False,police=False):
    w=.96 if truck else .865
    r=.46 if truck else .314
    z=-2.8 if truck else -2.08
    c='197374' if truck else ('e5e6df' if police else '25252a')
    roof='cf5731' if truck else ('eeebe4' if police else gold)
    mid=1.42 if truck else .964
    top=2.49 if truck else 1.61
    y=.919 if truck else .548
    front=-1.39 if truck else -.22
    rear=-.73 if truck else 1.32
    nose=z+.15 if truck else -1.16
    wind=nose+(.16 if truck else .62)
    for j,x in enumerate([-1,1]):
        wheel(x*(w-.084),-1.89 if truck else -1.31,r,.112 if truck else .092,j)
        wheel(x*(w-.084),1.72 if truck else 1.28,r,.112 if truck else .092,j+2)
    box(black,0,r+.021,0,1.39,.18,-z*1.78)
    box(dark,0,y-.165,front,w*2,.081,1.63 if truck else 2.72)
    form(c,[(r*.92,w*.82,.39,0,z+.49),(mid*.78,w,.487,0,z+.52),(mid-.084,w*.93,(nose-z)*.5+.095,0,(z+nose)*.5+.056)],.26)
    if not truck:
        form(c,[(.34,.78,.417,0,1.56),(.81,.874,.507,0,1.56),(1.01,.802,.417,0,1.6)],.31)
        seat(0,y+.05,.81,1.34)
    else:
        box(c,0,1.54,rear,1.92,1.81,.124)
        box(tan,0,.832,1.05,2.14,.194,3.42)
        for i in range(10):
            for s in [-1,1]:
                box(['994027','883b23','a75329'][i%3],s*1.037,1.+i*.141,1.03,.089,.131,3.42)
            box(blue if i%3 else gold,0,1.+i*.141,2.74,2.11,.126,.103)
        for s in [-1,1]:
            for j in range(7):box('2c7372',s*1.102,1.615,.538*j-.58,.11,1.62,.069)
            for j in range(12):
                rod(gold,(s*1.092,1.4,j*.26-.48),(s*1.092,1.72,j*.26-.35),.026)
                rod(ivory,(s*1.092,1.72,j*.26-.35),(s*1.092,1.4,j*.26-.22),.026)
    cushion(roof,0,top,(wind+rear)*.5,w*1.94,.176,rear-wind+.3)
    for sign in [-1,1]:
        x=sign*w
        seat(sign*.39,y,front)
        rod(c,(x,mid-.11,nose),(x*.85,top,wind),.057)
        rod(c,(x,mid,rear+.064),(x*.84,top,rear-.02),.098)
        box(c,x*.97,y-.11,(nose+rear)*.5,.156,.147,rear-nose)
        split=rear if truck else .259
        box(c,x*.96,(top+mid)*.5,split,.081,top-mid,.106)
        cushion(red,x*.78,mid-.17,-z-.085,.291,.165,.098)
        part('doorR' if sign>0 else 'doorL',(x,mid,nose+.025))
        cushion(c,x,(mid+y-.14)*.5,(nose+split)*.5,.109,mid-y+.17,split-nose+.07)
        box(steel,x+sign*.058,mid-.09,split-.154,.036,.04,.154)
        box(roof,x+sign*.057,mid-.202,(nose+split)*.5,.02,.064,split-nose)
        mirror(x+sign*.11,mid+.109,nose+.15)
        if not truck:
            part('rearR' if sign>0 else 'rearL',(x,mid,split))
            box(steel,x+sign*.06,mid-.09,rear-.19,.032,.041,.146)
            cushion(c,x,.69,(split+rear)*.5,.106,.579,rear-split)
            box(roof,x+sign*.057,mid-.202,(split+rear)*.5,.02,.064,rear-split)
        part('lamps',(0,mid-.22,z))
        cushion(light,x*.747,mid-.193,z+.03,.294,.14,.15)
        cushion('eb9328',x*.913,mid-.28,z+.106,.069,.074,.111)
        part('chassis')
    part('glass',surface='glass')
    glass([(-w,mid-.09,nose),(w,mid-.09,nose),(w*.85,top,wind),(-w*.85,top,wind)])
    if not truck:glass([(-.78,.98,1.66),(.78,.98,1.66),(.72,top,1.32),(-.72,top,1.32)])
    part('chassis')
    bumper(w,r+.02,z)
    box(dark,0,mid-.215,z,.936,.286,.087)
    for j in range(6):box(steel,0,mid-.317+j*.042,z-.05,.904,.014,.022)
    cushion(black,0,mid-.106,front-.589,1.56,.195,.41)
    helm(.39,y+.351,front-.347)
    for sign in [-1,1]:
        rod(black,(sign*w*.49,mid-.04,nose-.021),(sign*w*.49+.24,mid+.13,nose-.03+(wind-nose)*.23),.011)
        rod(black,(sign*w*.49+.034,mid+.13,nose-.03+(wind-nose)*.23),(sign*w*.49+.381,mid+.13,nose-.03+(wind-nose)*.23),.017)
        for k in range(5):box(dark,sign*.55,mid-.12+k*.012,front-.37,.178,.007,.037)
        box(tan,sign*.391,y-.04,front-.294,.44,.019,.59)
        rod(black,(sign*.65,y+.047,front+.145),(sign*.59,top-.124,front+.13),.019)
        part('stop'+str(int(sign>0)),(sign*w*.78,mid-.17,-z-.085))
        cushion('de3024',sign*w*.78,mid-.17,-z-.024,.287,.102,.021)
        part('chassis')
    rod(black,(0,y-.14,front-.128),(0,y+.21,front-.216),.017)
    cushion('453029',0,y+.221,front-.216,.077,.069,.071)
    if not truck:
        cushion(black,0,top+.109,0,.77,.112,.27)
        if police:
            for s in [-1,1]:cushion(red if s==1 else '215eb4',s*.2,top+.173,0,.38,.128,.201)
        else:cushion(gold,0,top+.18,0,.46,.129,.18)
    else:
        for i in range(13):
            x=(i-6)*.136
            cushion(gold if i%2 else ivory,x,top-.08,-2.71,.124,.111,.09)
            rod('971f26',(x,top,-2.72),(x,top-.17-.047*cos(i),-2.72),.022)
def trike(pedal=False):
    w=.603 if pedal else .731
    wheel(0,-.987,.335 if pedal else .249,.032 if pedal else .083,0,18 if pedal else 6)
    for s in [-1,1]:
        wheel(s*w*.877,.84,.335 if pedal else .249,.037 if pedal else .079,1 if s<0 else 2,18 if pedal else 6)
        rod(steel,(s*.06,.24,-.987),(s*.06,1.059,-.719),.025)
        part('handle',(0,1.06,-.719))
        rod(steel,(s*.039,1.06,-.72),(s*.324,1.06,-.6),.024)
        rod(black,(s*.232,1.056,-.639),(s*.343,1.06,-.594),.031)
        part('chassis')
        rod(black,(s*w,.48,.291),(s*w,1.812,.291),.031)
        rod(black,(s*w,.61,1.19),(s*w,1.777,1.177),.034)
        rod(steel,(s*w,.91,.259),(s*w,.91,1.17),.029)
        rod(steel,(s*w,.73,.31),(s*w,.73,1.156),.018)
        cushion(red,s*.5,.534,1.286,.139,.181,.089)
    seat(0,.705,.805,1.16)
    cushion(black,0,.635,.745,2*w,.381,1.097)
    if pedal:
        for s in [-1,1]:
            for a,b in [((0,.265,-.22),(0,.93,-.132)),((0,.255,-.208),(0,.932,-.757)),((0,.243,-.219),(s*.52,.326,.89)),((0,.84,-.72),(0,.871,-.143))]:rod('226a5d',a,b,.026)
            part('crank',(0,.29,-.26))
            rod(steel,(s*.113,.29,-.26),(s*.113,.29+s*.106,-.26),.014)
            rod(steel,(0,.29,-.26),(s*.118,.29,-.26),.02)
            part('pedal'+str(int(s>0)),(s*.18,.29+s*.106,-.26))
            box(dark,s*.18,.29+s*.106,-.26,.125,.033,.106)
            for k in [-1,1]:box(gold,s*.18,.291+s*.106,-.26+k*.053,.085,.013,.009)
            part('chassis')
        torus(steel,(0,.28,-.219),(1,0,0),.119,.017)
        cushion(tan,0,.93,-.156,.26,.084,.377)
        cushion('992a32',0,1.81,.693,1.396,.168,1.38)
        return
    form(black,[(.284,.491,1.012),(.436,.721,1.304),(.52,.724,1.33)],.28)
    form(black,[(.471,.56,.27,0,-1.004),(.745,.684,.208,0,-1.063),(.995,.706,.166,0,-1.054)],.36)
    cushion(gold,0,.991,-1.071,1.419,.116,.35)
    cushion('272526',0,.716,-.215,.654,.152,.481)
    cushion(black,0,1.,.026,.615,.423,.091)
    cushion(gold,0,1.813,.052,1.58,.264,2.626)
    box(black,0,.89,1.21,1.428,.639,.128)
    box(gold,0,1.156,1.281,1.385,.12,.039)
    for s in [-1,1]:
        rod(gold,(s*.617,.958,-1.124),(s*.683,1.817,-.94),.052)
        mirror(s*.767,1.297,-1.058)
        box(gold,s*.195,.492,-.746,.128,.027,.146)
        box(black,s*.68,1.452,1.179,.125,.557,.136)
        cushion('ffab34',s*.547,.892,-1.215,.14,.063,.095)
    bumper(.602,.368,-1.309)
    part('lamps',(0,.741,-1.28))
    rod(steel,(0,.742,-1.211),(0,.742,-1.318),.149,24)
    rod(light,(0,.742,-1.32),(0,.742,-1.336),.118,24)
    part('glass',surface='glass')
    glass([(-.613,.991,-1.16),(.613,.991,-1.16),(.663,1.746,-.951),(-.663,1.746,-.951)])
    part('chassis')
    rod(black,(.079,1.06,-1.172),(.415,1.415,-1.089),.011)
def motor():
    for j,z in enumerate([-.798,.777]):wheel(0,z,.328,.071,j,18)
    for s in [-1,1]:
        rod(steel,(s*.093,.32,-.796),(s*.093,1.07,-.512),.032)
        rod(steel,(s*.21,.331,-.244),(s*.21,.332,.971),.055)
        part('handle',(0,1.084,-.515))
        rod(steel,(s*.067,1.084,-.515),(s*.401,1.059,-.423),.019)
        rod(black,(s*.258,1.068,-.455),(s*.41,1.059,-.423),.03)
        mirror(s*.413,1.242,-.461)
        part('chassis')
        rod(dark,(s*.12,.34,.721),(s*.12,.806,.392),.027)
        box(black,s*.208,.31,.038,.148,.052,.079)
    for j in range(10):box(steel if j%2 else dark,0,.361+.029*j,-.116,.378,.027,.371)
    form('712920',[(.55,.105,.247,0,-.241),(.746,.22,.296,0,-.212),(.891,.184,.267,0,-.259),(.942,.092,.181,0,-.283)],.81)
    cushion(tan,0,.757,.375,.427,.187,.783)
    cushion(red,0,.738,.84,.197,.094,.119)
    part('lamps',(0,.915,-.771))
    rod(steel,(0,.929,-.559),(0,.929,-.785),.124,24)
    rod(light,(0,.929,-.781),(0,.929,-.797),.109,24)
def coach():
    box(dark,0,.734,0,3.42,.478,14.126)
    cushion(ivory,0,3.283,0,3.532,.37,14.349)
    for s in [-1,1]:
        x=s*1.67
        box('8f2955',x,1.328,0,.116,.78,14.1)
        box('e1b443',x,1.71,0,.132,.097,14.16)
        for i in range(13):
            z=i*1.089-6.534
            box(ivory,x,2.39,z,.119,1.363,.14)
            if i not in (2,6,10):
                for j in range(5):rod(steel,(x,1.85+j*.135,z),(x,1.85+j*.135,z+1.065),.013)
                box(ivory,x,2.927,z+.524,.108,.441,1.061)
                seat(s*1.291,1.443,z+.411,.57)
        for i,z in enumerate([-5.41,-4.52,4.54,5.47]):wheel(s*1.184,z,.38,.109,4*(s==1)+i)
        rod(steel,(s*1.792,1.033,-5.93),(s*1.792,1.033,5.93),.03)
        box(ivory,0,1.477,s*7.,3.277,1.01,.109)
        box('8f2955',0,2.955,s*7.,3.277,.457,.109)
        box(ivory,0,2.37,s*7.,.125,1.16,.11)
    # Cab roof, laminated windscreen, twin wipers and headcode surround.
    for s in [-1,1]:
        side=s*7.091
        part('cabglass',surface='glass')
        for t in [-1,1]:
            glass([(t*.086,1.965,side),(t*1.51,1.965,side),(t*1.51,2.772,side),(t*.086,2.772,side)])
        part('chassis')
        for t in [-1,1]:
            rod(black,(t*1.38,1.96,side),(t*.554,2.37,side+s*.043),.014)
            rod(black,(t*.68,2.08,side+s*.055),(t*.398,2.596,side+s*.055),.022)
            rod('332934',(t*1.28,1.579,side),(t*1.28,1.579,side+s*.12),.152,16)
            rod(ivory,(t*1.28,1.579,side+s*.117),(t*1.28,1.579,side+s*.126),.113,16)
        for i in range(6):box('4a4341',0,1.22+i*.08,side,.931,.026,.083)
        box('272826',0,2.9,side,1.606,.264,.094)
    seat(.662,1.533,-6.12)
    helm(.662,1.897,-6.569)
    for i in range(6):box(steel,0,3.476,-5+2*i,1.027,.081,.822)
def watercraft(jet):
    if jet:
        form('164771',[(-.288,.288,1.072),(.119,.674,1.64),(.314,.719,1.713)],.584)
        form('d9e3df',[(.276,.709,1.71),(.433,.621,1.644),(.736,.373,.499,0,-.73)],.628)
        cushion('212a39',0,.624,.39,.637,.28,1.547)
        rod(black,(0,.578,-.57),(0,.983,-.401),.076)
        part('handle',(0,.991,-.396))
        rod(black,(-.428,.991,-.396),(.428,.991,-.396),.034)
        for sign in [-1,1]:
            rod('28303c',(sign*.221,.991,-.396),(sign*.394,.991,-.396),.043)
            rod(steel,(sign*.181,.993,-.409),(sign*.389,.971,-.482),.009)
        part('chassis')
        for sign in [-1,1]:
            rod('c6b596',(sign*.59,.42,.176),(sign*.483,.397,1.388),.022)
            rod('d34c35',(sign*.591,.341,.186),(sign*.496,.336,1.397),.017)
        cushion('445466',0,.694,-.719,.293,.117,.341)
        for s in [-1,1]:box(black,s*.422,.426,.41,.185,.046,1.625)
    else:
        form(tan,[(-.296,.391,1.64),(.054,.719,2.431)],.88)
        for s in [-1,1]:
            for j in range(12):
                j+=12*int(s>0)
                a=2*pi*j/24;b=a+2*pi/24
                for k in range(6):
                    def point(t):return ((.71+k*.019)*sin(t),.068+k*.061+.195*cos(t)**6,(2.39+.053*k)*cos(t))
                    rod([tan,blue,blue,blue,ivory,tan][k],point(a),point(b),.047,8)
            part('oar'+str(int(s>0)),(s*.663,.42,.329),'teak')
            rod('8a593b',(s*.382,.667,1.076),(s*1.085,.052,-.793),.034)
            form('97643d',[(-.071,.098,.164,s*1.127,-1.06),(.041,.092,.171,s*1.091,-.855),(.107,.032,.061,s*1.058,-.744)],.72)
            part('chassis')
            rod(steel,(s*.673,.358,.326),(s*.673,.486,.326),.048)
        for k in [-1.,.11,1.198]:box('996338',0,.414,k,1.382,.084,.3)
def sheet(vertical):
    steps=17 if vertical else 1
    for j in range(steps):
        for i in range(steps):
            pts=[]
            for u,v in [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]:
                x=u/steps-.5;y=v/steps
                pts.append((x,y-1.,.014*sin(29*x)) if vertical else (x,0,.5-y))
            geo('ffffff',pts,[(0,1,2),(0,2,3)])
def coachwork(model):
    part('chassis')
    if model in ('taxi','truck','police'):
        truck=model=='truck'
        police=model=='police'
        paint='197374' if truck else ('e2e4df' if police else '2a2929')
        # Rolled arches over actual axle centres, with inset rubber liners.
        for sign in [-1,1]:
            for axle in ([-1.89,1.72] if truck else [-1.31,1.28]):
                r=.46 if truck else .314
                w=.988 if truck else .889
                arc=[]
                for a in np.linspace(-.16,pi+.16,21):
                    arc.append([(sign*(w+x),r+(r+inset)*sin(a),axle+(r+inset)*cos(a)) for x,inset in [(-.12,.029),(.005,.029),(.018,.049),(.008,.076),(-.113,.119)]])
                shell(paint,arc,False)
                for one,two in zip(arc,arc[1:]):rod(dark,one[1],two[1],.012,5)
            if truck:
                for layer,(y,col) in enumerate([(1.53,'ce5531'),(1.647,'f4bf4e'),(1.74,'1f6f84')]):
                    for k in range(9):
                        z=-.11+.316*k
                        rod(col,(sign*1.026,y,z),(sign*1.026,y+.16*(-1)**k,z+.159),.017,6)
                        rod(col,(sign*1.026,y+.16*(-1)**k,z+.159),(sign*1.026,y,z+.316),.017,6)
                rod(steel,(sign*.829,1.64,-.135),(sign*.844,2.932,-.135),.058)
                rod(black,(sign*.844,2.93,-.135),(sign*.844,3.014,-.027),.061)
            else:
                rod(steel,(sign*.871,.341,-.96),(sign*.871,.341,.921),.023)
                rod(steel,(sign*.749,1.604,-.54),(sign*.731,1.609,1.363),.014)
        if not truck:
            # Tapered boot lip, sculpted hood with raised flanks and chrome nose.
            form(paint,[(.915,.803,.426,0,-1.57),(.963,.75,.384,0,-1.54),(.991,.582,.302,0,-1.461)],.44,32)
            form(paint,[(.92,.81,.226,0,1.818),(1.028,.77,.218,0,1.821),(1.051,.689,.179,0,1.813)],.48)
            cushion(steel,0,.941,-1.975,.831,.036,.037)
            if police:
                rod(black,(-.66,1.58,.931),(-.68,2.072,1.204),.009)
            else:
                for z in [-.243,.308,.854]:
                    rod(steel,(-.672,1.683,z),(.672,1.683,z),.016)
                    for s in [-1,1]:rod(black,(s*.62,1.603,z),(s*.62,1.73,z),.014)
                for s in [-1,1]:rod(steel,(s*.62,1.73,-.25),(s*.62,1.73,.87),.016)
    if model in ('auto','cycle'):
        # The canopy is a rolled canvas over sprung metal bows, scalloped valance at the back.
        c='9a343c' if model=='cycle' else '282629'
        z0=.19 if model=='cycle' else -.92
        z1=1.286
        w=.689 if model=='cycle' else .756
        arch=[]
        for u in [0,.04,.29,.58,.91,.98,1]:
            line=[(t*w*(1-.048*(u-.5)**2),1.797+.164*(1-t**4)+.047*sin(pi*u),z0+u*(z1-z0)) for t in np.linspace(-1,1,17)]
            arch.append(line)
            for a,b in zip(line,line[1:]):rod(dark,a,b,.009,6)
        shell(c,[line+[(x,y-.018,z) for x,y,z in line[::-1]] for line in arch],False)
        for i in range(16):
            a,b=arch[-1][i:i+2]
            geo(gold if i%2 else c,[a,b,((a[0]+b[0])*.5,a[1]-.113,z1+.01)],[(0,1,2)])
        if model=='auto':
            for x in [-.53,-.464,-.39,.39,.464,.53]:
                rod(steel,(x,1.019,-1.105),(x-.056,1.064,-.968),.007)
            cushion('675846',-.513,.92,-.807,.191,.193,.17)
            box('c3c5a8',-.513,.945,-.714,.159,.056,.01)
    if model=='bike':
        for z in [-.798,.777]:
            arc=[]
            for a in np.linspace(.13 if z<0 else .88,2.927,18):
                arc.append([(x,.328+(.357+y)*sin(a),z+(.357+y)*cos(a)) for x,y in [(-.094,0),(-.071,.029),(0,.041),(.071,.029),(.094,0),(0,.022)]])
            shell('762c21',arc)
        part('kit')
        for s in [-1,1]:
            cushion('584234',s*.326,.606,.591,.26,.386,.517)
            cushion('372d29',s*.326,.77,.591,.266,.089,.529)
            for t in [-1,1]:
                box(black,s*.455,.58,.591+t*.151,.027,.301,.056)
                box(steel,s*.471,.617,.591+t*.151,.015,.047,.063)
    part('chassis')

for i,name in enumerate(['taxi','truck','auto','bike','cycle','police','coach','jet','boat','unit','pole','orb','cloth','surface','wave']):
    start(name)
    if name in ('taxi','truck','police'):van(name=='truck',name=='police')
    if name in ('auto','cycle'):trike(name=='cycle')
    if name=='bike':motor()
    if name=='coach':coach()
    if name in ('jet','boat'):watercraft(name=='jet')
    if name in ('taxi','truck','police','bike','auto','cycle'):
        coachwork(name)
    if name=='unit':box('ffffff',0,0,0,1,1,1)
    if name=='pole':rod('ffffff',(0,-.5,0),(0,.5,0),1,16)
    if name=='orb':form('ffffff',[(sin(k*pi/10),max(.005,cos(k*pi/10)),max(.005,cos(k*pi/10))) for k in range(-5,6)],1.,12)
    if name in ['cloth','surface']:sheet(name=='cloth')
    if name=='wave':torus('ffffff',(0,0,0),(0,1,0),.973,.027,40,7)
    mount={
        'taxi':(.39,.899,-.567,.162,.093,.438,-.648),'truck':(.39,1.27,-1.737,.162,.093,.809,-1.818),
        'auto':(0,1.06,-.61,.285,.195,.492,-.746),'bike':(0,1.06,-.44,.326,.208,.31,.038),
        'cycle':(0,1.06,-.61,.285,.18,.29,-.26),'jet':(0,.991,-.396,.301,.422,.426,.35),
        'coach':(.662,1.897,-6.569,.162,.093,1.436,-6.65),'boat':(0,.42,.329,.6,.27,.14,-.34)}
    if name=='police':mount[name]=mount['taxi']
    if name in mount:
        x,y,z,w,dx,py,pz=mount[name]
        for j,s in enumerate([-1,1]):
            sockets['grip'+str(j)]=(x+s*w,y,z)
            sockets['foot'+str(j)]=(x+s*dx,py,pz)
    finish(i)
# Inset glazing, split fins, lattice balconies, corbelled arches and swept canopies.
def address(i):
    stone=['dfcfb0','c5b8ac','babec2','bba082','999792','caaa88','ceb186','aeb9b5'][i]
    bronze=['886039','5c4336','454547','675644'][i%4]
    w=5.
    box(bronze,0,3.46,.535,10.1,.25,1.174)
    box(stone,0,3.58,.524,10.36,.139,1.291)
    for s in [-1,1]:
        box(bronze,s*.79,1.73,.181,.072,3.31,.119)
        rod(steel,(s*.124,1.013,.227),(s*.124,1.708,.227),.023)
        for j in range(4):
            x=s*(1.14+j*1.08)
            box(bronze,x,1.73,.164,.051,3.27,.104)
            box(light,x,3.321,.715,.492,.03,.072)
        for k in range(4):box(stone,s*3.27,.074+.116*k,.41-.092*k,2.88,.117,.81-.184*k)
    part('lobby',surface='window')
    box(['40626d','334550','48757b','525652'][i%4],0,1.695,.071,9.94,3.351,.092)
    part('detail',surface='marble')
    if i in (0,4):
        for k in range(5):
            x=-4.64+2.32*k
            rod(stone,(x,0,.94),(x,2.31,.94),.134,14)
            for y in [.12,2.31]:rod(bronze,(x,y-.091,.94),(x,y+.091,.94),.19,12)
            if k==4:break
            for j in range(18):
                def arc(t):return (x+1.16-1.16*cos(t),2.233+.909*sin(t)+.042*sin(t*11)*i*.25,.94)
                rod(stone,arc(j*pi/18),arc((j+1)*pi/18),.125,8)
    elif i in (1,6):
        for floor in range(2):
            y=3.71+floor*3.12
            for j in range(29):
                x=-4.84+j*.344
                z=.48+.31*sin(j*.245+i+floor*1.57)
                box(bronze if j%4 else stone,x,y+1.581,z,.084,3.131,z+.48)
                box(stone,x,y,z,.359,.17,1.31)
    elif i in (2,5):
        for s in [-1,1]:
            for j in range(4):
                rod(bronze,(s*(3.59+.22*j),.061,.765),(s*(2.5+.53*j),3.38,1.027),.106,12)
        for j in range(30):
            x=(j-14.5)*.347
            box(stone,x,3.758+.09*cos(x),.58,.36,.146,1.88+1.23*cos(x*.67))
    else:
        for j in range(2):
            y=3.72+3.17*j
            box(stone,0,y,.517,10,.21,1.544)
            for k in range(27):
                x=k*.376-4.88
                for s in [-1,1]:rod(bronze,(x,y,1.181),(x+s*.38,y+1.12,1.181),.022,6)
            box(stone,0,y+1.087,1.181,10,.094,.107)
        for s in [-1,1]:
            rod(stone,(s*3.291,0,.82),(s*3.291,6.97,.82),.147,20)
    if i>=4:
        for j in range(4):
            x=-3.5+j*2.326
            for k in range(3):
                form(bronze,[(3.712+k*.15,.58,.243,x,.704),(3.861+k*.15,.64,.258,x,.704)],.28,12)
            for k in range(18):
                rod(['46522b','666b33','465536'][k%3],(x+.489*sin(k),4.04,.7),(x+.593*sin(k),4.31+.175*sin(k*3),.82+.106*cos(k)),.046,6)
for i in range(8):
    start('arcade'+str(i));address(i);finish(16+i)
for i in range(3):
    start('chawl'+str(i))
    box('777265',0,3.651,.52,4.321,.172,1.243)
    for s in [-1,1]:
        rod('36322d',(s*2.,2.619,.06),(s*2.,3.65,1.098),.049)
        rod(black,(s*2.,3.644,1.016),(s*2.,4.718,1.016),.025)
    for k in range(21):box(['53504a','5d3c2a','47534d'][i],k*.204-2.04,4.157,1.041,.022,1.078,.022)
    for k in range(3):box(dark,0,3.78+k*.412,1.041,4.246,.035,.038)
    cushion('afab96',1.17,4.191,.426,1.084,.77,.652)
    rod(dark,(1.29,4.17,.71),(1.29,4.17,.759),.292,30)
    for k in range(13):box(steel,1.29,3.912+k*.043,.782,.563,.014,.023)
    for k in range(8):box('786e5c',.837,3.986+k*.042,.782,.148,.018,.027)
    for k in range(13):
        x=-1.89+k*.314
        box(['465153','904730','285057'][i],x,5.692+.026*sin(k),.59,.324,.074,1.438)
    finish(24+i)

exec((Path(__file__).parent/'streets.py').read_text())
stream.close()
(dst/'mesh.json').write_text(json.dumps(catalog,separators=(',',':')))
bpy.ops.wm.save_as_mainfile(filepath=str(blend.resolve()),compress=True)
