"""Mumbai business district and market courts. Drawn in local street coordinates.
Lot axes are inherited from the curved road layout. Dimensions are metres."""
plan=catalog['plan']
# Each outline runs counterclockwise in the x,z plane from the back corner.
# Shape, stonework, glass, floor depth, setback storey, lateral shift.
towers={
19:([(-1,-1),(.8,-1),(1,-.7),(1,.65),(.71,1),(-.29,1),(-1,.32)],'d5c5a5','285161',3.21,6,-.14),
21:([(-1,-1),(1,-1),(1,.41),(.45,.41),(.45,1),(-1,1)],'b08354','497878',3.02,4,.16),
25:([(-1,-.65),(-.64,-1),(.7,-1),(1,-.68),(1,.24),(.87,.54),(.57,.82),(.14,1),(-.48,.94),(-.9,.59),(-1,.26)],'e8e2ce','6e878e',3.28,5,.01),
27:([(-.81,-1),(1,-.66),(1,1),(-.12,1),(-.12,.62),(-.53,.62),(-.53,.3),(-1,.3)],'ba805c','354960',3.12,4,.12),
31:([(-1,-1),(1,-1),(1,.15),(.58,.58),(0,1),(-.58,.58),(-1,.15)],'d4c8b8','395158',3.48,5,0),
32:([(-1,-.7),(-.48,-1),(.85,-1),(1,.55),(.72,1),(-.75,1),(-1,.76)],'adb3ad','597580',3.27,6,-.11),
155:([(-1,-1),(1,-1),(1,.99),(.48,.99),(.48,.38),(-.25,.38),(-.25,1),(-1,1)],'bd8d64','426372',3.38,7,-.13),
157:([(-.68,-1),(.67,-1),(.83,-.67),(.95,-.22),(.94,.34),(.68,.81),(.33,.98),(-1,.98)],'dcd0b9','54757a',3.6,7,.08),
159:([(-1,-.91),(-.28,-.91),(-.28,-.35),(1,-.35),(1,1),(-1,.51)],'b7aa9b','315269',3.16,8,-.15),
160:([(-1,-.76),(.43,-1),(1,-.67),(1,.57),(.43,1),(-1,.85)],'c8ac84','4c605b',3.3,5,.11),
163:([(-1,-1),(1,-1),(.91,.88),(.33,1),(-.44,.81),(-1,.42)],'a96c51','314b52',3.14,7,.16),
176:([(-.75,-.74),(.14,-1),(.78,-.82),(1,0),(.7,.73),(0,1),(-.72,.73),(-1,0)],'efe8d3','32667d',3.03,6,.03),
177:([(-1,-.91),(1,-.91),(1,-.38),(.51,-.38),(.51,.61),(1,.61),(1,1),(-1,1)],'b88d63','3e4e5b',3.29,8,-.16),
260:([(-1,-1),(.33,-1),(1,-.33),(1,1),(-.79,1),(-1,.6)],'ccb999','58757a',3.55,3,-.12)}
# A tea counter, potter, provisions, dyer, courier, tailor, spice shop, bakery and paper vendor.
shops={0:('tea','367572','b95532',.48),6:('pottery','b18167','545834',-.68),7:('spice','c39b61','903631',.22),
8:('dyer','788a9b','2a595c',-.11),35:('parcels','b7a379','506788',.32),36:('tailor','b58376','75413c',-.59),
38:('grocery','73968c','bd7431',-.56),39:('bakery','d5b778','2e5946',.39),40:('paper','a6a695','6e3845',-.27)}
plan['courts']=[]
def solid(x,z,sx,sz,category='arcade'):
    plan['solids'].append(dict(type=category,w=sx*.5,d=sz*.5,x=l['x']+l['c']*x+l['s']*z,z=l['z']-l['s']*x+l['c']*z,c=l['c'],s=l['s'],a=l['a']))
def wall(c,x,z,sx,sz,h):
    box(c,x,h*.5,z,sx,h,sz)
    solid(x,z,sx,sz)
