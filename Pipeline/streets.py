"""Run inside Blender workshop after conditioning the base district."""
def place_at(dest,x,z,a=0):
    for node in sections.pop(kind):
        node['m']=[cos(a),0,-sin(a),0,0,1,0,0,sin(a),0,cos(a),0,x,0,z,1]
        node['name']=''
        sections[dest].append(node)
exec((Path(__file__).parent/'addresses.py').read_text())
for n,l in enumerate(catalog['plan']['lots']):
    if l.get('rebuilt'):continue
    if not l.get('roof'):continue
    start('lot_%03d'%n)
    r=random.Random(349+n*83)
    h,w,d=l['roof'],l['w'],l['d']
    side=r.choice([-1,1])
    if l['kind']==2:
        part('atrium',surface='window')
        # Asymmetric rooftop setbacks and vertical glass bays.
        dx=side*r.uniform(.08,.27)*w
        k=r.uniform(.41,.69)
        height=r.uniform(2.4,7.2)
        form(r.choice(['526e7b','68858a','5a757d']),[(h-.34,w*k,d*.68,dx,0),(h+height,w*(k-.059),d*.49,dx,d*.1)],.42,32)
        for sign in [-1,1]:
            form('537582',[(.32,1.09,d*.64,sign*(w-.22),-.12*d),(h-2,1.27,d*.51,sign*(w-.22),.04*d)],.67)
        part('ribs',surface='marble')
        color=r.choice(['ded5c1','d6b694','c1c4bf','ab9687'])
        for floor in range(1,int(h/3.1)):
            y=floor*3.12
            ox=sin(.84*floor+n)*.29
            form(color,[(y,w+1.15,d+.38,ox,0),(y+.17,w+1.1,d+.32,ox,0)],.24,32)
        form(color,[(h+height,w*k,d*.57,dx,d*.1),(h+height+.39,w*k+.32,d*.61,dx,d*.1)],.4,32)
        for j in range(4+n%6):
            x=side*(w*.84-j*.62)
            rod(color,(x,4.21,d+.43),(x-.4*side,h+.21,d+.79+.42*sin(n+j)),.11,7)
        for sign in [-1,1]:
            for j in range(9):
                z=d*(j/8-.5)
                rod(color,(sign*(w+.88),.29,z),(sign*(w+1.04),h-1,z+d*.09),.056,6)
    else:
        poor=l['kind']==1
        c=r.choice(['b7a188','ba9164','8e9486','cfbe9f','906253','9ea9a2'])
        part('parapet',surface='aged' if poor else 'plaster')
        # One uneven corner extension or a curved belvedere on this particular roof.
        a=r.uniform(.23,.49)*w
        b=r.uniform(.25,.53)*d
        x=side*(w-a)*.73
        z=r.uniform(-.55,.55)*(d-b)
        t=h+r.uniform(1.44,2.69)
        if n%4!=0:
            form(c,[(h-.46,a,b,x,z),(t,a,b,x,z)],.24 if poor else (.81 if n%3 else .45),14)
            form('827c6e',[(t,a+.22,b+.17,x,z),(t+.127,a+.22,b+.18,x,z)],.29,14)
            box('413f38',x,t-.764,z+b,.68,.674,.051)
        if not poor:
            for j in range(1,int(h/3.05)):
                y=j*3.07
                ox=side*(.56+.084*sin(j+n))*w
                form(c,[(y,w*.35,1.01,ox,d-.061),(y+.187,w*.36,1.053,ox,d-.061)],.71,14)
                for q in range(10):
                    u=q*pi/9
                    rod('504b45',(ox+.34*w*cos(u),y+.16,d+.91*sin(u)),(ox+.34*w*cos(u),y+1.12,d+.91*sin(u)),.019,5)
                    if q:rod('524943',prev,(ox+.34*w*cos(u),y+1.12,d+.91*sin(u)),.029,6)
                    prev=(ox+.34*w*cos(u),y+1.12,d+.91*sin(u))
        else:
            for j in range(2+n%4):
                sx=side*(w+.12)
                box('403f36',sx,2.66+j*.8,z,.23,.48,.56)
                box(c,sx,2.96+j*.8,z,.51,.063,.73)
            if n%3==0:
                rod(dark,(x,h-.26,z),(x,t+2.46,z),.029,6)
                for k in range(4):box(steel,x,t+1.58+k*.212,z,1.43-.21*k,.024,.023)
        # Rear stair windows, drain and standpipe.
        for j in range(max(1,int(h/3.))):
            box('364447',-x,1.51+2.85*j,-d-.017,1.19,1.22,.128)
            box(c,-x,2.16+2.85*j,-d-.086,1.42,.116,.45)
        rod('736754',(-side*w*.85,.15,-d-.12),(-side*w*.85,h+.26,-d-.12),.055,6)
        if n%5!=0:
            part('cistern',surface='metal')
            x=-side*w*.51
            form('343735' if n%3 else '376378',[(h+q,radius,radius,x,-d*.36) for q,radius in [(-.21,.49),(.17,.64),(.38,.63),(.41,.67),(.48,.63),(.94,.64),(1.,.67),(1.06,.64),(1.43,.61),(1.56,.39),(1.67,.39)]],1,14)
    finish(36+n)
    place_at('city',l['x'],l['z'],l['a'])

