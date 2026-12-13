import hashlib,json,zipfile,base64
from pathlib import Path
root=Path(__file__).resolve().parent
def package(name,src):
 target=root.parent/('India-Travel-Simulator-'+name+'.zip')
 with zipfile.ZipFile(target,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
  for item in sorted(src):
   rel=item.relative_to(root)
   if 'node_modules' in rel.parts or '__pycache__' in rel.parts or not item.is_file():continue
   if item.name in ['check.html','model.html','reel.html']:continue
   if item.suffix in ('.zip','.exe','.blend1'):continue
   z.write(item,'IndiaTravelSimulator/'+rel.as_posix())
 with zipfile.ZipFile(target) as z:
  assert z.testzip()==None
  pre='IndiaTravelSimulator/'
  u=pre+'Plugins/BharatChaos/'
  json.loads(z.read(u+'BharatChaos.uplugin'))
  for cls in ['BharatTraffic','GTAPlayerCharacter','TukTukChaosVehicle','WantedSubsystem']:
   for sub,ext in [('Public','h'),('Private','cpp')]:assert len(z.read(u+'Source/BharatChaos/'+sub+'/'+cls+'.'+ext))>750
  if name=='Source':
   main=z.read(pre+'Game/dist/index.html')
   assert main==(root.parent/'India-Travel-Simulator.html').read_bytes()
   assert base64.b64encode(z.read(pre+'Traffic/dist/index.html')) in main
   assert len(z.read(pre+'Game/scene/Mumbai.blend'))>6e7
   with zipfile.ZipFile(root.parent/'India-Travel-Simulator-Windows-x64.zip') as win:
    assert main==win.read('India Travel Simulator/resources/app/index.html')
  print(name,len(z.namelist()),target.stat().st_size,'bytes')
package('Source',root.rglob('*'))
package('UE5',[*(root/'Plugins').rglob('*'),root/'Docs'/'Prompt.md',root/'Docs'/'UE5.pdf',root/'Docs'/'UE5.md',root/'Tests'/'kernel.cpp'])