def podium(w,d,c,k):
    part('concourse',surface='marble')
    # Two open sides and a through route under the tower.
    wall(c,0,-.5*d,w*1.34,d*.82,4.26)
    for side in [-1,1]:
        for z in [-.68*d,.27*d,.78*d]:
            x=side*w*.82
            form(c,[(0,.36,.36,x,z),(.44,.28,.28,x,z),(3.46,.238,.238,x,z),(4.33,.59,.59,x,z)],.65,12)
            solid(x,z,.56,.56)
        x=side*w*.31
        if k in (19,25,31,155,160,176):
            form('9b7651',[(.02,.58,.52,x,d*.29),(.64,.73,.66,x,d*.29)],.49)
            for j in range(7):
                rod('426043',(x,.62,d*.29),(x+.51*cos(j*4),1.38+.37*sin(j*12),d*.29+.4*sin(j*4)),.053,5)
            solid(x,d*.29,1.35,1.21)
        else:
            cushion('835036',x,.41,d*.35,2.16,.48,.81)
            cushion('703b28',x,.77,d*.35-.34,2.11,.69,.22)
            solid(x,d*.35,2.12,.81)
        box('342e28',side*1.13,1.353,-d*.09+.04,1.58,2.709,.178)
        for j in range(2):box('9a9b92',side*1.13-.369+j*.742,1.285,-d*.09+.135,.735,2.57,.038)
    box('c8ba9e',0,4.194,0,w*1.95,.31,d*1.93)
    for j in [-1,0,1]:
        box('fff2d4',j*2.1,4.022,d*.36,.114,.071,d*.9)
    plan['courts'].append([l['x']+l['s']*d*.65,l['z']+l['c']*d*.65,'lobby'])
def office(n):
    outline,stone,glass_color,step,setback,offset=towers[n]
    poly=np.asarray(outline)*[w,d]
    podium(w,d,stone,n)
    floors=max(4,round((h-4.2)/step))
    for floor in range(floors):
        upper=floor>=setback
        rise=4.27+step*floor
        a=poly*([.78,.825] if upper else [1.,1.])+([w*offset,-.09*d] if upper else [0,0])
        if n==176:
            theta=floor*.067
            a=a@np.array([[cos(theta),-sin(theta)],[sin(theta),cos(theta)]])
        if n in (27,157,260):a[:,0]+=(floor/floors-.5)*w*.29
        part('transom',surface='marble')
        # The outside normals and shadow gaps follow the actual recessed footprint.
        shell(stone,[[(x*1.044,y,z*1.044) for x,z in a] for y in (rise,rise+.28)],False)
        for edge,(first,last) in enumerate(zip(a,np.roll(a,-1,axis=0))):
            length=np.linalg.norm(last-first)
            bays=max(1,round(length/(1.32 if n in (27,32,159,176) else 2.31)))
            normal=(last-first)[::-1]*[1,-1]/length
            part('glazing',surface='window')
            for j in range(bays):
                x,z=first+(last-first)*j/bays
                xx,zz=first+(last-first)*(j+1)/bays
                col=glass_color if (floor*13+edge*7+j)%17>1 else '7d8072'
                geo(col,[(x,rise,z),(x,rise+step,z),(xx,rise+step,zz),(xx,rise,zz)],[(0,1,2),(0,2,3)])
                part('transom',surface='marble')
                rake=.26 if n in (19,27,31,163) else .082
                rod(stone if j%3==0 else '626963',(x,rise,z),(x+normal[0]*rake,rise+step,z+normal[1]*rake),.118 if j%3==0 else .048,5)
                part('glazing',surface='window')
            if n in (21,25,155,159,160,177) and last[0]<first[0]:
                part('screen',surface='teak')
                for s in range(4):
                    y=rise+.48+s*.184
                    rod('ab8150',(first[0],y,first[1]+.24),(last[0],y,last[1]+.24),.054,6)
        if floor==floors-1 or floor==setback-1:
            part('terrace',surface='stone')
            # Triangulate concave roofs, including the open courtyard at lot 155.
            from mathutils.geometry import tessellate_polygon
            ring=[Vector((x,rise+step,z)) for x,z in a]
            for tri in tessellate_polygon([ring]):
                geo('acaaa0',[tuple(k) if isinstance(k,Vector) else tuple(ring[k]) for k in tri],[(0,1,2)])
            for k in range(3):
                box('747c7d',-.98+k*1.09,rise+step+.54,-.39,.87,1.06,2.04)
                rod('484e50',(-.98+k*1.09,rise+step+1.07,-.39),(-.98+k*1.09,rise+step+1.14,-.39),.37)
