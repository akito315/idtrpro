"""Offline entry point: python Pipeline/actors.py RAW PRIVATE_DIRECTORY WORK.
RAW holds the native art export. WORK and the user-provided video folder must be local.
The source clips guide the manually fitted profiles in cast.py. No face recognition.
"""
from pathlib import Path
import sys,subprocess,json
raw,source,work=map(lambda p:Path(p).resolve(),sys.argv[1:])
base=Path(__file__).resolve().parent
refs=work/'ref'
refs.mkdir(exist_ok=True,parents=True)
labels={'walk':'Alex / walk','run':'Alex / run','jump':'Alex / jump','eat':'Alex / eat',
        'fight':'Alex / guard + spar','fall':'Alex / fall + recover','smoke':'Alex / smoke',
        'swim':'Alex / swim','nimAg':'Dev / formal walk','sORyo':'Meera / swim',
        'vzlnL':'Meera / run','MkSIS':'Lata / walk','eXpJz':'Motion reference only / sparring duo',
        'wVPor':'Amit / jump','FKrSK':'Ravi / stumble',
        'Fkxdf':'Arvind / fall and recovery','XcYbi':'Arvind / foot patrol',
        'fnR1K':'Asha / pursuit','XWzpv':'Asha / foot patrol',
        'O5aSz':'Neel / blue hoodie and footwork','O1LGk':'Kavya / swim',
        'tUkgf':'Viren / run','unD3A':'Viren / jump'}
def call(*args):subprocess.run(list(map(str,args)),check=True)
for clip in source.glob('*.mp4'):
 if clip.stem!='swin':labels.setdefault(clip.stem,clip.stem+' / unassigned')
(work/'roles.json').write_text(json.dumps(labels,indent=2))
call('blender','-b','--factory-startup','-t','4','--python-exit-code','1','-P',base/'footage.py','--',source,work)
call(sys.executable,base/'rehearsal.py',work/'Rehearsal.mp4')
call('blender','-b','-t','4','--python-exit-code','1','-P',base/'cast.py','--',raw,refs,work/'Travellers.blend')
call('blender','-b',work/'Travellers.blend','-t','4','--python-exit-code','1','-P',base/'footage.py','--',source,work)
call(sys.executable,base/'pack.py',raw)
print('Rigged actors and native module complete. Review',refs/'cuts.json')
