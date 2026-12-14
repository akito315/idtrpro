"""Launch from Blender with -- OUTPUT TASK [ORIGINALS]. Uses system Python mediapipe 0.10.21."""
import sys,json,subprocess,os
from pathlib import Path

def capture(output,task,files):
    import cv2,mediapipe as mp
    from mediapipe.tasks.python import vision, BaseOptions
    cv2.setNumThreads(1)
    data={}
    for name,path in files.items():
        v=cv2.VideoCapture(path)
        fps=v.get(cv2.CAP_PROP_FPS) or 24
        opts=vision.PoseLandmarkerOptions(base_options=BaseOptions(model_asset_path=task),
            running_mode=vision.RunningMode.VIDEO,num_poses=2 if name=='eXpJz' else 1,
            min_pose_detection_confidence=.30,min_pose_presence_confidence=.35)
        frames=[]
        with vision.PoseLandmarker.create_from_options(opts) as model:
            while True:
                ok,frame=v.read()
                if not ok:break
                im=mp.Image(image_format=mp.ImageFormat.SRGB,data=cv2.cvtColor(frame,cv2.COLOR_BGR2RGB))
                r=model.detect_for_video(im,round(1000*len(frames)/fps))
                if not r.pose_landmarks:
                    frames.append(None)
                    continue
                i=min(range(len(r.pose_landmarks)),key=lambda k:r.pose_landmarks[k][23].x)
                frames.append([[round(v,5) for v in (-w.x,-w.y,w.z,w.visibility,p.y)] for w,p in zip(r.pose_world_landmarks[i],r.pose_landmarks[i])])
        v.release()
        data[name]=dict(fps=fps,frames=frames)
        print(name,len(frames),sum(f is not None for f in frames),flush=True)
        Path(output).write_text(json.dumps(data,separators=(',',':')))

if __name__=='__main__':
    if sys.argv[1]=='--worker':
        capture(sys.argv[2],sys.argv[3],json.loads(sys.argv[4]))
    else:
        import bpy,shutil
        out,task,*src=sys.argv[sys.argv.index('--')+1:]
        if src:
            for p in sorted(Path(src[0]).glob('*.mp4')):
                bpy.data.movieclips.load(str(p),check_existing=True)
        files={}
        for clip in bpy.data.movieclips:
            p=Path(bpy.path.abspath(clip.filepath))
            if p.suffix.lower()=='.mp4':
                files['swim' if p.stem=='swin' else p.stem]=str(p)
        env=os.environ.copy()
        env['PYTHONPATH']=env.get('POSE_LIBS','')
        subprocess.run([shutil.which('python'),__file__,'--worker',out,task,json.dumps(files)],env=env,check=True)
