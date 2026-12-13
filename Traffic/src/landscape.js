import {night} from './finish'
import {T,group,Batch,pi,cos,sin,rng,pick,V,scene,glass} from './art'
function instance(root,key,build,x,y,z,rot){
 const obj=group(root,x,y,z,rot);build(obj);return obj
}
const plants=[0x374921,0x3e5a2b,0x727628,0x4d632b,0x2a522e,0x2b4f34]
const bin=[0x212224,0x303332,0x272728,0x656055,0x524d42,0x928571]
function leaves(root,blades){
 const p=[],col=[]
 const c=new T.Color()
 function vertex(v,f){p.push(...v);col.push(c.r*f,c.g*f,c.b*f)}
 for(let [a,b,d,w,color] of blades){
  c.set(color)
  const mid=b.clone().lerp(a,.5),wing=V().crossVectors(b.clone().sub(a),d).normalize().multiplyScalar(w)
  const l=mid.clone().add(wing),r=mid.clone().sub(wing)
  mid.addScaledVector(d,w*.42)
  for(let [u,v,f] of [[a,l,.64],[l,b,.92],[b,r,1.18],[r,a,.76]]){vertex(u,f);vertex(v,f);vertex(mid,f)}
 }
 const geom=new T.BufferGeometry()
 geom.setAttribute('position',new T.Float32BufferAttribute(p,3))
 geom.setAttribute('color',new T.Float32BufferAttribute(col,3));geom.computeVertexNormals()
 const m=new T.Mesh(geom,new T.MeshLambertMaterial({side:T.DoubleSide,vertexColors:true}))
 m.material.name='Foliage';m.castShadow=m.receiveShadow=true;root.add(m)
}
export function palm(root,x,z,h){
 instance(root,'Coconut palm '+Math.floor(rng()*3),o=>{
  const b=new Batch(),blades=[],lean=rng()*1.18-.59
  for(let k=0;k<16;k++){
   const at=t=>[lean*sin(t*.092),t*.527,0]
   b.line(pick([0x6a5140,0x715949,0x5b493b]),at(k),at(k+1),.214-.0056*k,8,.89)
  }
  for(let k=0;k<18;k++){
   const a=k*2.4,L=2.67+1.411*rng(),s=sin(a),c=cos(a)
   const at=t=>V(lean+L*t*s,8.17+L*(t*(.74+.24*(k%4))-1.003*t*t),L*t*c)
   for(let j=0;j<5;j++)b.line(0x68572b,at(j/5).toArray(),at((j+1)/5).toArray(),.048-.008*j,4,.8)
   const color=pick(plants)
   for(let j=1;j<18;j++)for(let i of [-1,1]){
    const t=j/18,start=at(t),len=(.382+.482*sin(t*pi))*(.88+rng()*.27)
    const end=start.clone().add(V(s*.272+i*c*len*.73,-len*(.55+t*.46),c*.272-i*s*len*.73))
    blades.push([start,end,V(0,1,0),.105,color])
   }
  }
  for(let k=0;k<6;k++)b.ball(0x6c6625,lean+.212*sin(k),8.118+.127*cos(k*2),.229*cos(k),.136,.182,.137)
  leaves(o,blades);b.finish(o)
 },x,0,z,rng()*6).scale.y=h/8.2
}
export function skyline(){
 const b=new Batch()
 for(let i=0;i<4;i++)b.at(0,0,0,i*pi/2,()=>{
  for(let j=0;j<27;j++){
   let x=(j-13)*16.7+rng()*7,w=8+rng()*14,h=17+Math.pow(rng(),1.62)*67,z=-195-rng()*37
   const concrete=pick([0x726864,0x969189,0x979084,0xabb0b7])
   b.box(0x42505a,x,h*.5,z,w,h,11)
   for(let k=1;k<h;k+=3.506)b.box(concrete,x,k,z,w+.65,.61,11.66)
   for(let k=0;k<6;k++)b.box(concrete,x+(k/5-.5)*w,h*.5,z,.36,h,11.47)
   b.box(concrete,x,h,z,w+.78,1.18,11.511)
   b.box(0x675950,x,h+1.292,z,w*.655,2.084,7)
   b.tube(0x726660,x,h+3.178,z,.105,5.96)
  }
 })
 const distant=b.finish(scene);distant.name='Mumbai skyline'
 distant.children[0].castShadow=false
 const sky=new T.Mesh(new T.SphereGeometry(410,42,32),new T.ShaderMaterial({
 uniforms:{night},side:T.BackSide,depthWrite:false,vertexShader:`varying vec3 dir;
 void main(){dir=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}`,
 fragmentShader:`
 varying vec3 dir;
 uniform float night;
 float hash(vec2 v){return fract(sin(dot(v,vec2(32.237,18.198)))*41227.764);}
 float n(vec2 v){
  vec2 a=floor(v),f=fract(v);f=f*f*(3.-2.*f);
  return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1)),f.x),f.y);
 }
 void main(){
  vec3 v=normalize(dir);
  float d=distance(v,normalize(vec3(-.18,.235,-1.)));
  vec3 c=mix(vec3(.82,.688,.543),vec3(.066,.257,.442),smoothstep(.012,.639,v.y));
  vec2 uv=v.xz/(max(.01,v.y)+.053)*3.;
  float cloud=n(uv)*.49+n(2.3*uv)*.21+n(6.*uv)*.139+n(11.61*uv)*.086+n(24.*uv)*.05+n(51.*uv)*.025;
  c=mix(c,vec3(.938,.829,.722),.81*smoothstep(.445,.727,cloud));
  c+=vec3(.76,.427,.143)*exp(-6.3*d);
  c+=vec3(1.,.823,.591)*exp(-18.*d);
  c=mix(c,vec3(1.,1.,.86),1.-smoothstep(.035,.037,d));
  vec3 dusk=mix(vec3(.095,.081,.079),vec3(.005,.012,.033),smoothstep(-.07,.39,v.y));
  c=mix(c,dusk*(.65+cloud*.52),smoothstep(.0,.88,night));
  gl_FragColor=vec4(c,1.);
  #include <colorspace_fragment>
 }`}))
 sky.name='Procedural sky';sky.renderOrder=-10;scene.add(sky)
 return {sky,distant}
}