# River steps rising from the shallows and a continuous stone embankment at the inland edge.
start('sandbank')
part('stones',surface='stone')
for j in range(5):
    box('987958',83.475+j*.45,-.29+.093*j,0,.46,.32,204)
for j in range(52):
    box('978573',115.88,.76,4*j-102,1.53,1.47+(j%3)*.064,4.03)
    box('b1997d',115.88,1.59,4*j-102,1.68,.162,4.06)
for sign in (-1,1):
    box('96836a',100,.72,sign*102.6,33.,1.25,1.)
    for j in range(43):
        x=1.+j*1.94
        rod('c59238',(x,-.16,sign*102),(x,.208,sign*102),.118,7)
        if j:rod('997140',(x-1.94,.067,sign*102),(x,.067,sign*102),.029,6)
finish(324)
place_at('riverfront',0,0)
# Branch fillets, alternating leaflets, aerial roots and individual crowns.
for j in range(12):
    start(('Ficus','Cocos','RainTree')[j%3]+str(j))
    r=random.Random(j*3341+678)
    palm=j%3==1
    banyan=j%3==0
    h=r.uniform(6.2,10.3) if palm else r.uniform(3.4,4.7)
    part('bark',surface='teak')
    form('755940',[(h*k/9-.19,(.19 if palm else .39)*(1.42-k*.071),(.17 if palm else .37)*(1.42-k*.071),.17*sin(.66*k),k*.041) for k in range(10)],1,9)
    if banyan:
        for x,z,rise in [(-1.4,.32,1.23),(.83,1.5,1.7),(.72,-1.26,1.41),(-.63,-1.02,1.91)]:
            form('67553e',[(-.17,.28,.29,x,z),(.19,.25,.19,x*.77,z*.77),(.6,.21,.14,x*.37,z*.46),(rise,.128,.079,.06,.16)],.8,8)
    if palm:
        for i in range(13):
            y=h-.52-.061*i
            torus('6e5636',(-.05,y,.34),(0,1,0),.171,.021,10,4)
        for s in [-1,1]:
            for i in range(4):
                x=s*(.14+.11*cos(i*3.41))
                form('696226',[(h-.77-.058*i,.064,.06,x,i*.12),(h-.63-.058*i,.114,.105,x,i*.12),(h-.48-.058*i,.061,.056,x,i*.12)],.84,8)
    for k in range(15 if palm else 22):
        a=k*2.4+r.uniform(-.3,.3)
        length=r.uniform(1.92,3.9)
        u=Vector((cos(a),0,sin(a)))
        v=Vector((-u.z,0,u.x))
        up=Vector((0,1,0))
        origin=Vector((-.056,h-.26,.36))
        end=origin+u*length+up*r.uniform(.33,2.18)
        part('bark')
        if not palm:
            joint=origin.lerp(end,.46)-up*.59
            rod('745b44',origin-up*1.28,joint,.114,7)
            rod('785d46',joint,end,.066,6)
            if banyan and k%2:
                point=joint.lerp(end,.26)
                for m in range(3):
                    rod('604733',point+v*m*.08,point+v*m*.093-up*(point.y-r.uniform(.05,2.3)),.022,5)
        if palm:
            previous=origin
            for leaf in range(1,10):
                t=leaf/9
                at=origin+(end-origin)*t-up*(2.31*t*t-1.52*t)
                rod('838045',previous,at,.046*(1-.78*t),5)
                previous=at
        else:
            # Each spray forks out of the actual limb, with a second terminal fan.
            for sign in [-1,1]:
                tip=end+v*sign*.74-up*.19
                rod('5e492e',joint.lerp(end,.76),tip,.032,5)
                rod('695538',tip,tip+u*.431-v*sign*.091,.019,5)
        part('leaves',surface='Foliage')
        for q in range(26 if palm else 52):
            col=r.choice(['576830','72783c','334923','4b6427','68773a','3c551d'])
            if palm:
                t=q/26
                root=origin+(end-origin)*t-up*(2.31*t*t-1.52*t)
                point=root+v*(-1 if q%2 else 1)*(.61-.29*t)+u*.4-up*.48
                axis=u*.107
            else:
                root=end+u*r.uniform(-.73,.76)+v*r.uniform(-.9,.9)+up*r.uniform(-.37,.47)
                point=root+u*r.uniform(-.37,.57)-up*r.uniform(.12,.41)+v*.25
                axis=v*.178-u*.079
            mid=(root+point)*.5
            geo(col,[tuple(p) for p in (root,mid-axis,point,mid+axis,mid+up*.081)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)])
    finish(328+j)
    original=sections.pop(kind)
    for k in range(3):
        for item in original:
            node=dict(item)
            x,z=(88.7+(j*3+k)%7*3.3,-95+j*16+k*3.6) if k==0 else ((j-6)*19+5*k,(-.31*((j-6)*19+5*k)-23)+(1 if k==1 else -1)*24.8)
            # Hand-offset the riverside plantings, preserving access to the steps.
            shifts=[(-1.1,1.3),(.32,-3.1),(2.15,-.4),(-.8,2.47),(-2.4,-2.1),(1.7,1.12),(-1.75,.1),(.52,-1.4),(-.78,2.66),(.88,-3.43),(-1.51,.62),(.76,-.86)]
            x+=shifts[j][0]*(1 if k==0 else k*1.18)
            z+=shifts[j][1]*(1 if k==0 else .73)
            angle=j*1.421+k*1.986
            wide=.951+.145*cos(j*8.6+k*4.)
            tall=1.+.13*sin(j*1.7+k)
            node['m']=[wide*cos(angle),0,-wide*sin(angle),0,0,tall,0,0,wide*sin(angle),0,wide*cos(angle),0,x,0,z,1]
            node['name']=''
            sections['city' if k else 'riverfront'].append(node)

