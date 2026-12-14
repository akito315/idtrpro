"""Blender --background -P Pipeline/street_props.py -- CC0_GLTF_DIR
Use Poly Haven 1k packages with their original, relative texture paths.
The Blender objects and the GLBs have the same metre scale and floor anchor.
"""
import bpy,sys
from pathlib import Path
from mathutils import Vector,Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
root=Path(__file__).resolve().parents[1]
src=Path(sys.argv[-1])
dst=root/'Godot/art/market'
dst.mkdir(exist_ok=True,parents=True)
for i,path in enumerate(sorted(src.glob('*/*_1k.gltf'))):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.import_scene.gltf(filepath=str(path.resolve()),import_pack_images=True)
    objects=list(bpy.context.selected_objects)
    name=path.parent.name
    for ob in list(objects):
        if ob.type!='MESH' or 'graffiti' in ob.name:
            objects.remove(ob)
            bpy.data.objects.remove(ob,do_unlink=True)
    for ob in objects:
        world=ob.matrix_world.copy()
        ob.parent=None
        ob.matrix_world=world
        ob.select_set(True)
    bpy.context.view_layer.update()
    pts=[ob.matrix_world@Vector(p) for ob in objects for p in ob.bound_box]
    low=Vector(list(map(min,zip(*pts))));high=Vector(list(map(max,zip(*pts))))
    offset=(low+high)*.5
    offset.z=high.z if name=='ceiling_fan' else low.z
    for ob in objects:
        ob.location-=offset
        ob['authoring_source']='https://polyhaven.com/a/'+name
        if 'blades' in ob.name:
            ob.data.transform(Matrix.Translation(ob.matrix_world.to_3x3().inverted() @ ob.location))
            ob.location=Vector()
    bpy.context.view_layer.update()
    print('Market',name,list(round(v,3) for v in high-low),flush=True)
    bpy.ops.export_scene.gltf(filepath=str(dst/(name+'.glb')),use_selection=True,export_format='GLB',export_animations=False,export_cameras=False,export_lights=False,export_tangents=True)
    for ob in objects: ob.location+=Vector((3.5*(i%4),3.5*(i//4),2.6 if name=='ceiling_fan' else 0))
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Models/Market.blend'),compress=True)
