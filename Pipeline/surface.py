"""Blender material baker. UVs are fitted in rest space, independent of animated bone poses."""
from pathlib import Path
import bpy,numpy as np
from performance import texture_cut
class Draper:
 def __init__(self,studies):
  self.samples=studies
  self.size=(3072,2816)
  self.pixels=np.zeros((2816,3072,4),'f')
  self.pixels[:,:,:3]=.09
  self.pixels[:,:,3]=1
  self.origin={'Wardrobe':(0,0),'front':(1552,0)}
  for j,k in enumerate(['nimAg_0','MkSIS_0','vzlnL_0','wVPor_0']):
   self.origin[k]=(448*j,1280)
  self.origin['nimAg_3']=(1792,1280)
  for j,k in enumerate(['XcYbi_0','O5aSz_0','O1LGk_0','unD3A_0','XWzpv_0']):
   self.origin[k]=(448*j,2016)
  self.image=bpy.data.images.new("Tailor | fabric & skin",width=3072,height=2816,alpha=False)
 def project(self,role,key,points,src,tags):
  x,y,z=np.array(points).T
  n=len(x)
  mix=np.zeros(n)
  skin=np.zeros(n)
  u=np.zeros(n)
  v=np.zeros(n)
  source='front'
  def ease(p):return np.clip(p,0,1)
  cut=texture_cut(role,key,x,y,z,tags,self.samples)
  if cut is not None:
   source,u,v,mix=cut
  elif key=='neck' and src:
   source,scale,cx,cy,dist=src
   sx=self.samples[source].shape[1]/scale
   u=sx*(cx-x*dist/.033)
   v=sx*(cy+(.157-y)*dist/.033*1.15)
   skin=ease((.219-y)*86)*ease((y-.041)*68)*ease((-z-.023)*46)*(tags=='face')
   mix=skin*ease((.071-abs(x))*66)*.99
   if role!=0:mix*=.34 if role in (1,2,3,4,6,22,23,24,25,26,27) else 0.
   skin=np.where((tags=='hair')|(tags=='lock'),-1.,skin)
   skin[tags=='eye']=2.
   skin[np.isin(tags,['lip','chin','mouth','tong'])]=.89
   skin[(tags=='lower')|(tags=='upper')]=.87
   if role in [24,26]:mix*=ease((y-.063)*78)
   if role in (2,3,11,13,15,17,19,21,22,25,27):
    mix*=ease((.031+.045*ease((y-.096)/.045)-abs(x))*75)*ease((y-.057)*52)
   # Sample the visible sweep and the real parting on the front of the hair.
   if role in (1,2,3,4,24,25,26,27):
    h=(tags=='hair')&(z<-.03)
    u[h]=sx*(cx-x[h]*dist/.033)
    v[h]=np.maximum(3.,sx*(cy+(.157-y[h])*dist/.033*1.14))
    hair_sample=self.samples[source][v[h].astype(int),u[h].astype(int)]
    mix[h]=.72*ease((-z[h]-.03)*28)*ease((.092-hair_sample.max(axis=1))*17)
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
    invalid=np.min(patch,axis=2)>(.975 if source=='nimAg_0' else .84)
    if source=='O1LGk_0':patch[invalid]=[.78,.79,.78]
    else:patch[invalid]=[.145,.068,.038]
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
