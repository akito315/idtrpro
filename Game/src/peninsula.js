import {V} from './art'
export const street=(x,z,out=V())=>out.set(x,0,z)
export const survey=street
export const ground=()=>0
export function place(model,u,v,heading=0,level=0){
 model.position.set(u,level,v);model.rotation.y=heading;return model
}
