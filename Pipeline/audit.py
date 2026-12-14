"""Run under blender -b path.blend --python-exit-code 1 -P Pipeline/audit.py -- 23
Use 0 for the self-contained public asset and 23 for the private source edit.
"""
import bpy, sys
from pathlib import Path
expected=int(sys.argv[-1])
def verify(path):
    assert path.startswith('//'),path
    assert Path(bpy.path.abspath(path)).is_file(),path
clips=bpy.data.movieclips
strips=[s for sc in bpy.data.scenes if sc.sequence_editor for s in sc.sequence_editor.sequences if s.type=='MOVIE']
assert len(clips)==len(strips)==expected,(len(clips),len(strips),expected)
for item in list(clips)+strips:verify(item.filepath)
for image in bpy.data.images:
    if image.source=='FILE':assert image.packed_file,image.name
actors=[o for o in bpy.data.objects if o.type=='ARMATURE']
if actors:
    assert len(actors)==28 and all(len(o.data.bones)==18 for o in actors)
    assert len(bpy.data.actions)==26
    assert len(bpy.data.shape_keys)==28
    for keys in bpy.data.shape_keys:
        for name in ('Lids','Smile','Brows'):
            prop=keys.key_blocks[name]
            assert max(abs(x.co.z-y.co.z) for x,y in zip(prop.data,keys.key_blocks[0].data))>.002
    for ob in actors:
        for obj in ob.children:
            if obj.type=='MESH':assert obj.data.uv_layers.get('Tailored') and obj.modifiers['Joint'].object==ob
else:assert expected==15
print('Checked',len(clips),'clips,',len(strips),'strips,',len(actors),'rigs,',len(bpy.data.actions),'actions,',len(bpy.data.shape_keys)*3,'facial keys')
