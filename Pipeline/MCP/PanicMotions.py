"""Run with Windows Blender MCP in a clean export copy. No automatic execution on import.
Scene units metres. Z up, face +Y. Foot plane Z=0. One static, applied armature.
"""
from pathlib import Path
from math import radians, sin, pi, sqrt
import csv
import shutil
import subprocess
import bpy
from mathutils import Matrix, Vector, Quaternion

FPS = 30
V = Vector
X = V((1,0,0))
Y = V((0,1,0))
Z = V((0,0,1))


def sample(f, keys):
    for (a, p), (b, q) in zip(keys, keys[1:]):
        if f <= b:
            t = max(0.,(f-a)/(b-a))
            return V(p).lerp(V(q), t*t*(3-2*t))
    return V(keys[-1][1])


def bone(rig, name):
    for prefix in ("mixamorig:", "mixamorig_", "mixamorig", ""):
        p = rig.pose.bones.get(prefix+name)
        if p: return p
    raise ValueError("Missing Mixamo bone "+name)


def root_bone(rig):
    hips = bone(rig,"Hips")
    if hips.parent and hips.parent.name!="Root":
        raise ValueError("Use a direct Root > Hips chain on the export copy")
    if not hips.parent:
        name = hips.name
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.mode_set(mode='EDIT')
        edit = rig.data.edit_bones
        if edit.get("Root"): raise ValueError("Existing Root does not parent Hips")
        root = edit.new("Root")
        root.head, root.tail = (0,0,0), (0,0,.12)
        edit[name].use_connect=False
        edit[name].parent=root
        bpy.ops.object.mode_set(mode='OBJECT')
    return rig.pose.bones["Root"]


def aim(b, to):
    direction = to-b.head
    if direction.length < 1e-6: return
    swing = (b.tail-b.head).normalized().rotation_difference(direction.normalized())
    b.matrix = Matrix.LocRotScale(b.head,swing@b.matrix.to_quaternion(),V((1,1,1)))
    bpy.context.view_layer.update()


def solve(start, mid, end, goal, pole):
    # Elbows and knees are solved on a pole plane; preserve both segment lengths.
    a,b=(mid.head-start.head).length,(end.head-mid.head).length
    vec=goal-start.head
    d=min(a+b-0.0001,max(abs(a-b)+.0001,vec.length))
    axis=vec.normalized()
    bend=pole-axis*axis.dot(pole)
    if bend.length<.001: bend=axis.orthogonal()
    x=(d*d+a*a-b*b)/(2*d)
    hinge=start.head+axis*x+bend.normalized()*sqrt(max(0.,a*a-x*x))
    aim(start,hinge)
    aim(mid,goal)


def place(b, rot, point):
    b.matrix = Matrix.LocRotScale(point,rot@b.bone.matrix_local.to_quaternion(),V((1,1,1)))
    bpy.context.view_layer.update()


import json
import hashlib
ROLL="Panic_Dive_Roll"
FLINCH="NearMiss_Flinch"
CLIPS={ROLL:45,FLINCH:30}
ORDER="body chest neck bag hem arm0 elbow0 wrist0 arm1 elbow1 wrist1 leg0 knee0 ankle0 leg1 knee1 ankle1".split()
UPPER=("Spine","Spine1","Spine2","Neck","Head","LeftShoulder","RightShoulder","LeftArm","LeftForeArm","LeftHand","RightArm","RightForeArm","RightHand")
BASIS=Quaternion(X,-pi/2)
SIDES=(("Left",-1),("Right",1))

def ramp(f,start,end):
    t=max(0.,min(1.,(f-start)/(end-start)))
    return t*t*(3-2*t)

def scalar(f,keys):
    return sample(f,[(k,(v,0.,0.)) for k,v in keys]).x

def tilt(pb,axis,degrees):
    # Rotate in armature coordinates, not along the arbitrary Mixamo bone roll.
    m=pb.matrix.copy()
    pb.matrix=Matrix.LocRotScale(m.translation,Quaternion(axis,radians(degrees))@m.to_quaternion(),V((1,1,1)))
    bpy.context.view_layer.update()

