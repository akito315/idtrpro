"""Run with blender -b -t 4 -P tools/blender_scene.py -- [extract_dir] [file.blend]."""
import bpy,sys,json,math,random
import numpy as np
from mathutils import Matrix,Vector
from pathlib import Path
args=sys.argv[sys.argv.index('--')+1:]
folder=Path(args[0]); target=Path(args[1]).resolve()
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.name='Mumbai Rush | Peninsula'
info=json.loads((folder/'mesh.json').read_text())
buf=(folder/'mesh.bin').read_bytes()
signs=bpy.data.images.load(str(folder/'lettering.png'));signs.name='Hand lettered signs';signs.pack()
materials={}
def material(typ):
    if typ in materials:return materials[typ]
    m=bpy.data.materials.new(typ)
    m.use_nodes=True
    nt=m.node_tree;nodes=nt.nodes
    def link(a,b):nt.links.new(a,b)
    bs=nodes['Principled BSDF']
    rgb=nodes.new('ShaderNodeVertexColor');rgb.layer_name='Tint';rgb.location=(-780,235)
    source=rgb.outputs['Color']
    if typ=='Lettering':
        img=nodes.new('ShaderNodeTexImage');img.image=signs;img.location=(-430,90)
        source=img.outputs['Color']
        link(img.outputs['Alpha'],bs.inputs['Alpha'])
        link(source,bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=.13
    else:
        tex=nodes.new('ShaderNodeTexCoord');tex.location=(-1250,-135)
        n=nodes.new('ShaderNodeTexNoise');n.location=(-895,-120)
        n.inputs['Scale'].default_value={'road':13,'cotton':154,'paint':23,'marble':2.24,'plaster':3.5,'metal':11}.get(typ,4.8)
        n.inputs['Detail'].default_value=5
        n.inputs['Roughness'].default_value=.69
        vector=tex.outputs['Object']
        if typ=='teak':
            stretch=nodes.new('ShaderNodeVectorMath');stretch.operation='MULTIPLY';stretch.location=(-1080,-135)
            stretch.inputs[1].default_value=(8,.17,8)
            link(vector,stretch.inputs[0]);vector=stretch.outputs[0]
        link(vector,n.inputs['Vector'])
        detail=n.outputs['Fac']
        if typ=='brick':
            masonry=nodes.new('ShaderNodeTexBrick');masonry.location=(-744,-632)
            masonry.offset=.5;masonry.offset_frequency=2
            masonry.inputs['Scale'].default_value=1
            masonry.inputs['Brick Width'].default_value=.256
            masonry.inputs['Row Height'].default_value=.097
            masonry.inputs['Mortar Size'].default_value=.005
            masonry.inputs['Mortar Smooth'].default_value=.081
            masonry.inputs['Color1'].default_value=(.92,.841,.734,1)
            masonry.inputs['Color2'].default_value=(.49,.416,.421,1)
            masonry.inputs['Mortar'].default_value=(.21,.193,.15,1)
            link(vector,masonry.inputs['Vector'])
            layers=nodes.new('ShaderNodeMixRGB');layers.blend_type='MULTIPLY';layers.location=(-516,-548)
            layers.inputs[0].default_value=.537
            link(masonry.outputs['Color'],layers.inputs[1]);link(detail,layers.inputs[2]);detail=layers.outputs[0]
        mult=nodes.new('ShaderNodeMixRGB');mult.blend_type='MULTIPLY';mult.location=(-343,246)
        mult.inputs[0].default_value={'stone':.51,'plaster':.639,'road':.61,'brick':.88,'teak':.55,'metal':.44}.get(typ,.29)
        link(source,mult.inputs[1]);link(detail,mult.inputs[2]);source=mult.outputs[0]
        bp=nodes.new('ShaderNodeBump');bp.location=(-359,-185)
        bp.inputs['Strength'].default_value=.44
        bp.inputs['Distance'].default_value={'road':.027,'brick':.036,'metal':.0036,'teak':.0021,'marble':.0027,'cotton':.0011,'paint':.0021,'window':.0007}.get(typ,.016)
        link(detail,bp.inputs['Height']);link(bp.outputs['Normal'],bs.inputs['Normal'])
    link(source,bs.inputs['Base Color'])
    bs.inputs['Roughness'].default_value={'paint':.288,'road':.307,'metal':.467,'teak':.458,'marble':.34,'window':.168,'cotton':.79}.get(typ,.725)
    if typ in ('paint','window','metal'):
        bs.inputs['Metallic'].default_value=.31 if typ=='paint' else .54
        bs.inputs['Coat Weight'].default_value=.36
    materials[typ]=m
    return m
pool=[]
for entry in info['meshes']:
    pos=entry['start'];data={}
    for key,length in entry['attrs'].items():
        data[key]=np.frombuffer(buf,np.int32 if key=='idx' else np.float32,count=length,offset=pos)
        pos+=4*length
    n=len(data['pos'])//3;idx=data.get('idx',np.arange(n,dtype=np.int32));count=len(idx)//3
    typ=entry['type'];me=bpy.data.meshes.new('MR '+typ)
    me.vertices.add(n);me.vertices.foreach_set('co',data['pos'])
    me.loops.add(len(idx));me.loops.foreach_set('vertex_index',idx)
    me.polygons.add(count);me.polygons.foreach_set('loop_start',np.arange(0,len(idx),3,dtype=np.int32))
    me.update()
    me.polygons.foreach_set('use_smooth',np.ones(count,dtype=np.bool_))
    tint=me.color_attributes.new(name='Tint',type='FLOAT_COLOR',domain='POINT')
    col=np.ones((n,4),np.float32)
    if 'rgb' in data:col[:,:3]=data['rgb'].reshape(n,3)
    else:col[:,:3]=[.047,.171,.219]
    tint.data.foreach_set('color',col.ravel())
    if typ=='Lettering':
        uv=me.uv_layers.new(name='Signs')
        uv.data.foreach_set('uv',data['uv'].reshape(n,2)[idx].ravel())
    me.materials.append(material(typ));pool.append(me)
collections={}
def bucket(key):
    if key in collections:return collections[key]
    col=bpy.data.collections.new(key)
    scene.collection.children.link(col)
    collections[key]=col
    return col
axis=Matrix.Rotation(math.pi/2,4,'X')
traveller=[]
for head,part,index,world in info['objects']:
    is_hero=head=='Traveller'
    if 'Pedestrian' in part or is_hero:head='People'
    if head.startswith('Sedan') or head=='Kaali Peeli':head='Transport'
    ob=bpy.data.objects.new(part,pool[index])
    bucket(head).objects.link(ob)
    if is_hero:traveller.append(ob)
    ob.matrix_world=axis @ Matrix(np.asarray(world).reshape(4,4).T.tolist())
# Bake the exact real-time joint transforms into independently editable tracks.
scene.frame_start=1;scene.frame_end=len(info['poses']);scene.render.fps=24
for name,frame in [('Idle',1),('Walk',11),('Jog',44),('Sprint',69),('Jump',89),('Stop',130)]:
    scene.timeline_markers.new(name,frame=frame)
for frame,pose in enumerate(info['poses'],start=1):
    assert len(pose)==len(traveller)
    for ob,data in zip(traveller,pose):
        mat=axis @ Matrix(np.asarray(data).reshape(4,4).T.tolist())
        loc,rotation,scale=mat.decompose()
        ob.rotation_mode='QUATERNION'
        if frame>1 and ob.rotation_quaternion.dot(rotation)<0:rotation.negate()
        ob.location=loc;ob.rotation_quaternion=rotation
        ob.keyframe_insert(data_path='location',frame=frame)
        ob.keyframe_insert(data_path='rotation_quaternion',frame=frame)
scene.frame_set(1)
def shot(name,xyz,aim,lens):
    cam=bpy.data.cameras.new(name);cam.lens=lens;cam.clip_end=1200
    ob=bpy.data.objects.new(name,cam);bucket('Cameras and light').objects.link(ob)
    ob.location=axis @ Vector(xyz)
    ob.rotation_euler=(axis @ Vector(aim)-ob.location).to_track_quat('-Z','Y').to_euler()
    return ob
scene.camera=shot('01 | Colaba',(-.95,1.66,40.93),(-.95,1.02,31),21)
shot('02 | Dharavi',(70.7,1.692,-15),(91,1.21,-12),23)
shot('03 | Malabar Hill',(-120,1.71,69),(-107,3.11,53),21)
shot('04 | Master plan',(-61,347,179),(0,0,0),22)
shot('05 | Harbour',(-42,38,86),(14,0,16),30)
world=bpy.data.worlds.new('Mumbai | late sun');world.use_nodes=True;scene.world=world
sky=world.node_tree.nodes.new('ShaderNodeTexSky')
sky.sky_type='NISHITA';sky.sun_elevation=.347;sky.sun_rotation=1.79;sky.sun_disc=False
sky.dust_density=2.4;sky.location=(-494,0)
bg=world.node_tree.nodes['Background'];bg.inputs[1].default_value=.415
world.node_tree.links.new(sky.outputs[0],bg.inputs[0])
light=bpy.data.lights.new('Afternoon sun','SUN');light.energy=4.22;light.color=(1,.781,.503);light.angle=.029
sun=bpy.data.objects.new('Sun',light);sun.rotation_euler=Vector((11,-53,-19)).to_track_quat('-Z','Y').to_euler()
bucket('Cameras and light').objects.link(sun)
fill=bpy.data.lights.new('Courtyard fill','SUN');fill.energy=.72;fill.color=(.75,.855,1.);fill.angle=.562
sky_fill=bpy.data.objects.new('Courtyard fill',fill)
sky_fill.rotation_euler=Vector((-6,8,-5)).to_track_quat('-Z','Y').to_euler()
bucket('Cameras and light').objects.link(sky_fill)
scene.use_nodes=True
scene.view_layers[0].use_pass_mist=True
world.mist_settings.start=3.0
world.mist_settings.depth=186
world.mist_settings.falloff='LINEAR'
nt=scene.node_tree;nt.nodes.clear()
rl=nt.nodes.new('CompositorNodeRLayers');rl.location=(-600,0)
dest=nt.nodes.new('CompositorNodeComposite');dest.location=(320,0)
fog=nt.nodes.new('CompositorNodeMixRGB');fog.inputs[2].default_value=(.74,.636,.529,1)
strength=nt.nodes.new('CompositorNodeMath');strength.operation='MULTIPLY';strength.inputs[1].default_value=.618;strength.location=(-310,160)
nt.links.new(rl.outputs['Mist'],strength.inputs[0]);nt.links.new(strength.outputs[0],fog.inputs[0])
nt.links.new(rl.outputs['Image'],fog.inputs[1]);nt.links.new(fog.outputs[0],dest.inputs[0])
scene.render.engine='CYCLES';scene.cycles.samples=56;scene.cycles.use_denoising=False
scene.cycles.max_bounces=4
scene.render.resolution_x=1920;scene.render.resolution_y=1080;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.clip_end=1300;space.shading.color_type='VERTEX'
            space.shading.show_cavity=True;space.region_3d.view_perspective='CAMERA'
            space.region_3d.view_distance=78;space.overlay.show_overlays=False
scene['description']='Mumbai Rush | 1 unit = 1 m | Linked building modules | Tint vertex colors | five cameras'
scene['animated_parts']=len(traveller)
scene['expected_meshes']=len(info['objects'])
print('MESH OBJECTS',len(info['objects']),'UNIQUE MESHES',len(pool),'TRIS',sum(len(o.data.polygons) for o in scene.objects if o.type=='MESH'))
bpy.ops.wm.save_as_mainfile(filepath=str(target),compress=True)
