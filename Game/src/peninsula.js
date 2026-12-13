import {T,V,cos,sin,pi} from './art'

// Two invertible bends from the original survey coordinates onto the peninsula.
// The same equations drive the road surface, buildings, traffic, map and collisions.
const width=v=>1-.33*((v-5)/154)**2
const bay=v=>.074*(v-30)+14*(1-cos((v-24)*.021))-6.4*(1-cos((v-33)*.012))
const length=x=>1-.164*(x/150)**2
const inlet=x=>12.6*(sin((x-46)*.0305)+sin(46*.0305))-.102*x
export function street(u,v,out=V()){
 const x=u*width(v)+bay(v)
 return out.set(x,0,v*length(x)+inlet(x))
}
export function survey(x,z,out=V()){
 const v=(z-inlet(x))/length(x)
 return out.set((x-bay(v))/width(v),0,v)
}
export function bearing(u,v,a){
 const p=street(u,v),q=street(u+sin(a)*.1,v+cos(a)*.1)
 return Math.atan2(q.x-p.x,q.z-p.z)
}
export function place(model,u,v,heading=0,level=0){
 street(u,v,model.position);model.position.y=level
 model.rotation.y=bearing(u,v,heading)
 return model
}
export const gardens=[[16,-48],[48,-16]]
export const park=(u,v)=>u>0&&u<64&&v<0&&v>-64
export const gardenHit=(u,v,margin)=>gardens.some(([x,z])=>Math.hypot(u-x,v-z)<8.96+margin)
export function ground(x,z){
 const p=survey(x,z)
 if(park(p.x,p.z))return 0
 return Math.abs(p.x-64*Math.round(p.x/64))>8&&Math.abs(p.z-64*Math.round(p.z/64))>8?(p.x>64?.036:.159):0
}

export function fitDistrict(root){
 root.updateMatrixWorld(true)
 const inverse=new T.Matrix4(),p=V(),n=V(),r=V(),temp=V()
 function fit(obj){
  if(/^(Coconut palm|Scrap |Hibiscus)/.test(obj.name)){
   obj.getWorldPosition(p)
   street(p.x,p.z,r);r.y=p.y
   obj.position.copy(r.applyMatrix4(inverse.copy(obj.parent.matrixWorld).invert()))
   obj.updateMatrix()
   return
  }
  if(obj.isMesh){
   // Keep shared UVs, indices and tints. Only the positions and outward
   // normals differ between instances at distinct bends of the coast.
   const g=obj.geometry,h=new T.BufferGeometry()
   h.index=g.index
   for(const key in g.attributes)h.setAttribute(key,g.attributes[key])
   const points=g.attributes.position.clone(),normals=g.attributes.normal.clone()
   const matrix=obj.matrixWorld
   inverse.copy(matrix).invert()
   const normalMat=new T.Matrix3().getNormalMatrix(matrix)
   const restore=new T.Matrix3().setFromMatrix4(matrix).transpose()
   for(let j=0;j<points.count;j++){
    p.fromBufferAttribute(points,j).applyMatrix4(matrix)
    street(p.x,p.z,r);r.y=p.y
    // Apply the inverse-transpose Jacobian to retain correct lighting.
    n.fromBufferAttribute(normals,j).applyMatrix3(normalMat)
    const xs=width(p.z),zs=length(r.x)
    const dx=-.66*(p.z-5)*p.x/154**2+.074+.294*sin((p.z-24)*.021)-.0768*sin((p.z-33)*.012)
    const dz=-.328*r.x*p.z/150**2+.3843*cos((r.x-46)*.0305)-.102
    const nz=(n.z-dx*n.x/xs)/zs
    temp.set(n.x/xs-dz*nz,n.y,nz).applyMatrix3(restore).normalize()
    r.applyMatrix4(inverse)
    points.setXYZ(j,r.x,r.y,r.z);normals.setXYZ(j,temp.x,temp.y,temp.z)
   }
   h.setAttribute('position',points);h.setAttribute('normal',normals);obj.geometry=h
  }
  for(const child of obj.children)fit(child)
 }
 fit(root)
 root.updateMatrixWorld(true)
}
