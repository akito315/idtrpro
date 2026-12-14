import {plant,ghats} from "./botany"
// Offline art build. Generates only mesh data, poses, road nodes and painted sign atlas.
// Nothing from the JS runtime is shipped inside the native game.
import {T,group,scene,lettering,pi} from '../Game/src/art'
import {city,lampPoints,blocks} from '../Game/src/city'
import {human} from '../Game/src/people'
import {build} from '../Game/src/commute'
import {cow,cruiser} from '../Game/src/fleet'
import {car} from '../Game/src/models'
import {eventView} from '../Game/src/eventView'
import {kiosks} from '../Game/src/market'
import {nodes,roads,solids,lots,green,rivers,stamps,films} from '../Game/src/atlas.mjs'
import {nativeDetail} from './remodel'
async function extract(){
 await Promise.all(['Hindi','Sign','Title','Stats'].map(f=>document.fonts.load('36px '+f)))
 globalThis.nativeStands=[]
 const sky=city()
 nativeDetail()
 plant(globalThis.nativeStands)
 const meshes=[],sections={},lookup=new Map()
 let total=0,verts=0,faces=0
 function ref(m){
  const g=m.geometry
  if(lookup.has(g))return lookup.get(g)
  const attrs={},arrays=[]
  for(const [k,a] of Object.entries({pos:g.attributes.position,normal:g.attributes.normal,rgb:g.attributes.color,uv:g.attributes.uv,idx:g.index})){
   if(!a)continue
   const d=k==='idx'?new Uint32Array(a.array):new Float32Array(a.array)
   attrs[k]=d.length;arrays.push(new Uint8Array(d.buffer))
  }
  verts+=attrs.pos/3;faces+=(attrs.idx||attrs.pos/3)/3
  const id=meshes.length;lookup.set(g,id)
  const type=m.material.map?'sign':m.material.name||'stone'
  meshes.push({type,attrs,start:total,arrays})
  total+=arrays.reduce((n,a)=>n+a.length,0)
  return id
 }
 function section(name,object,rig=false){
  const data=sections[name]=[]
  object.updateMatrixWorld(true)
  function visit(n,parent=-1,override=''){
   if(n.isLight||n.material?.transparent||n.name==='Procedural sky'||n.name==='Arabian Sea')return
   if(n.name.startsWith('Mithi'))override='water'
   if(n.isMesh&&!n.geometry.attributes.color&&!n.material.map&&!override)override='grass'
   const handle=rig&&(n.bone||n===object)
   let owner=parent
   if(n.isMesh||handle){
    const m=n.matrixWorld.clone()
    if(parent>=0)m.premultiply(data[parent].world.clone().invert())
    owner=data.length
    data.push({name:n.bone||'',m:m.elements.map(v=>+v.toFixed(6)),parent,id:n.isMesh?ref(n):-1,override,world:n.matrixWorld})
   }
   for(let c of n.children)visit(c,owner,override)
  }
  visit(object)
  for(const d of data)delete d.world
 }
 const carts=kiosks.map(k=>[k.position.x,k.position.z,k.rotation.y])
 for(const k of kiosks)k.removeFromParent()
 kiosks[0].position.set(0,0,0);kiosks[0].rotation.set(0,0,0)
 section('cart',kiosks[0])
 section('city',scene)
 section("riverfront",ghats())
 for(const name of ['auto','taxi','truck','cycle','bike'])section(name,build(name))
 for(let i=0;i<9;i++){
  const b=human(scene,i),rig=b.rig
  b.bone='root'
  for(let key of ['body','chest','neck','bag'])if(rig[key])rig[key].bone=key
  for(let key of ['legs','arms'])rig[key].forEach((limbs,i)=>{
   for(let [k,obj] of Object.entries(limbs))if(obj)obj.bone=k+i
  })
  section('man'+i,b,true)
 }
 const ox=group(scene);cow(ox,0);section('cow',ox)
 section('police',cruiser(scene,'car',car,human).obj)
 const train=eventView('train',sky).scene
 const pieces=train.children.filter(n=>n.isGroup&&!n.rig)
 section('coach',pieces[0]);section('coachGlass',pieces[1])
 pieces.slice(2).forEach((ob,j)=>section('tracks'+j,ob))
 const snack=eventView('food',sky).scene
 for(const o of [...snack.children])if(o.rig||o.isMesh)snack.remove(o)
 section('snack',snack)
 const water=eventView('jet',sky).scene.children.filter(n=>n.isGroup)
 const boat=water[0];boat.remove(boat.children[0]);section('jet',boat)
 water.slice(1,9).forEach((ob,i)=>section('ghat'+i,ob))
 section('palace',water[9])
 let top=0
 const bytes=new Uint8Array(total)
 for(const mesh of meshes){
  for(let a of mesh.arrays){bytes.set(a,top);top+=a.length}
  delete mesh.arrays
 }
 window.getChunk=n=>{
  const chunk=bytes.subarray(n,n+524288)
  let str=''
  for(let i=0;i<chunk.length;i+=8192)str+=String.fromCharCode(...chunk.subarray(i,i+8192))
  return btoa(str)
 }
 const plan={nodes,roads,solids,green,rivers,stamps,films,carts,lots,lamps:lampPoints.map(p=>p.toArray())}
 window.atlas=lettering.toDataURL()
 window.modelData={meshes,sections,plan,verts,faces,top,objects:[]}
}
extract()
