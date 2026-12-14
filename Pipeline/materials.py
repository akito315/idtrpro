"""Download CC0 texture maps from the official Poly Haven catalog for offline use."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import hashlib,json,subprocess,time
root=Path(__file__).resolve().parents[1]/'Godot'/'art'
sources={'stucco':'blue_plaster_weathered','brick':'red_brick_plaster_patch_02','paint':'damaged_plaster','asphalt':'asphalt_02','tin':'rusty_corrugated_iron','clad':'concrete_tile_facade','dust':'concrete_floor_worn_02','wood':'wood_planks_grey','grass':'brown_mud_leaves_01'}
def get(url):
 return subprocess.check_output(['curl','--retry','2','-fsSL','-A','IndiaTravelSimulator/0.7 (CC0 asset import)','--max-time','50',url])
def material(p):
 name,asset=p
 try:
  info=json.loads(get('https://api.polyhaven.com/files/'+asset))
  for kind,out in [('Diffuse','color'),('nor_gl','normal'),('arm','arm')]:
   if kind not in info:print('missing',asset,kind,list(info)[:12],flush=True);continue
   data=info[kind]['1k']['jpg']
   dest=root/(name+'_'+out+'.jpg')
   raw=dest.read_bytes() if dest.exists() else get(data['url'])
   assert hashlib.md5(raw).hexdigest()==data['md5'],asset
   dest.write_bytes(raw)
   print(dest.name,len(raw),flush=True)
 except Exception as e:print(asset,str(e),flush=True)
if __name__=='__main__':
 with ThreadPoolExecutor(4) as pool:list(pool.map(material,sources.items()))