# Open-front repair yards. Emit wall and counter footprints from the same local coordinates.
plan=catalog['plan']
plan['workrooms']=[]
for j,l in enumerate(x for x in plan['lots'] if x['kind']==3):
    start('workroom%d'%j)
    w,d=l['w'],l['d']
    h=3.34+(j%3)*.23
    front=1.04
    def physical(c,x,y,z,sx,sy,sz):
        box(c,x,y,z,sx,sy,sz)
        plan['solids'].append(dict(type='workshop',w=sx/2,d=sz/2,x=l['x']+l['c']*x+l['s']*z,z=l['z']-l['s']*x+l['c']*z,c=l['c'],s=l['s'],a=l['a']))
    part('walls',surface='brick' if j%2==0 else 'aged')
    paint=['b89469','ae6647','7a8774','958572'][j%4]
    physical(paint,0,h*.5,-d,2*w,h,.167)
    for s in [-1,1]:
        physical(paint,s*(w-.079),h*.5,0,.158,h,2*d)
        physical(paint,s*(w+front)*.5,h*.5,d,w-front,h,.146)
        box('46372f',s*front,1.28,d,.106,2.56,.21)
        box('c7c2af',s*(w-.13),1.52,.24,.134,1.31,1.67)
        box('343e3e',s*(w-.157),1.53,.24,.134,1.19,1.52)
        for t in range(5):box('67675d',s*(w-.25),1.51,.24+(t-2)*.31,.031,1.24,.041)
    box(paint,0,(h+2.56)*.5,d,2.08,h-2.56,.174)
    part('bench',surface='teak')
    physical('835c39',0,.88,-d+.495,w*1.61,.122,.76)
    for s in [-1,1]:
        for t in [-1,1]:box('633e29',w*.72*s,.43,-d+.495+t*.28,.108,.86,.114)
    for k in range(3):
        box('603d26',0,1.47+.42*k,-d+.26,w*1.74,.042,.38)
        for t in range(8):
            x=(t-3.5)*w*.194
            if j%3==1:
                box(['a06b3d','b78b52','97723c'][t%3],x,1.634+.42*k,-d+.25,w*.162,.26,.28)
            else:
                rod([red,blue,ivory,steel][(t+k+j)%4],(x,1.496+.42*k,-d+.25),(x,1.73+.42*k,-d+.25),.078,9)
    part('roof',surface='metal')
    roof=['546c79','987554','966f53','a59680','566961'][j%5]
    box(roof,0,h+.02,0,2*w+.41,.18,2*d+.91)
    for k in range(17):box(roof,w*(k/8-1.),h+.14,0,.041,.072,2*d+.9)
    for k in range(9):box('786e62',0,2.62+k*.071,d+.13,2.06,.06,.18)
    box('ded9c7',0,h-.173,0,1.31,.13,.21)
    if j%2:
        for i in range(3):torus(black,(.46*(i-1),1.18,-d+.72),(0,0,1),.184,.055,24,7)
    else:
        for i in (-1,1):cushion('ccaa73',i*.514,1.07,-d+.64,.528,.286,.269)
    plan['workrooms'].append([l['x'],l['z'],l['a'],d,j])
    finish(346+j)
    place_at('city',l['x'],l['z'],l['a'])

