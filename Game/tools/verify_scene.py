import bpy,sys
s=bpy.context.scene
assert len([ob for ob in s.objects if ob.type=='MESH'])==s['expected_meshes']>=500
assert {'metal','plaster','teak','brick','road','marble','cotton','Lettering'}<=set(bpy.data.materials.keys())
assert all(any(c.name.startswith(district) for c in s.collection.children) for district in ['People','Bazaar','Chawl','BKC','Transport'])
assert bpy.data.images['Hand lettered signs'].packed_file
assert len([ob for ob in s.objects if ob.type=='CAMERA'])==5
assert s.frame_end==145 and len([ob for ob in s.objects if ob.animation_data])==s['animated_parts']>=16
if '--' not in sys.argv: print('Scene validated');sys.exit(0)
s.render.resolution_percentage=65
s.cycles.samples=56
s.render.filepath=sys.argv[-1]
bpy.ops.render.render(write_still=True)
