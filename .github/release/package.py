"""Reproduce the five v0.5.0 assets. Verify every entry before attaching the files."""
from pathlib import Path
import hashlib, json, shutil, subprocess, sys, zipfile
root=Path(__file__).resolve().parents[2]
out=Path(sys.argv[2]).resolve()
out.mkdir(parents=True,exist_ok=True)
manifest=json.loads((Path(__file__).parent/'manifest.json').read_text())
win='India-Travel-Simulator-Windows-x64.zip'
subprocess.run([sys.executable,root/'Game/tools/windows.py',Path(sys.argv[1]).resolve(),out/win],check=True)
shutil.copyfile(root/'Game/dist/index.html',out/'India-Travel-Simulator.html')
shutil.copyfile(root/'Docs/Design.pdf',out/'Design.pdf')
for archive,entries in manifest.items():
 if archive!=win:
  with zipfile.ZipFile(out/archive,'w') as z:
   for name,date,sha in entries:
    rel=name.removeprefix('IndiaTravelSimulator/')
    # The release archive predates the GitHub download links in the repository README.
    data=(root/rel).read_bytes()
    if rel=='README.md':
     data=subprocess.check_output(['git','show','f9553c2ce950599028e0cba12f807c09761ee299:README.md'],cwd=root)
    info=zipfile.ZipInfo(name,tuple(map(int,date.split('-'))))
    info.create_system=3
    info.external_attr=0o100600<<16
    z.writestr(info,data,compress_type=zipfile.ZIP_DEFLATED,compresslevel=6)
 with zipfile.ZipFile(out/archive) as z:
  assert z.namelist()==[item[0] for item in entries]
  for name,date,sha in entries:
   assert hashlib.sha256(z.read(name)).hexdigest()==sha,name
 print('Verified all members of',archive)
for f in sorted(out.glob('*')):
 print(hashlib.sha256(f.read_bytes()).hexdigest(),f.name)