# Columnar mast trees with pendant leaves by the offices, prop roots at the estuary.
for j in range(8):
    start('MastTree'+str(j) if j<4 else 'Mangrove'+str(j))
    r=random.Random(216+j*91)
    h=r.uniform(6.3,9.3) if j<4 else r.uniform(2.6,3.42)
    part('trunk',surface='teak')
    rod('735438',(0,-.19,0),(.04,h,0),.10 if j<4 else .14,9)
    for k in range(16):
        a=k*2.4
        u=Vector((sin(a),0,cos(a)))
        high=Vector((0,1,0))
        side=u.cross(high)
        if j>=4:
            mid=u*.61+high*.76
            rod('67513a',high*1.12,mid,.065,6)
            rod('705238',mid,u*r.uniform(.87,1.39)-high*.39,.045,6)
        base=high*(1.04+(h-1.25)*k/16)
        tip=base+u*((.81-.039*k) if j<4 else 1.41)+high*.27
        rod('6c523a',base,tip,.035,5)
        part('crown',surface='Foliage')
        for q in range(36):
            axis=u*r.uniform(-.43,.33)+side*r.uniform(-.47,.47)
            p=tip+axis+high*r.uniform(-.18,.29)
            mid=p+high*(-.34 if j<4 else -.11)
            end=mid+axis*.27-high*(.38 if j<4 else .14)
            geo(r.choice(['556531','6e8242','304e28','48672b']),[tuple(x) for x in (p,mid-side*.128,end,mid+side*.12,mid+u*.05)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)])
        part('trunk')
    finish(360+j)
    pieces=sections.pop(kind)
    for t in range(5):
        x,z=((-28.+3.2*t,-73.-6.*j) if j<4 else (-143.+5.1*t+14.*(j-4),0))
        if j>=4:z=-.31*x-23.-20.67+r.uniform(-1.,1.)
        for piece in pieces:
            node=dict(piece)
            # Hand-offset the riverside plantings, preserving access to the steps.
            shifts=[(-1.1,1.3),(.32,-3.1),(2.15,-.4),(-.8,2.47),(-2.4,-2.1),(1.7,1.12),(-1.75,.1),(.52,-1.4),(-.78,2.66),(.88,-3.43),(-1.51,.62),(.76,-.86)]
            x+=shifts[j][0]*(1 if k==0 else k*1.18)
            z+=shifts[j][1]*(1 if k==0 else .73)
            angle=j*1.421+k*1.986
            wide=.951+.145*cos(j*8.6+k*4.)
            tall=1.+.13*sin(j*1.7+k)
            node['m']=[wide*cos(angle),0,-wide*sin(angle),0,0,tall,0,0,wide*sin(angle),0,wide*cos(angle),0,x,0,z,1]
            node['name']=''
            sections['city'].append(node)

# Full-screen colour grade also uses a Blender-authored plane.
start('screen')
geo('ffffff',[(-1,-1,0),(1,-1,0),(1,1,0),(-1,1,0)],[(0,1,2),(0,2,3)])
finish(370)

start('roadblock')
part('rail',surface='paint')
for sign in [-1,1]:
    rod(steel,(sign*1.26,.05,-.33),(sign*1.26,1.08,.021),.041,9)
    rod(dark,(sign*1.26,.05,.38),(sign*1.26,1.08,.021),.041,9)
    box(black,sign*1.26,.052,0,.25,.104,.91)
    cushion('f6a422',sign*1.26,1.18,.021,.184,.168,.184)
for k in range(16):
    box('f4c640' if k%2 else '292930',k*.203-1.52,.79,0,.201,.53,.109)
box('e2dfc6',0,.416,.034,3.26,.09,.12)
finish(371)
start('rain')
rod('ffffff',(0,-13.5,0),(0,13.5,0),1.,5)
finish(372)
start('snackBite')
form('ae6534',[(-.032,.021,.023),(-.012,.051,.035),(.02,.042,.034),(.035,.019,.017)],.91,14)
for i in range(12):
    rod('8eaa40' if i%3 else 'ce543a',(.028*sin(i),.022,.021*cos(i)),(.031*sin(i),.033,.023*cos(i)),.006,6)
finish(373)
start('handset')
cushion('262934',0,0,0,.013,.15,.074)
box('4185ab',-.007,0,0,.003,.135,.067)
for i in (-1,1):rod(black,(.007,.055,i*.012),(.011,.055,i*.012),.007,9)
finish(374)
start('paperRoll')
rod('ebe4d5',(0,-.033,0),(0,.044,0),.004,10)
rod('ba7132',(0,-.044,0),(0,-.033,0),.0041,10)
finish(375)