def key_pose(rig,root,clip,f):
    hips=bone(rig,'Hips')
    rest=hips.bone.head_local.copy()
    flinch=clip==FLINCH
    if flinch:
        recoil=scalar(f,[(0,0),(2,-.09),(5,1),(10,.86),(18,.50),(26,.14),(30,0)])
        turn=Quaternion()
        tilt(bone(rig,'Spine'),X,9*recoil)
        tilt(bone(rig,'Spine2'),X,14*recoil)
        tilt(bone(rig,'Neck'),X,-17*recoil)
        tilt(bone(rig,'Head'),X,-5*recoil)
        tuck=0.
        guard=recoil
    else:
        # Increasing travel, independent pelvis pitch and torso curl. Motion is +X on Root.
        travel=scalar(f,[(0,0),(3,.055),(7,.43),(11,1.07),(15,1.62),(20,2.05),(25,2.47),(31,2.82),(39,2.91),(45,2.91)])
        root.location=root.bone.matrix_local.to_3x3().inverted()@(X*travel)
        bpy.context.view_layer.update()
        yaw=-90*ramp(f,1,10)+90*ramp(f,35,45)
        turn=Quaternion(Z,radians(yaw))
        pitch=scalar(f,[(0,0),(4,-22),(9,-58),(13,-87),(16,-122),(19,-163),(23,-215),(27,-279),(31,-329),(35,-373),(41,-367),(45,-360)])
        tuck=ramp(f,8,17)*(1-ramp(f,25,34))
        guard=ramp(f,1,9)*(1-ramp(f,23,34))
        bank=scalar(f,[(0,0),(6,-12),(14,-27),(20,-17),(27,20),(34,5),(45,0)])
        height=scalar(f,[(0,rest.z),(4,rest.z-.21),(9,rest.z+.01),(13,.81),(17,.68),(21,.46),(25,.235),(30,.338),(34,.49),(39,rest.z-.20),(45,rest.z)])
        center=V((travel,.08*sin(pi*f/45),height))
        rotation=turn@Quaternion(X,radians(pitch))@Quaternion(Y,radians(bank))
        place(hips,rotation,center)
        lateral=turn@X
        tilt(bone(rig,'Spine'),lateral,-18*tuck)
        tilt(bone(rig,'Spine1'),lateral,-13*tuck)
        tilt(bone(rig,'Spine2'),lateral,-12*tuck)
        tilt(bone(rig,'Neck'),lateral,-28*tuck)
        tilt(bone(rig,'Head'),lateral,-14*tuck)
        for side,k in SIDES:
            thigh,mid,foot=[bone(rig,side+n) for n in ('UpLeg','Leg','Foot')]
            ankle=foot.bone.head_local.copy()
            # From trailing foot to tightly flexed hips, then left foot and right knee support.
            footpath=sample(f,[(0,ankle),(4,ankle),(9,(.04+k*.10,.01,.33)),
                (14,(.91+k*.09,.09,.96)),(19,(1.56,-k*.16,1.04)),
                (24,(2.59,-k*.15,.64)),(29,((2.99 if k<0 else 2.15),-k*.16,.205)),
                (33,((3.02 if k<0 else 2.22),-k*.16,ankle.z+.02)),
                (37,((3.02 if k<0 else 2.44),-k*.15,ankle.z+.04)),
                (41,(2.92+k*.09,-k*.09,ankle.z)),(45,ankle+X*2.91)])
            pole=rotation@V((k*.21,1,.08))
            if f>26: pole=pole.lerp(turn@V((k*.18,1,-.74 if k>0 else .12)),ramp(f,26,32))
            solve(thigh,mid,foot,footpath,pole)
            pitch_foot=scalar(f,[(0,0),(5,0),(10,-62),(19,-165),(26,-289),(33,-360+(0 if k<0 else -55)),(40,-360),(45,-360)])
            place(foot,turn@Quaternion(X,radians(pitch_foot)),foot.head.copy())
    neck=bone(rig,'Neck')
    for side,k in SIDES:
        arm,elbow,hand=[bone(rig,side+n) for n in ('Arm','ForeArm','Hand')]
        if flinch:
            tilt(bone(rig,side+'Shoulder'),Y,-k*10*guard)
        rest_wrist=hips.head+turn@V((k*.30,.075,-.078))
        if flinch:
            defend=neck.head+V((k*.137,.255,.015 if k<0 else -.126))
            wrist=rest_wrist.lerp(defend,guard)
            pole=V((k*.81,-.27,-.83))
            aim_dir=V((k*.10,.07,-.20)).lerp(V((k*.04,.09,.17)),guard)
        else:
            defend=neck.head+rotation@V((k*.165,.187,.074))
            wrist=rest_wrist.lerp(defend,guard)
            support=ramp(f,24,29)*(1-ramp(f,32,38)) if k>0 else 0
            wrist=wrist.lerp(V((3.14,-.29,.091)),support)
            pole=rotation@V((k*.86,-.16,-.55))
            aim_dir=(turn@V((k*.1,.05,-.2))).lerp(rotation@V((-.04*k,.035,.17)),guard)
            aim_dir=aim_dir.lerp(V((.18,.018,-.012)),support)
        solve(arm,elbow,hand,wrist,pole)
        aim(hand,hand.head+aim_dir)
    bpy.context.view_layer.update()

