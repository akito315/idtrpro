import {night} from './finish'
import {T,group,Batch,pi,cos,sin,rng,pick,V,scene,glass} from './art'
import {instance} from './architecture'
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
export function garden(root,x,z,a,y){
 instance(root,'Hibiscus',o=>{
  const blades=[],b=new Batch()
  b.box(0x796953,0,.206,0,3.935,.408,.717)
  b.box(0xb9a78a,0,.437,0,4.021,.069,.781)
  for(let j=0;j<320;j++){
   const start=V((rng()-.5)*3.728,.414+rng()*.222,(rng()-.5)*.48)
   const end=start.clone().add(V((rng()-.5)*.618,.183+rng()*.512,(rng()-.5)*.615))
   blades.push([start,end,V(0,1,0),.072,pick(plants)])
   if(j%11===0)b.ball(pick([0xc44546,0xdd6238,0xcb7929]),end.x,end.y,end.z,.053,.046,.053)
  }
  b.finish(o);leaves(o,blades)
 },x,y,z,a)
}
export function debris(root,x,z,a){
 const kind=Math.floor(rng()*11)
 const piece=instance(root,'Scrap '+kind,o=>{
  const b=new Batch()
  for(let n=0;n<kind%7;n++){
   let w=.127+rng()*.176,xx=(rng()-.5)*2.682,zz=rng()*.482-.241
   const color=pick(bin)
   b.ball(color,xx,w*.81,zz,w,w*1.04,w*.76,1,.218,rng()*2,.29)
   b.tube(color,xx,w*1.76,zz,w*.344,w*.711,7,.37)
   b.tube(color,xx,w*2.136,zz,w*.091,w*.238,6,2.66)
  }
  for(let n=0;n<19+kind*3;n++){
   let x=(rng()-.5)*3.486,z=(rng()-.5)*1.258
   b.box(pick([0xbda37b,0x91422b,0x9a643d,0x635444,0x957b66,0x302d2a,0x414c57]),x,.014+rng()*.028,z,.083+rng()*.187,.006+rng()*.035,.136,rng()*.188,rng()*5,rng()*.275)
  }
  for(let j=0;j<3+kind;j++)b.tube(pick([0x6c8089,0xb68d56,0x785f4a,0x266168]),(rng()-.5)*3.286,.044+rng()*.037,rng()*.938-.469,.052,.251,6,.56,1.279,rng()*3)
  if(kind===2||kind===6){
   for(let p=0;p<2;p++)for(let j=0;j<3;j++){
    const y=.08+p*.331+j*.113
    for(let i of [-1,1]){
     b.box(0x735733,-.86,y,.227*i,.655,.093,.039)
     b.box(0x886443,-.86+i*.31,y,0,.039,.093,.419)
    }
   }
  }else if(kind===9){
   for(let j=0;j<4;j++)b.tube(0x252322,-.994,.099+j*.174,.294,.172,14)
  }else if(kind===1||kind===7){
   b.tube(0x743d26,-1.308,.428,0,.294,.848,16)
   for(let n of [.124,.521,.819])b.tube(0x492c22,-1.308,n,0,.307,.027,16)
  }else if(kind===4||kind===8){
   for(let j=0;j<5;j++)b.box(0x676458,-.713+j*.458,.089+j*.019,0,.604,.062,.496,.11,rng()-.5)
  }
  b.finish(o)
 },x,.036,z,a)
 piece.scale.set(.65+rng()*.62,.76+rng()*.36,.87+rng()*.113)
}
export function skyline(){
 const b=new Batch(),windows=new Batch(glass)
 for(let i=0;i<4;i++)b.at(0,0,0,i*pi/2,()=>{
  windows.at(0,0,0,i*pi/2,()=>{for(let j=0;j<27;j++){
   let x=(j-13)*16.7+rng()*7,w=8+rng()*14,h=17+Math.pow(rng(),1.62)*67,z=-195-rng()*37
   const concrete=pick([0x726864,0x969189,0x979084,0xabb0b7])
   windows.box(0x42505a,x,h*.5,z,w,h,11)
   if(j%5===2){
    windows.box(0x3f5355,x+w*.18,h*1.055,z,w*.64,h*.251,9.76)
    b.box(concrete,x+w*.18,h*1.18,z,w*.69,1.069,10.01)
   }else if(j%3===0){
    for(let i=0;i<4;i++)b.box(concrete,x,h+i*1.12,z,w+.6-i*1.3,1.19,11.66-i)
   }
   for(let k=1;k<h;k+=3.506)b.box(concrete,x,k,z,w+.65,.61,11.66)
   for(let k=0;k<6;k++)b.box(concrete,x+(k/5-.5)*w,h*.5,z,.36,h,11.47)
   b.box(concrete,x,h,z,w+.78,1.18,11.511)
   b.box(0x675950,x,h+1.292,z,w*.655,2.084,7)
   b.tube(0x726660,x,h+3.178,z,.105,5.96)
  }})
 })
 windows.finish(scene).children[0].castShadow=false;const distant=b.finish(scene);distant.name='Mumbai skyline'
 distant.children[0].castShadow=false
 const ocean=new T.Mesh(new T.PlaneGeometry(590,590),glass.clone())
 ocean.material.vertexColors=false;ocean.material.color.set(0x42636e)
 ocean.rotation.x=-pi/2;ocean.position.y=-.496;ocean.name='Arabian Sea';scene.add(ocean)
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
  float d=distance(v,normalize(vec3(-.208,.358,-1.)));
  vec3 c=mix(vec3(.82,.688,.543),vec3(.066,.257,.442),smoothstep(.012,.639,v.y));
  vec2 uv=v.xz/(max(.01,v.y)+.053)*3.;
  float cloud=n(uv)*.49+n(2.3*uv)*.21+n(6.*uv)*.139+n(11.61*uv)*.086+n(24.*uv)*.05+n(51.*uv)*.025;
  c=mix(c,vec3(.938,.829,.722),.81*smoothstep(.445,.727,cloud));
  c+=vec3(.76,.427,.143)*exp(-6.3*d);
  c+=vec3(1.,.823,.591)*exp(-18.*d);
  c=mix(c,vec3(1.,1.,.86),1.-smoothstep(.035,.037,d));
  vec3 dusk=mix(vec3(.095,.081,.079),vec3(.005,.012,.033),smoothstep(-.07,.39,v.y));
  c=mix(c,dusk*(.65+cloud*.52),smoothstep(.0,.88,night));
  c+=vec3(.27,.31,.34)*smoothstep(.7,1.,night)*(1.-smoothstep(.008,.011,d));
  gl_FragColor=vec4(c,1.);
  #include <colorspace_fragment>
 }`}))
 sky.name='Procedural sky';sky.renderOrder=-10;scene.add(sky)
 return sky
}