def shop(n):
    trade,c,awning,entry=shops[n]
    level=2.88 if n in (0,6,35,39) else 2.54
    part('render',surface='aged')
    wall(c,0,-d,w*2,.175,level)
    for s in [-1,1]:
        wall(c,s*(w-.11),0,.217,d*2,level)
        span=w-s*entry-1.18
        if span>.05:wall(c,s*(w-span*.5),d,span,.19,level)
    part('joists',surface='teak')
    for i in range(5):box('634830',-w*.84+i*w*.42,level,0,.148,.18,2*d+.52)
    # Stepped, off-centre upper floor and a separate pitched corrugated shade.
    part('loft',surface='brick' if n in (0,8,35,39) else 'plaster')
    box(c,0,level+.13,0,w*2,.31,d*2)
    height=max(level+1.81,min(9.2,h))
    box(c,-entry*.46,(height+level)*.5,-.35,w*1.69,height-level,1.68*d)
    for s in [-1,1]:
        x=w*s*.438-entry*.46
        box('493931',x,level+1.31,d*.84-.31,1.14,1.48,.16)
        for j in range(6):box('212c2d',x-.49+j*.191,level+1.31,d*.84-.174,.025,1.42,.052)
    part('shade',surface='ironSheet')
    for j in range(int(w*9)):
        x=-w+j*.222
        z=d+.64+.051*sin(j*.83)
        geo(awning if j%5 else '92795a',[(x,level+.277,d-.53),(x+.235,level+.277,d-.53),(x+.235,level-.182,z),(x,level-.182,z)],[(0,1,2),(0,2,3)])
        rod('766858',(x,level+.301,d-.53),(x,level-.157,z),.026,6)
    part('counter',surface='teak')
    x=-entry*.82
    wall('87603d',x,-d*.18,2*w*.59,.723,.96)
    box('443a33',x,.996,-d*.18,w*1.21,.093,.811)
    for j in range(4):box('7a563b',0,.441+j*.52,-d+.317,w*1.73,.063,.517)
    part('wares',surface='fixtures')
    palette={'tea':['d9c2a1','928577','864c36'],'pottery':['9e5231','bc734a','684333'],'spice':['d89c32','9b3724','a9994a'],'dyer':['9a2b49','326b63','bd8c42'],'parcels':['b9a576','857153','907457'],'tailor':['325679','bd765e','9e784c'],'grocery':['c29639','899136','a64b30'],'bakery':['bc8039','8e5224','c39c65'],'paper':['bea884','d6d1b9','827d73']}[trade]
    for j in range(4):
        for i in range(int(w*3.33)):
            x=-w*.718+i*.438
            y=.477+j*.52
            z=-d+.324+.041*sin(i)
            shade=palette[(j+i//3)%3]
            if trade in ('pottery','tea','spice','grocery'):
                r=.187 if trade!='tea' else .129
                form(shade,[(y,r*.64,r*.64,x,z),(y+.17,r,r,x,z),(y+.298,r*.73,r*.73,x,z),(y+.35,r*.75,r*.75,x,z)],.95,10)
            elif trade in ('dyer','tailor','bakery'):
                for k in range(3):cushion(palette[(k+i)%3],x,y+.058+k*.109,z,.387,.12,.355)
            else:box(shade,x,y+.171,z,.407,.341,.363)
    plan['courts'].append([l['x']+l['s']*d*.51,l['z']+l['c']*d*.51,trade])
for n in list(towers)+list(shops):
    l=plan['lots'][n]
    w,d,h=l['w'],l['d'],l['roof']
    def match(x,z):return abs(x-l['x'])<.01 and abs(z-l['z'])<.01
    sections['city'][:]=[m for m in sections['city'] if not match(m['m'][12],m['m'][14])]
    plan['solids'][:]=[b for b in plan['solids'] if not (b['type']=='building' and match(b['x'],b['z']))]
    start('address_%03d'%n)
    if n in towers:office(n)
    else:shop(n)
    l['rebuilt']=True
    finish(408+n)
    place_at('city',l['x'],l['z'],l['a'])
for j,(x,z,u,v,w,lo,hi) in enumerate(plan['spans']):
    start('flyover_%d'%j)
    part('beam',surface='stone')
    for s in [-1,1]:
        box('857e72',s*(w-.51),2.41,(lo+hi)/2,.49,.56,hi-lo)
        for k in range(6):
            t=lo+(hi-lo)*k/5
            rod('64625b',(s*(w-.24),2.73,t),(s*(w-.24),3.54,t),.038,6)
        rod('65635c',(s*(w-.24),3.54,lo),(s*(w-.24),3.54,hi),.042,6)
    finish(709+j)
    place_at('city',x,z,math.atan2(u,v))
