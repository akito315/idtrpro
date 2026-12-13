// Mesh exported from the included Blender cart with coordinates in millimetres.
import parts from './cart.json'
import {T,Batch,scene,sign,pi,group} from './art'

import {finish} from './finish'
export const kiosks=[]
export function market(){
 const cart=new Batch(finish('metal'))
 for(const [color,p,faces] of parts){
  const g=new T.BufferGeometry()
  g.setAttribute('position',new T.Float32BufferAttribute(p.map(q=>q*.001),3))
  g.setIndex(faces);g.computeVertexNormals()
  cart.add(g,color,0,0,0,1,1,1)
 }
 cart.decal(sign('chaiCart','#284a42','#ebce92','CHAI  •  ₹ 15','चाय'),0,.861,.444,1.389,.253)
 const prototype=cart.finish(new T.Group());prototype.name='Chai · Blender'
 return prototype
}
