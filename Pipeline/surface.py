"""Blender material baker. UVs are fitted in rest space, independent of animated bone poses."""
from pathlib import Path
import bpy,numpy as np
class Draper:
 def __init__(self,studies):
  self.samples=studies
  self.size=(2560,1280)
  self.pixels=np.zeros((1280,2560,4),'f')
  self.pixels[:,:,:3]=.09
  self.pixels[:,:,3]=1
  self.origin={'Wardrobe':(0,0),'front':(1552,0)}
  for j,k in enumerate(['nimAg_0','MkSIS_0','vzlnL_0','wVPor_0']):
   self.origin[k]=(2290-int(studies[k].shape[1]/2),j*224)
  self.image=bpy.data.images.new("Tailor | fabric & skin",width=2560,height=1280,alpha=False)
 def project(self,role,key,points,src):
  x,y,z=np.array(points).T
  n=len(x)
  mix=np.zeros(n)
  skin=np.zeros(n)
  u=np.zeros(n)
  v=np.zeros(n)
  source='front'
  def ease(p):return np.clip(p,0,1)
  if key=='neck' and src:
   source,scale,cx,cy,dist=src
   sx=self.samples[source].shape[1]/scale
   u=sx*(cx-x*dist/.033)
   v=sx*(cy+(.157-y)*dist/.033*1.15)
   skin=ease((.203-y)*92)*ease((y-.042)*69)*ease((-z-.022)*46)
   mix=skin*ease((.073-abs(x))*93)*.95
   if role in [24,26]:mix*=ease((y-.113)*70)
  elif role==0 and key=='chest':
   u=380-x*592
   v=517-y*574
   mix=.91*ease((-z-.076)*27)*ease((.177-abs(x))*64)*ease((.525-y)*64)
  elif role==0 and key.startswith(('arm','elbow')):
   low=key.startswith('elbow')
   u=(226 if low else 247+(y+.17)*106)+(x-(.006 if low else np.clip(-y*.225,.008,.058))*(1 if key[-1]=='1' else -1))*392
   v=(398 if low else 252)-y*(566 if low else 489)
   mix=ease((-z+.022)*19)*.78
  elif role==0 and key.startswith(('leg','knee')):
   low=key.startswith('knee')
   u=np.clip(300-(x*(1 if key[-1]=='1' else -1)-.026)*448,271,329)
   v=(771 if low else 546)-y*(461 if low else 532)
   mix=.77*ease((v-572)*.08)*ease((966-v)*.08)
  elif role in [1,2,3,4,6,22] and key in ('chest','hem'):
   source='Wardrobe'
   cx,waist,collar,hem={1:(159,497,198,722),2:(882,511,267,892),3:(399,474,235,908),4:(635,501,206,501),6:(1138,540,243,761),22:(1387,522,253,887)}[role]
   u=cx-x*(389 if key=='chest' else 429)
   v=waist-y*((waist-collar)/.5 if key=='chest' else (hem-waist)/(.91 if role in [2,3,22] else (.54 if role==1 else .37)))
   if role==3:
    # The portrait has folded hands. Sample separate unoccluded silk panels.
    v=586-y*341 if key=='hem' else 374-np.maximum(y,0)*276
    u=399-x*319
   if role in [2,22]:u=cx-x*245
   if role==6:u=1160-x*122
   mix=ease((-z-.045)*17)*.94
   if role in [2,3,22] and key=='chest':mix*=ease((.42-y)*18)
  elif key.startswith('wrist') or key=='neck':skin[:]=.72
  pic=self.samples[source]
  left,top=self.origin[source]
  h,w=pic.shape[:2]
  u=np.clip(u,0,w-1)
  v=np.clip(v,0,h-1)
  if mix.max()>0:
   # Rasterise only texels reached by the fitted garment. Reject key colour/spill.
   valid=mix>.001
   pad=6
   a,b=max(0,int(u[valid].min())-pad),min(w,int(u[valid].max())+pad+1)
   c,d=max(0,int(v[valid].min())-pad),min(h,int(v[valid].max())+pad+1)
   patch=pic[c:d,a:b,:].copy()
   if source=='front':
    invalid=(patch[:,:,2]>patch[:,:,1]*1.36)&(patch[:,:,0]>.45)
    patch[invalid]=[.089,.069,.042]
   else:
    invalid=np.min(patch,axis=2)>.82
    patch[invalid]=[.145,.068,.038]
   self.pixels[c+top:d+top,a+left:b+left,:3]=patch
  uv=np.c_[(u+left+.5)/self.size[0],1-(v+top+.5)/self.size[1]]
  return uv,np.c_[mix,skin]
 def attach(self,mat):
  t=mat.node_tree
  bs=t.nodes['Principled BSDF']
  coat=t.nodes.new('ShaderNodeTexImage');coat.image=self.image;coat.location=(-520,-180)
  amount=t.nodes.new('ShaderNodeAttribute');amount.attribute_name='Fabric';amount.location=(-520,380)
  blend=t.nodes.new('ShaderNodeMixRGB');blend.location=(-200,200)
  t.links.new(amount.outputs['Fac'],blend.inputs[0])
  t.links.new(bs.inputs['Base Color'].links[0].from_socket,blend.inputs[1])
  t.links.new(coat.outputs['Color'],blend.inputs[2])
  t.links.new(blend.outputs[0],bs.inputs['Base Color'])
 def finish(self,dst):
  self.image.pixels.foreach_set(np.power(np.clip(self.pixels[::-1],0,1),1/2.2).astype("f").ravel())
  self.image.filepath_raw=str(dst)
  self.image.file_format='PNG'
  self.image.save()
  self.image.pack()
  self.image.filepath_raw='//Tailor.png'