def lowest(skin):
    deps=bpy.context.evaluated_depsgraph_get()
    for ob in skin:
        obj=ob.evaluated_get(deps)
        mesh=obj.to_mesh()
        try:
            z=min((obj.matrix_world@v.co).z for v in mesh.vertices)
            yield ob.name,z
        finally: obj.to_mesh_clear()

def bake(rig,skin,clip):
    if clip not in CLIPS or not skin or rig.type!='ARMATURE' or rig.mode!='OBJECT':
        raise ValueError("Use an isolated clean rig and its complete visible skin in Object mode")
    if any((rig.matrix_world[i]-Matrix.Identity(4)[i]).length>.0001 for i in range(4)):
        raise ValueError("Apply transforms in the export copy")
    if any(b.constraints for b in rig.pose.bones): raise ValueError("Use a clean deform armature")
    rig.animation_data_create()
    if rig.animation_data.nla_tracks or bpy.data.actions.get(clip): raise ValueError("Fresh export copy required")
    if not .75<bone(rig,'Hips').bone.head_local.z<1.18: raise ValueError("Check metre scale and floor")
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    bpy.context.view_layer.objects.active=rig
    root=root_bone(rig)
    action=bpy.data.actions.new(clip)
    action.use_fake_user=True
    rig.animation_data.action=action
    sc=bpy.context.scene
    sc.render.fps,sc.render.fps_base=FPS,1.
    sc.frame_start,sc.frame_end=1,CLIPS[clip]+1
    prev={}
    driven=list(rig.pose.bones) if clip==ROLL else [bone(rig,n) for n in UPPER]
    hips=bone(rig,"Hips")
    for f in range(CLIPS[clip]+1):
        sc.frame_set(1+f)
        for pb in rig.pose.bones:
            pb.rotation_mode='QUATERNION'
            pb.matrix_basis=Matrix.Identity(4)
        bpy.context.view_layer.update()
        key_pose(rig,root,clip,f)
        if clip==ROLL:
            z=min(z for _,z in lowest(skin))
            # Correct the sampled contact manifold by shifting Hips, never Root.
            air=.08*sin(pi*(f-6)/9) if 6<f<15 else 0.
            m=hips.matrix.copy()
            m.translation.z+=air+.0005-z
            hips.matrix=m
            bpy.context.view_layer.update()
        for pb in driven:
            q=pb.rotation_quaternion.copy()
            if pb.name in prev and prev[pb.name].dot(q)<0:
                q.negate()
                pb.rotation_quaternion=q
            prev[pb.name]=q
            pb.keyframe_insert('rotation_quaternion',frame=1+f,group=pb.name)
            if pb.name in (root.name,hips.name):
                pb.keyframe_insert('location',frame=1+f,group=pb.name)
    sc.frame_set(1)
    return action

