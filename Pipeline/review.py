"""Prepare a PRIVATE copy that opens directly in Blender's video sequencer.
Run with blender -b /private/Camera.blend -P Pipeline/review.py -- /private/Review.blend
"""
from pathlib import Path
import bpy, sys
dest=Path(sys.argv[-1]).resolve()
assert dest.suffix=='.blend' and dest!=Path(bpy.data.filepath).resolve() and not dest.exists()
active=next(s for s in bpy.data.scenes if s.sequence_editor and len(s.sequence_editor.sequences)>0)
bpy.context.window.scene=active
edit=active.sequence_editor
strips=sorted(edit.sequences,key=lambda item:item.frame_start)
clips={Path(bpy.path.abspath(c.filepath)).stem:c for c in bpy.data.movieclips}
for i,item in enumerate(strips):
    name=Path(bpy.path.abspath(item.filepath)).stem
    w,h=clips[name].size
    factor=min(active.render.resolution_x/w,active.render.resolution_y/h)
    item.transform.scale_x=item.transform.scale_y=factor
    item.name=name+' | '+item.name.split(' / ')[-1]
    item.color_tag='COLOR_03' if name in ('eXpJz','fight') else 'COLOR_04' if i%2 else 'COLOR_05'
    item.select=i==0
edit.active_strip=strips[0]
active.frame_set(1)
area=max(bpy.context.screen.areas,key=lambda a:a.width*a.height)
area.type='SEQUENCE_EDITOR'
area.spaces.active.view_type='SEQUENCER_PREVIEW'
area.spaces.active.show_region_ui=False
area.spaces.active.show_region_toolbar=False
bpy.ops.wm.save_as_mainfile(filepath=str(dest),relative_remap=True,compress=True)
