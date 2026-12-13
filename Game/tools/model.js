import {onFoot} from '../src/locomotion'
import {street,place,ground} from '../src/peninsula'
import {V,scene,lettering} from '../src/art'
import {human} from '../src/people'
import {city} from '../src/city'
import {auto,car} from '../src/models'
async function generate(){
 await Promise.all(['Hindi','Sign','Title','Stats'].map(f=>document.fonts.load('36px '+f)))
 const hero=human(scene);hero.name='Traveller';const pos=street(-2.42,37);const walk=onFoot(hero,pos,()=>true,ground);walk.reset(-.171)
 city()
 const r=auto(scene)
 place(r,-.314,35.763,.236)
 const taxi=car(scene,0x10121d)
 place(taxi,-6.679,14.25,-.027)
 for(const [x,z,k] of [[-7.94,25,1],[7.95,24,2],[-7.92,9,2],[-7.92,-20,1]]){
  const p=human(scene,k);place(p,x,z,k===1?3.1:.13);p.walk(.11,1.46)
 }
 for(let x of [-128,-64,0,64,128])for(let z of [-96,-32,32,96]){
  if(!x&&z===32)continue
  const a=(x+z+32)%128?car(scene,0xd6cdb8):auto(scene)
  place(a,x-6.42,z+2)
 }
 scene.updateMatrixWorld(true)
 const meshes=[],objects=[],lookup=new Map()
 let verts=0,faces=0
 const visit=(n,head='Street',part='Road')=>{
  if(n.name)part=n.name
  if(n.parent===scene)head=n.name||'Infrastructure'
  if(n.isMesh&&n.name!=='Procedural sky'&&!n.material.transparent){
   let g=n.geometry
   if(!lookup.has(g)){
    let attrs={},arrays=[]
    for(let [k,a] of Object.entries({pos:g.attributes.position,normal:g.attributes.normal,rgb:g.attributes.color,uv:g.attributes.uv,idx:g.index})){
     if(!a)continue
     let d=k==='idx'?new Uint32Array(a.array):new Float32Array(a.array)
     attrs[k]=d.length
     arrays.push(new Uint8Array(d.buffer))
    }
    let buf=new Uint8Array(arrays.reduce((s,b)=>s+b.length,0)),i=0
    for(let ar of arrays){buf.set(ar,i);i+=ar.length}
    verts+=attrs.pos/3;faces+=(attrs.idx||attrs.pos/3)/3
    lookup.set(g,meshes.length)
    meshes.push({type:n.material.map?'Lettering':n.material.name||'Stone',attrs,buf})
   }
   objects.push([head,part,lookup.get(g),n.matrixWorld.elements])
  }
  for(let c of n.children)visit(c,head,part)
 }
 visit(scene)
 let top=0
 const manifest=meshes.map(({type,attrs,buf})=>{
  let start=top;top+=buf.length;return {type,attrs,start}
 })
 let bytes=new Uint8Array(top)
 meshes.forEach(({buf},i)=>bytes.set(buf,manifest[i].start))
 window.getChunk=(n)=>{
  const chunk=bytes.subarray(n,n+524288)
  let str=''
  for(let i=0;i<chunk.length;i+=8192)str+=String.fromCharCode(...chunk.subarray(i,i+8192))
  return btoa(str)
 }
 const poses=[]
 for(let i=0;i<145;i++){
  if(i===88)walk.jump()
  if(i)for(let k=0;k<5;k++)walk.step(1/120,i>9&&i<129?1:0,0,0,i>=68&&i<114,i<43)
  hero.updateMatrixWorld(true)
  const frame=[]
  hero.traverse(n=>{if(n.isMesh&&!n.material.transparent)frame.push(n.matrixWorld.elements.slice())})
  poses.push(frame)
 }
 window.modelData={meshes:manifest,objects,verts,faces,top,poses}
 window.atlas=lettering.toDataURL('image/png')
}
generate()
