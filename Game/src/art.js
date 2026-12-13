import * as T from 'three'
import {RoundedBoxGeometry} from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'
import {finish} from './finish'
export {T}
export const paint=finish('paint'),glass=finish('window'),cloth=finish('cotton'),road=finish('road')
export const pi=Math.PI, tau=2*pi, {sin,cos,abs,round,hypot}=Math, V=(...args)=>new T.Vector3(...args)
export const clamp=(v,l=0,h=1)=>Math.min(h,Math.max(l,v))
let seed=1113
export const rng=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296), pick=arr=>arr[Math.floor(rng()*arr.length)]
export const scene=new T.Scene()
export function group(p,x=0,y=0,z=0,a=0){
 const g=new T.Group();g.position.set(x,y,z);g.rotation.y=a;p.add(g);return g
}
export function canvas(w,h){
 const c=document.createElement('canvas');c.width=w;c.height=h;return c.getContext('2d')
}
export function texture(ctx){
 const t=new T.CanvasTexture(ctx.canvas);t.colorSpace=T.SRGBColorSpace;t.anisotropy=4;return t
}
// Draw shop signs, decals and road furniture from a shared texture atlas.
const sheet=canvas(2048,4096), atlas=texture(sheet),tiles=new Map()
export const graphic=new T.MeshLambertMaterial({map:atlas,vertexColors:true,alphaTest:.35,side:T.DoubleSide})
const solid=finish('stone')
export const lettering=sheet.canvas
export function label(key,draw){
 if(tiles.has(key)) return tiles.get(key)
 let i=tiles.size,x=(i%4)*512,y=(i>>2)*128
 sheet.save();sheet.translate(x,y);sheet.beginPath();sheet.rect(0,0,512,128);sheet.clip();draw(sheet);sheet.restore()
 atlas.needsUpdate=true
 const geo=new T.PlaneGeometry(1,1,14,2),uv=geo.attributes.uv
 for(let j=0;j<uv.count;j++)uv.setXY(j,(x+2+uv.getX(j)*508)/2048,1-(y+2+(1-uv.getY(j))*124)/4096)
 tiles.set(key,geo);return geo
}
export function sign(key,bg,fg,line,hindi='',font='Sign'){
 return label(key,c=>{
 c.fillStyle=bg;c.fillRect(0,0,512,128);c.fillStyle=fg;c.strokeStyle=fg;c.lineWidth=3;c.strokeRect(7,7,498,114)
 c.textAlign='center';c.font=(hindi?78:103)+'px '+font;c.fillText(line,256,hindi?112:101,475)
 if(hindi){c.font='40px Hindi';c.fillText(hindi,256,46,480)}
 })
}
const cube=new T.BoxGeometry(), geoCache=new Map(),colors=new Map()
const tempV=V(),rot=new T.Quaternion(),mat=new T.Matrix4(),nmat=new T.Matrix3()
function cached(key,f){if(!geoCache.has(key))geoCache.set(key,f());return geoCache.get(key)}
// A batch is built in local space and submitted in at most two draw calls.
export class Batch{
 constructor(material=solid){this.material=material;this.parts=[0,1].map(()=>({position:[],normal:[],color:[],uv:[],index:[]}));this.basis=new T.Matrix4()}
 at(x,y,z,a,fn){
  const old=this.basis;this.basis=old.clone().multiply(new T.Matrix4().makeRotationY(a).setPosition(x,y,z));fn();this.basis=old
 }
 add(g,c,x,y,z,w,h,d,rx=0,ry=0,rz=0,s=0){
  const b=this.parts[s],attrs=g.attributes,o=b.position.length/3
  if(!colors.has(c))colors.set(c,new T.Color(c))
  const col=colors.get(c)
  if(rx?.isQuaternion)rot.copy(rx);else rot.setFromEuler(new T.Euler(rx,ry,rz,'YXZ'))
  mat.compose(tempV.set(x,y,z),rot,V(w,h,d)).premultiply(this.basis)
  nmat.getNormalMatrix(mat)
  for(let i=0;i<attrs.position.count;i++){
   tempV.fromBufferAttribute(attrs.position,i).applyMatrix4(mat);b.position.push(tempV.x,tempV.y,tempV.z)
   tempV.fromBufferAttribute(attrs.normal,i).applyNormalMatrix(nmat);b.normal.push(tempV.x,tempV.y,tempV.z)
   b.color.push(col.r,col.g,col.b)
   if(s)b.uv.push(attrs.uv.getX(i),attrs.uv.getY(i))
  }
  if(g.index){for(const i of g.index.array)b.index.push(i+o)}else for(let i=0;i<attrs.position.count;i++)b.index.push(o+i)
 }
 soft(c,x,y,z,w,h,d,r=.12,rx,ry,rz){
  const g=cached('s'+r,()=>new RoundedBoxGeometry(1,1,1,2,r))
  this.add(g,c,x,y,z,w,h,d,rx,ry,rz)
 }
 // Smooth swept sections around a vertical axis. Each row gives y, radii, center x/z.
 form(c,rows,n=20,variation=0,drape=null){
  const g=new T.BufferGeometry(),p=[],idx=[]
  for(let i=0;i<rows.length;i++){
   const [y,w,d,x=0,z=0,power=1]=rows[i]
   const sp=t=>Math.sign(t)*Math.pow(Math.abs(t),power)
   for(let j=0;j<n;j++){
    const a=tau*j/n,l=1+variation*sin(i*1.96+j*.79)*cos(j*2.5+i)
    const [radial,vertical]=drape?drape(y,a,i):[0,0]
    p.push(x+(w+radial)*sp(sin(a))*l,y+vertical,z+(d+radial)*sp(cos(a))*l)
    const v=j+i*n,k=(j+1)%n+i*n
    if(i)idx.push(v-n,k-n,v,k-n,k,v)
   }
  }
  for(let j=1;j<n-1;j++){
   const top=(rows.length-1)*n
   idx.push(0,j+1,j,top,top+j,top+j+1)
  }
  g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setIndex(idx);g.computeVertexNormals()
  this.add(g,c,0,0,0,1,1,1)
 }
 box(c,x,y,z,w,h,d,rx,ry,rz){
  const u=Math.ceil(w/2.8),v=Math.ceil(d/2.8)
  const shape=u>1||v>1?cached('grid'+u+':'+v,()=>new T.BoxGeometry(1,1,1,u,1,v)):cube
  this.add(shape,c,x,y,z,w,h,d,rx,ry,rz)
 }
 tube(c,x,y,z,r,h,count=8,top=1,rx=0,ry=0,rz=0){
  const g=cached('t'+count+'_'+top,()=>new T.CylinderGeometry(top,1,1,count))
  this.add(g,c,x,y,z,r,h,r,rx,ry,rz)
 }
 ball(c,x,y,z,w,h=w,d=w,n=0,rx,ry,rz){this.add(cached('b'+n,()=>new T.SphereGeometry(1,6+n*4,4+n*3)),c,x,y,z,w,h,d,rx,ry,rz)}
 line(c,a,b,r,n=5,top=1){
  let l=V(...a),m=V(...b).sub(l),len=m.length();l.addScaledVector(m,.5)
  this.tube(c,l.x,l.y,l.z,r,len,n,top,new T.Quaternion().setFromUnitVectors(V(0,1,0),m.normalize()))
 }
 decal(g,x,y,z,w,h,ry=0,rx=0){this.add(g,0xffffff,x,y,z,w,h,1,rx,ry,0,1)}
 finish(p,...pos){
  const obj=group(p,...pos)
  this.parts.forEach((b,i)=>{
   if(!b.index.length)return
   let g=new T.BufferGeometry()
   for(const attr of ['position','normal','color','uv'])if(b[attr].length)g.setAttribute(attr,new T.Float32BufferAttribute(b[attr],attr==='uv'?2:3))
   g.setIndex(b.index)
   const mesh=new T.Mesh(g,i?graphic:this.material)
   mesh.castShadow=!i;mesh.receiveShadow=true;obj.add(mesh)
  })
  this.parts=null;return obj
 }
}
const shade=canvas(128,128),gr=shade.createRadialGradient(64,64,1,64,64,64)
gr.addColorStop(0,'rgba(21,12,31,.85)');gr.addColorStop(.52,'rgba(29,13,36,.6)');gr.addColorStop(1,'rgba(28,17,39,0)')
shade.fillStyle=gr;shade.fillRect(0,0,128,128)
const shadowMat=new T.MeshBasicMaterial({map:texture(shade),transparent:true,depthWrite:false})
const flat=new T.PlaneGeometry()
export function shadow(p,w,d,x=0,z=0){
 const s=new T.Mesh(flat,shadowMat);s.scale.set(w,d,1);s.rotation.x=-pi/2;s.position.set(x,.03,z);p.add(s);return s
}
