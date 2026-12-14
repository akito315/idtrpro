"""Blender offline conditioning of the retained city library, roads, terrain and props.
blender -b -P Pipeline/district.py -- RAW BUILD
"""
import bpy,json,numpy as np,sys,shutil
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
raw,dst=map(Path,sys.argv[sys.argv.index('--')+1:])
dst.mkdir(parents=True,exist_ok=True)
catalog=json.loads((raw/'mesh.json').read_text())
data=(raw/'mesh.bin').read_bytes()
parts=catalog['sections']
keep=['cart','city','riverfront','cow','snack','palace']+[k for k in parts if k.startswith(('tracks','ghat'))]
catalog['sections']={k:parts[k] for k in keep}
# Keep the guard rails over the bridge decks and at the map perimeter.
plan=catalog['plan']
plan['solids']=[b for b in plan['solids'] if b['type']!='wall' or b['d']>.50]
output=(dst/'mesh.bin').open('wb')
processed={}
library=catalog['meshes'];catalog['meshes']=[]
def rebuild(i):
    item=library[i];attrs={}
    offset=item['start']
    for name,n in item['attrs'].items():
        attrs[name]=np.frombuffer(data,'i' if name=='idx' else 'f',n,offset)
        offset+=4*n
    pos=attrs['pos'].reshape(-1,3).copy()
    idx=attrs.get('idx',np.arange(len(pos),dtype='i')).reshape(-1,3)
    # Imported bank segments in original order, each 2 rails and a stanchion.
    if item['type']=='stone' and pos[:,0].min()<-193 and 2.6<pos[:,1].max()<2.8:
        edge=np.flatnonzero(pos[:,1]>2.1)[0]
        # First vertex with y>2.1 belongs to the first perimeter block.
        start=edge-(edge%8)
        idx=idx[idx.min(1)>=start]
    if item['type']=='teak' and pos[:,0].max()>20 and pos[:,0].min()<-12:
        # Replace the baked decorative craft with independently placed hulls.
        center=pos[idx].mean(1)
        idx=idx[~((center[:,0]>-.8)&(np.abs(center[:,2]-2)>7.28)&(center[:,1]<1.1))]
    if item['type']=='branches':
        # Break up repeated frond silhouettes in the Y-up rest pose.
        pos[:,1]+=np.sin(pos[:,0]*2.71+pos[:,2])*np.minimum(.14,np.abs(pos[:,1])*.023)
    if 'rgb' in attrs and item['type'] in ('aged','plaster','brick','ironSheet'):
        col=attrs['rgb'].reshape(-1,3).copy()
        height=np.clip((pos[:,1]-.02)/1.25,0,1)
        stain=.72+.28*height+.047*np.cos(pos[:,0]*7+pos[:,2]*3.13)
        attrs['rgb']=(col*stain[:,None]).ravel()
    me=bpy.data.meshes.new(item['type']+'_'+str(i))
    me.vertices.add(len(pos))
    me.vertices.foreach_set('co',np.ascontiguousarray(pos[:,[0,2,1]]*[1,-1,1],dtype='f').ravel())
    me.loops.add(idx.size);me.polygons.add(len(idx))
    me.loops.foreach_set('vertex_index',np.ascontiguousarray(idx,dtype='i').ravel())
    me.polygons.foreach_set('loop_start',np.arange(0,idx.size,3,dtype='i'))
    me.update(calc_edges=True)
    pts=np.empty_like(pos)
    me.vertices.foreach_get('co',pts.ravel())
    attrs['pos']=np.ascontiguousarray(pts[:,[0,2,1]]*[1,1,-1],dtype='f').ravel()
    faces=np.empty(len(me.loops),dtype='i')
    me.loops.foreach_get('vertex_index',faces)
    attrs['idx']=faces
    item['start']=output.tell()
    item['attrs']={}
    for key,array in attrs.items():
        output.write(array.astype('<i4' if key=='idx' else '<f4',copy=False).tobytes())
        item['attrs'][key]=array.size
    bpy.data.meshes.remove(me)
    catalog['meshes'].append(item)
    return len(catalog['meshes'])-1
for section in catalog['sections'].values():
    for node in section:
        i=node['id']
        if i<0:continue
        if i not in processed:processed[i]=rebuild(i)
        node['id']=processed[i]
output.close()
(dst/'mesh.json').write_text(json.dumps(catalog,separators=(',',':')))
for name in ('branches.png','lettering.png','actors.bin','actors.json','Tailor.png'):
    shutil.copyfile(raw/name,dst/name)
print('District ready',len(processed))