def legacy_frame(rig):
    # Retarget to the shipped 17-joint city.pak control hierarchy, in Godot world axes.
    root=rig.pose.bones["Root"]
    def delta(name):
        b=bone(rig,name)
        return b.matrix.to_quaternion()@b.bone.matrix_local.to_quaternion().inverted()
    pelvis=delta("Hips")
    chest=delta("Spine2")
    # The old "body" pivot is on the floor rather than in the pelvis.
    point=BASIS@(bone(rig,"Hips").head-root.head-pelvis@(Z*.973))
    local={"body":pelvis,"chest":pelvis.inverted()@chest,"neck":chest.inverted()@delta("Head"),
        "bag":Quaternion(),"hem":Quaternion()}
    for i,(side,k) in enumerate(SIDES):
        for chain,parent in [([("Arm","arm"),("ForeArm","elbow"),("Hand","wrist")],chest),
                             ([("UpLeg","leg"),("Leg","knee"),("Foot","ankle")],pelvis)]:
            for name,joint in chain:
                b=bone(rig,side+name)
                world=delta(side+name)
                if joint in ("arm","elbow","wrist"):
                    ref=V((-.061 if k<0 else .061,0,-.301)) if joint=="arm" else -Z
                    world=world@ref.normalized().rotation_difference((b.bone.tail_local-b.bone.head_local).normalized())
                local[joint+str(i)]=parent.inverted()@world
                parent=world
    def xyz(q):
        n=(BASIS@q@BASIS.inverted()).normalized()
        return [n.x,n.y,n.z,n.w]
    return [float(root.head.x),list(point)]+[xyz(local[n]) for n in ORDER]

def cameras(clip):
    sc=bpy.context.scene
    target=V((1.45 if clip==ROLL else 0,0,.88))
    for key,offset in [('Cam_Side',V((0,6.6,1.4))),('Cam_ThreeQuarter',V((4.7,4.7,1.8)))]:
        cam=sc.objects.get(key)
        if not cam:
            cam=bpy.data.objects.new(key,bpy.data.cameras.new(key))
            sc.collection.objects.link(cam)
        if cam.type!='CAMERA': raise ValueError(key)
        cam.location=target+offset
        cam.rotation_euler=(-offset).to_track_quat('-Z','Y').to_euler()
        cam.data.lens=35
    if not any(o.type=='LIGHT' for o in sc.objects):
        data=bpy.data.lights.new("ReviewKey",'AREA')
        data.energy=850
        data.size=5
        light=bpy.data.objects.new("ReviewKey",data)
        sc.collection.objects.link(light)
        light.location=target+V((1,3,4))
        light.rotation_euler=(target-light.location).to_track_quat('-Z','Y').to_euler()
    if not sc.objects.get("ReviewFloor"):
        bpy.ops.mesh.primitive_cube_add(size=1,location=(1,0,-.1))
        floor=bpy.context.object
        floor.name="ReviewFloor"
        floor.dimensions=(10,9,.2)

def frames(rig,clip):
    sc=bpy.context.scene
    sc.frame_start,sc.frame_end=1,CLIPS[clip]+1
    rig.animation_data.action=bpy.data.actions[clip]
    result=[]
    for i in range(1,CLIPS[clip]+2):
        sc.frame_set(i)
        bpy.context.view_layer.update()
        result.append(legacy_frame(rig))
    return json.dumps(dict(clip=clip,fps=FPS,order=ORDER,frames=result),separators=(',',':'),allow_nan=False)

