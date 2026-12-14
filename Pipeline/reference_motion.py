"""Blender 4.3.2. Read Quaternius UAL Standard armature, evaluate in world space."""
from pathlib import Path
import bpy,sys,json,math
source,dest=map(Path,sys.argv[sys.argv.index('--')+1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source.resolve()),import_pack_images=False)
rig=next(a for a in bpy.data.objects if a.type=='ARMATURE')
rig.animation_data.use_nla=False
scene=bpy.context.scene
keys=['head','neck','hips','spine.003']+[part+'.'+s for part in ['upper_arm','forearm','hand','f_middle.01','thigh','shin','foot','toe'] for s in ['L','R']]
def sample():
    pts={}
    for key in keys:
        p=rig.matrix_world@rig.pose.bones['DEF-'+key].head
        pts[key]=[round(c,6) for c in (p.x,p.z,-p.y)]
    return pts
take={}
for a in bpy.data.actions:
    k=a.name.split('|')[-1]
    if not k.startswith(('Walk','Jog','Sprint','Driving','Jump','Sitting','Fixing','Swim','Dance','Interact','PickUp','Idle_Talking','Crouch','Hit_Chest')):continue
    rig.animation_data.action=a
    t0,t1=a.frame_range
    print(k,t0,t1)
    rows=[]
    for i in range(48):
        t=t0+(t1-t0)*i/47
        scene.frame_set(math.floor(t),subframe=t%1)
        rows.append(sample())
    take[k]=dict(seconds=(t1-t0)/scene.render.fps,rows=rows)
dest.write_text(json.dumps(take,separators=(',',':')))
