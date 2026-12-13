"""Build the market chai cart in Blender, then export a compact mesh for the game."""
import bpy, math, json, pathlib, random
from mathutils import Vector
from math import sin,cos,pi
root=pathlib.Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
rng=random.Random(31)
materials={}
def finish(col,tag):
    obj=bpy.context.object
    obj.name=tag
    if col not in materials:
        m=bpy.data.materials.new('%06x'%col)
        m.diffuse_color=tuple(((col>>s&255)/255)**2.2 for s in [16,8,0])+(1,)
        materials[col]=m
    obj.data.materials.append(materials[col])
    return obj
def box(c,p,d,tag='Timber'):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    o=finish(c,tag);o.dimensions=d
    return o
def pin(c,p,r,h,tag='Canister',tilt=0,ratio=1):
    bpy.ops.mesh.primitive_cone_add(vertices=16,radius1=r,radius2=ratio*r,depth=h,location=p,rotation=(tilt,0,0))
    return finish(c,tag)
def link(c,a,b,r,tag='Frame'):
    a=Vector(a);b=Vector(b)
    o=pin(c,(a+b)*.5,r,(a-b).length,tag)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
def ring(c,p,r,t,tag):
    bpy.ops.mesh.primitive_torus_add(location=p,major_radius=r,minor_radius=t,major_segments=28,minor_segments=6,rotation=(pi/2,0,0))
    finish(c,tag)
iron=0x413632;steel=0x938a77;paint=0x42605a
for d in [-1,1]:
    for e in [-1,1]:
        x=.596*d;y=.449*e
        ring(0x1e1e1e,(x,y,.347),.327,.022,'Tyre')
        ring(steel,(x,y,.347),.305,.009,'Rim')
        pin(iron,(x,y,.347),.037,.108,'Hub',pi/2)
        for j in range(10):
            a=j*pi/10
            link(steel,(x+.302*cos(a),y,.347+.302*sin(a)),(x-.302*cos(a),y,.347-.302*sin(a)),.004,'Spoke')
        box(iron,(x,y*.72,.548),(.058,.058,.389),'Fork')
        box(iron,(d*.849,e*.354,1.467),(.038,.039,1.575),'Awning support')
    link(iron,(d*.596,-.474,.347),(d*.596,.474,.347),.026,'Axle')
    box(0x764729,(.197,d*.303,.68),(2.413,.075,.087),'Handle')
    box(paint,(0,.402*d,.872),(1.832,.056,.325),'Panel')
    for k in [-1,1]:box(0xc4a36a,(0,.435*d,.87+.134*k),(1.809,.016,.014),'Gilding')
    box(0x7d4e34,(.868*d,0,.862),(.064,.787,.319))
    box(iron,(.856*d,0,2.208),(.053,1.282,.052))
box(0x6d4932,(0,0,.741),(1.844,.843,.068))
box(0xb2a995,(0,0,1.056),(1.936,.909,.069),'Countertop')
for j in range(15):
    c=0x9b3923 if j%2 else 0xd9b975
    x=(j-7)*.147
    for d in [-1,1]:
        o=box(c,(x,d*.329,2.289),(.147,.714,.048),'Canvas')
        o.rotation_euler.x=-.28*d
        box(c,(x,.666*d,2.104),(.147,.034,.206+.018*sin(j)),'Valance')
for x in [-.629,-.236]:
    pin(steel,(x,.131,1.335),.171,.472,'Samovar')
    pin(0xc7b598,(x,.131,1.61),.188,.078,'Lid',0,.36)
    pin(iron,(x,.131,1.67),.034,.053,'Handle')
    link(iron,(x,.223,1.209),(x,.393,1.209),.023,'Tap')
for j in range(8):
    x=.108+j*.099
    for k in range(1+j%3):
        pin(0xb67047,(x,.319,1.154+k*.067),.038,.12,'Clay cups',0,1.24)
for i in range(3):
    box(0x876139,(.225+i*.266,-.062,1.169),(.242,.413,.137),'Tray')
    for j in range(8):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.071,location=(.174+i*.266+j%2*.106,-.208+.098*(j//2),1.262+.023*rng.random()))
        finish([0xc98f22,0x935120,0x996b22][i],'Pastries')
bpy.context.view_layer.update()
parts=[]
for o in bpy.context.scene.objects:
    me=o.data;me.calc_loop_triangles()
    points=[]
    for v in me.vertices:
        x,y,z=o.matrix_world@v.co
        points.extend(round(n*1000) for n in (x,z,-y))
    parts.append([int(o.active_material.name,16),points,[i for t in me.loop_triangles for i in t.vertices]])
(root/'src/cart.json').write_text(json.dumps(parts,separators=(',',':')))
bpy.ops.wm.save_as_mainfile(filepath=str(root/'scene/Chai-Cart.blend'),compress=True)