def preview(rig,skin,clip,out):
    """Dedicated local scene with staged floor and approved lights. Render every frame from two cameras."""
    sc=bpy.context.scene
    cameras(clip)
    sc.render.engine='BLENDER_EEVEE_NEXT' if bpy.app.version<(5,0,0) else 'CYCLES'
    if sc.render.engine=='CYCLES': sc.cycles.samples=8
    elif hasattr(sc,'eevee') and hasattr(sc.eevee,'taa_render_samples'): sc.eevee.taa_render_samples=8
    sc.render.resolution_x,sc.render.resolution_y,sc.render.resolution_percentage=960,720,100
    sc.render.image_settings.file_format='PNG'
    sc.render.fps=FPS
    sc.render.fps_base=1.
    rig.animation_data.action=bpy.data.actions[clip]
    folder=Path(out)/clip
    folder.mkdir(parents=True,exist_ok=False)
    (folder/'take.sha256').write_text(hashlib.sha256(frames(rig,clip).encode()).hexdigest())
    with (folder/'ground.csv').open('w',newline='') as log:
        rows=csv.writer(log)
        rows.writerow(['frame','mesh','min_world_z_m','penetration_m'])
        for f in range(1,CLIPS[clip]+2):
            sc.frame_set(f)
            deps=bpy.context.evaluated_depsgraph_get()
            for o in skin:
                m=o.evaluated_get(deps)
                data=m.to_mesh()
                try:
                    lowest=min((m.matrix_world@v.co).z for v in data.vertices)
                    rows.writerow([f,o.name,lowest,max(0.,-lowest)])
                finally: m.to_mesh_clear()
    for name in ('Cam_Side','Cam_ThreeQuarter'):
        sc.camera=bpy.data.objects[name]
        p=folder/name
        p.mkdir()
        # Frame 46/31 is the terminal key at 1.5/1s, retained as a still for review.
        for frame in range(1,CLIPS[clip]+2):
            sc.frame_set(frame)
            sc.render.filepath=str(p/f'{frame:04d}.png')
            bpy.ops.render.render(write_still=True)
        if shutil.which('ffmpeg'):
            subprocess.run(['ffmpeg','-nostdin','-n','-loglevel','error','-framerate',str(FPS),
                '-start_number','1','-i',str(p/'%04d.png'),'-frames:v',str(CLIPS[clip]),
                '-c:v','libx264','-pix_fmt','yuv420p',str(folder/(name+'.mp4'))],check=True)


def export_reviewed(rig,skin,clip,out):
    folder=Path(out)/clip
    with (folder/'ground.csv').open() as f:
        audit=list(csv.DictReader(f))
    if not audit or any(float(r['penetration_m'])>1e-5 for r in audit):
        raise ValueError("Correct floor penetration and render the revised take")
    for name in ('Cam_Side','Cam_ThreeQuarter'):
        if not all((folder/name/f'{n:04d}.png').exists() for n in range(1,CLIPS[clip]+2)):
            raise ValueError("Missing camera frames")
    if not (folder/'reviewed.txt').is_file() or not (folder/'reviewed.txt').read_text(encoding='utf8').strip():
        raise ValueError("Record actual manual frame review and any fixes first")
    data=frames(rig,clip)
    if hashlib.sha256(data.encode()).hexdigest()!=(folder/'take.sha256').read_text().strip():
        raise ValueError("Motion changed after review. Re-render to a new directory")
    sc=bpy.context.scene
    rig.animation_data.action=bpy.data.actions[clip]
    sc.frame_start,sc.frame_end=1,CLIPS[clip]+1
    sc.frame_set(1)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in [rig,*skin]: obj.select_set(True)
    target=folder/(clip+'.glb')
    if target.exists(): raise FileExistsError(target)
    result=bpy.ops.export_scene.gltf(filepath=str(target),use_selection=True,export_format='GLB',
        export_yup=True,export_apply=False,export_skins=True,export_animations=True,
        export_animation_mode='ACTIVE_ACTIONS',export_nla_strips_merged_animation_name=clip,export_frame_range=True,export_force_sampling=True,
        export_anim_single_armature=True,export_def_bones=False,export_optimize_animation_size=False)
    if 'FINISHED' not in result: raise RuntimeError("GLB export failed")
    import struct
    raw=target.read_bytes()
    manifest=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    actions=manifest.get('animations',[])
    if len(actions)!=1 or actions[0].get("name")!=clip:
        raise ValueError("Inspect exported GLB Action name and exporter version")
    if clip==ROLL and not any(c['target'].get('path')=='translation' and manifest['nodes'][c['target']['node']].get('name')=='Root' for c in actions[0]['channels']):
        raise ValueError("Missing Root translation")
    (folder/(clip+'.json')).write_text(data,encoding='utf8')
    return target
