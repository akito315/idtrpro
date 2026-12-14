"""Convert our Blender/JS art export to compressed Godot vertex streams. No code in pak."""
import sys,json,zipfile,shutil,struct
from pathlib import Path
import numpy as np
src=Path(sys.argv[1])
root=Path(__file__).resolve().parents[1]/'Godot'/'art'
m=json.loads((src/'mesh.json').read_text())
data=(src/'mesh.bin').read_bytes()
cast=json.loads((src/'actors.json').read_text())
for key,section in cast['sections'].items():
 for mesh in section:
  if mesh['id']>=0:mesh['id']+=len(m['meshes'])
 m['sections'][key]=section
for item in cast['meshes']:
 item['start']+=len(data)
 m['meshes'].append(item)
data+=(src/'actors.bin').read_bytes()
m.update(order=cast['order'],clips=cast['clips'],contacts=cast['contacts'])
shutil.copyfile(src/'lettering.png' ,root/'signs.png')
shutil.copyfile(src/"branches.png",root/"branches.png")
shutil.copyfile(src/'Tailor.png',root/'Tailor.png')
def block(a,t):
 return struct.pack('<II',t,len(a))+np.ascontiguousarray(a,dtype='<f4').tobytes()
with zipfile.ZipFile(root/'city.pak','w',zipfile.ZIP_DEFLATED,compresslevel=5) as pack:
 for i,item in enumerate(m['meshes']):
  pos=item.pop('start');raw={}
  for k,n in item.pop('attrs').items():
   raw[k]=np.frombuffer(data,dtype='<i4' if k in ['idx','bones'] else '<f4',count=n,offset=pos)
   pos+=4*n
  p=raw['pos'].reshape(-1,3)
  n=raw.get('normal',np.zeros_like(p)).reshape(-1,3)
  rgb=raw['rgb'].reshape(-1,3) if 'rgb' in raw else np.ones_like(p)
  rgb=np.sqrt(np.clip(rgb,0,1)) # retain dark hues in Godot's 8-bit vertex stream
  col=np.c_[rgb,np.ones(len(p))]
  idx=raw.get('idx',np.arange(len(p),dtype='<i4')).reshape(-1,3)[:,[0,2,1]]
  chunks=[block(p,36),block(n,36),block(col,37)]
  if 'uv' in raw:
   uv=raw['uv'].reshape(-1,2).copy()
   uv[:,1]=1-uv[:,1]
   chunks.append(block(uv,35))
  else:chunks.append(b'')
  chunks.append(idx.tobytes())
  if 'bones' in raw:chunks.extend([raw['bones'].tobytes(),raw['weights'].tobytes()])
  if 'details' in raw:chunks.append(block(raw['details'].reshape(-1,2),35))
  if 'field' in raw:chunks.append(raw['field'].tobytes())
  if 'Left' in raw:
   item['crush']=['Left','Right','RearLeft','RearRight','SideLeft','SideRight']
   for side in item['crush']:pack.writestr(str(i)+side,block(raw[side].reshape(-1,3),36))
  item['size']=list(map(len,chunks))
  item['radius']=float(max(np.ptp(p,axis=0)))
  pack.writestr(str(i),b''.join(chunks))
 pack.writestr('catalog',json.dumps(m,separators=(',',':')))
print('Native mesh bundle', (root/'city.pak').stat().st_size)
