"""Import local originals into a dedicated Blender scene before tailoring.
The reference reel, edit timeline and extracted frames are private build inputs.
"""
from pathlib import Path
import bpy, sys, json
import numpy as np

def reel(folder, labels, output, sample):
    study=bpy.data.scenes.new('Source | camera originals')
    bpy.context.window.scene=study
    seq=study.sequence_editor_create()
    strips=getattr(seq,'strips',None) or seq.sequences
    study.render.fps=24
    study.render.use_sequencer=True
    study.view_settings.view_transform='Standard'
    study.render.resolution_percentage=100
    study.render.image_settings.file_format='PNG'
    study.render.image_settings.color_mode='RGB'
    start=1
    report={}
    for path in sorted(folder.glob('*.mp4')):
        name='swim' if path.stem=='swin' else path.stem
        if name not in labels:continue
        clip=bpy.data.movieclips.load(str(path))
        assert clip.source=='MOVIE' and clip.frame_duration>1 and clip.size[0]>0
        title=labels[name]
        strip=strips.new_movie(title,str(path),1,start)
        clip.use_fake_user=True
        study.timeline_markers.new(title,frame=start)
        strip.frame_final_duration=clip.frame_duration
        w,h=clip.size
        print('Imported',name,w,h,clip.frame_duration,flush=True)
        report[name]=dict(label=title,width=w,height=h,frames=clip.frame_duration,fps=clip.fps)
        if sample:
            study.render.resolution_x,study.render.resolution_y=w,h
            bounds=[]
            for j in range(5):
                # Blender decodes the original MovieClip, with no time-base conversion.
                study.frame_set(start+min(int(clip.fps*j),clip.frame_duration-1))
                file=output/(name+'_%d.png'%j)
                study.render.filepath=str(file)
                bpy.ops.render.render(write_still=True)
                im=bpy.data.images.load(str(file))
                px=np.empty(w*h*4,'f')
                im.pixels.foreach_get(px)
                bpy.data.images.remove(im)
                rgb=px.reshape(h,w,4)[::-1,:,:3]
                # Track occupied spans against the pink, white or checkerboard backdrops.
                subject=(rgb.min(axis=2)<.72)&~((rgb[:,:,0]>.86)&(rgb[:,:,2]>.57)&(rgb[:,:,1]<.46))
                rows=[]
                for fraction in (.22,.33,.5,.83):
                    y=int(h*fraction)
                    hit=np.where(subject[y-2:y+3].sum(axis=0)>=3)[0]
                    rows.append([int(hit.min()),int(hit.max())] if hit.size else [])
                bounds.append(rows)
            report[name]['spans']=bounds
        start+=clip.frame_duration
    if set(labels)!=set(report):raise ValueError('Missing originals '+str(set(labels)-set(report)))
    study.frame_end=start-1
    study.render.resolution_x,study.render.resolution_y=768,1152
    study.frame_set(1)
    if sample:(output/'cuts.json').write_text(json.dumps(report,indent=2))
    return study

if __name__=='__main__':
    source,work=map(Path,sys.argv[sys.argv.index('--')+1:])
    labels=json.loads((work/'roles.json').read_text())
    sample=not bpy.data.filepath
    if sample:bpy.ops.wm.read_factory_settings(use_empty=True)
    ref=reel(source,labels,work/'ref',sample)
    if sample:
        bpy.context.window.scene=ref
        bpy.ops.wm.save_as_mainfile(filepath=str(work/'Camera.blend'),compress=True)
    else:
        # Keep this relinkable copy separate from the self-contained public rig.
        bpy.ops.wm.save_as_mainfile(filepath=str(source.parent/'Travellers-Sources.blend'),compress=True)
        bpy.ops.file.make_paths_relative()
        bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath,compress=True)
