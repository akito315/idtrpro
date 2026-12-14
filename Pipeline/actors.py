"""Offline entry point: python Pipeline/actors.py RAW PRIVATE_DIRECTORY WORK.
RAW holds the native art export. WORK and the user-provided video folder must be local.
The source clips guide the manually fitted profiles in cast.py. No face recognition.
"""
from pathlib import Path
import sys,subprocess,shutil,json
raw,source,work=map(lambda p:Path(p).resolve(),sys.argv[1:])
base=Path(__file__).resolve().parent
refs=work/'ref'
refs.mkdir(exist_ok=True,parents=True)
labels={'walk':'Alex / walk','run':'Alex / run','jump':'Alex / jump','eat':'Alex / eat',
        'fight':'Alex / guard + spar','fall':'Alex / fall + recover','smoke':'Alex / smoke',
        'swim':'Alex / swim','nimAg':'Dev / formal walk','sORyo':'Meera / swim',
        'vzlnL':'Meera / run','MkSIS':'Lata / walk','eXpJz':'Bal + Sam / spar',
        'wVPor':'Amit / shield','FKrSK':'Ravi / crouch'}
def call(*args):subprocess.run(list(map(str,args)),check=True)
def grab(f,dst,height):
 call('ffmpeg','-v','error','-y','-i',f,'-vf',f'fps=1:start_time=0,scale=-2:{height}','-frames:v','5','-start_number','0','-c:v','png',dst)
report={}
for f in sorted(source.iterdir()):
 if f.suffix.lower()!='.mp4':continue
 name='swim' if f.stem=='swin' else f.stem
 report[f.name]=labels.get(name,'unmatched / manual reference review')
 grab(f,refs/(name+'_%d.jpg'),672)
 if name=='walk':
  call('ffmpeg','-v','error','-y','-i',f,'-vf','scale=768:1152','-frames:v','1','-c:v','png',refs/'front.jpg')
for k in labels:
 for image in source.glob(k+'_*.jpg'):
  if image.resolve()!=(refs/image.name).resolve():shutil.copy(image,refs)
if source!=refs and (source/'front.jpg').exists():shutil.copy(source/'front.jpg',refs)
(work/'references.json').write_text(json.dumps(report,indent=2))
missing=[k for k in labels if not (refs/(k+'_0.jpg')).is_file()]
if missing:sys.exit('Missing local video references for '+', '.join(missing))
call(sys.executable,base/'rehearsal.py',work/'Rehearsal.mp4')
call('blender','-b','-t','4','--python-exit-code','1','-P',base/'cast.py','--',raw,refs,work/'Travellers.blend')
call(sys.executable,base/'pack.py',raw)
print('Rigged actors and native module complete. Review',work/'references.json')
