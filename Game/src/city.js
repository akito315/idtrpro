import {market} from './market'
import {fitDistrict,gardens} from './peninsula'
import {finish} from './finish'
const marble=finish('marble')
import {T,scene,sign,Batch,V,group,rng,pick,pi,tau,sin,cos,round,abs,road} from './art.js'
import {quarter} from './architecture.js'
import {skyline,debris,palm,garden} from './landscape.js'
const dark=0x312b2a,cream=0xc5b8a6,iron=0x483f3a,black=0x242322,gold=0x8e7145
const colors=[0xbc461c,0xf3b740,0xa63b21,0x1c7565,0xe9d287]
const sides=[-1,1]
export const blocks=[]
function wires(b,x,z,east){
 b.tube(iron,x,4.01,z,.118,8,9,.627)
 for(let n=0;n<(east?5:2);n++){
  const a=7.96-n*.452
  b.box(dark,x,a,z,.094,.094,1.527)
  for(let i of sides){
   let drop=.838+rng()*1.756
   for(let j=0;j<9;j++){
    const v=t=>[x+t*3.556*i,a-sin(t*pi/9)*drop,z+.31*n]
    b.line(black,v(j),v(j+1),.013+rng()*.009,4)
   }
  }
 }
 if(east){
  b.box(0x535149,x,2.324,z+.183,.414,.6,.279)
  b.box(0x312d24,x,2.413,z+.289,.319,.312,.075)
 }
}
function block(x,z){
 const obj=group(scene,x,0,z),b=new Batch(x<-64?marble:undefined)
 const poor=x>64,rich=x<-64,zone=poor?'Dharavi':rich?'Malabar':'Colaba'
 obj.name=zone+' '+x+' '+z
 const width=poor?20.4:rich?16:20.9
 b.box(poor?0x6c513b:rich?0xa79a88:0x988776,0,-.072,0,48,poor?.21:.463,48)
 for(let i of sides)for(let j of sides)quarter(obj,zone,i*(2.05+width/2),j*(2.05+width/2),width)
 for(let side=0;side<4;side++){
  let angle=side*pi/2
  const along=group(obj,0,0,0,angle)
  along.name='Street furniture'
  b.at(0,0,0,angle,()=>{
   if(!poor){
    for(let j=0;j<40;j++)b.box(j%2?0xbf8e37:0x363632,j*1.2-23.4,.088,23.952,1.196,.197,.171)
    for(let i of sides){
     palm(along,11*i,23.461,7.56+rng()*2.81)
     if(rich){
      palm(along,19*i,21,6.235+rng()*4)
      b.box(0xaba494,i*11,.742,20,17,1.372,.433)
      b.box(0x49463f,i*11,2.07,20,16.93,.067,.098)
      for(let j=0;j<65;j++)b.box(0x47463f,i*(2.613+j*.26),1.698,20,.044,.962,.055)
      // Teak pedestrian gates, set back between limestone gateposts.
      for(let q=0;q<16;q++){
       const tx=i*(6.73+q*.227)
       b.box(q%3?0x604330:0x523729,tx,1.134,20.286,.208,1.931,.105)
      }
      b.box(0xb9935f,i*8.236,1.34,20.373,.046,.668,.092)
      b.box(0xb9935f,i*8.618,1.34,20.373,.046,.668,.092)
      for(let v of [6.416,10.469]){
       b.box(0xad9c83,i*v,1.387,20.22,.486,2.495,.631)
       b.box(0x43372c,i*v,2.62,20.224,.548,.079,.698)
       b.box(0xffedbf,i*v,1.987,20.575,.078,.811,.111)
      }
      b.box(0xa49884,i*2.526,1.28,20.,.61,2.56,.702)
      b.box(0xffedbf,i*2.526,2.294,20.373,.386,.081,.11)
      for(let k=0;k<4;k++){
       if(k!==1)garden(along,(4.41+k*4.063)*i,20.787,0,.16)
       garden(along,i*1.55,k*4.11+4.619,pi/2,.16)
      }
     }
    }
    // Separate pavement slabs, with tree pits and cast drain covers on the kerb.
    for(let j=0;j<32;j++){
     const u=(j-15.5)*1.496
     b.box(0x645b53,u,.16,23.343,.011,.008,1.121)
     if(j%9!==3)continue
     b.box(0x292a28,u,.019,24.365,.79,.029,.383)
     for(let k=0;k<9;k++)b.box(0x514d4a,u-.348+k*.086,.039,24.365,.042,.018,.361)
    }
    for(let j=0;j<11;j++)b.box(0x716653,0,.164,2.8+j*1.81,rich?3.85:4,.009,.023)
    lamp(b,16.1);lamp(b,-16.3)
   }else{
    for(let i of sides){
     b.box(0x282322,i*12,.04,23.637,20,.03,.514)
     b.box(0x766457,i*12,.082,23.954,20,.16,.131)
     b.box(0x42372f,1.387*i,.078,12.41,.125,.16,20.641)
     for(let k=0;k<5;k++){
      if(rng()<.71)debris(along,i*(1.67+.09*rng()),3.94+k*4.088+rng()*1.65,pi/2*i+.18*(rng()-.5))
      if(rng()<.84)debris(along,i*(k*3.97+3.94+rng()),23.047,.236*(rng()-.5))
      let z=3.716+4.104*k+rng()
      // Concrete drainage channel, gaps and short steel grate covers.
      b.box(0x251e19,1.582*i,.042,z-.38,.318,.032,4.008)
      if(rng()>.32)for(let j=0;j<12;j++)b.box(0x645949,1.588*i,.089,z+j*.079,.391,.041,.035)
      if(rng()>.74){
       const clr=pick([0x4d686d,0x685238,0x254367,0x8b6042])
       b.tube(clr,i*1.684,.487,z,.285,.874,18)
       for(let y of [.098,.372,.647,.907])b.tube(0x31302d,i*1.684,y,z,.299,.029,16)
       b.tube(0x222527,i*1.65,.944,z-.12,.049,.023,8)
      }
     }
    }
    for(let k=0;k<6;k++){
     const z=3.279+3.07*k+1.14*rng()
     for(let j=0;j<5;j++){
      let pt=t=>[t*.936-2.341,4.413-.621*cos(k*12.87+z)-sin(t*pi/5)*.629,z+t*.251]
      b.line(black,pt(j),pt(j+1),.015,4)
     }
    }
   }
   if(!rich)wires(b,poor?4.212:7.152,23.353,poor)
  })
 }
 b.finish(obj)
 obj.updateMatrixWorld(true)
 obj.userData.fronts=[];obj.userData.details=[]
 obj.traverse(node=>{
  if(node.name==='Frontage'){
   const normal=V(0,0,1).transformDirection(node.matrixWorld)
   const origin=node.children[0].getWorldPosition(V())
   node.userData={normal,origin,interior:Math.abs((origin.x-x)*normal.x+(origin.z-z)*normal.z)<10}
   obj.userData.fronts.push(node)
  }
  if(/^(Scrap |Hibiscus|Coconut palm)/.test(node.name)){
   node.userData.origin=node.getWorldPosition(V())
   obj.userData.details.push(node)
  }
  node.matrixAutoUpdate=false
 })
 return obj
}
function lamp(b,x){
 b.tube(iron,x,3.556,23.64,.086,7,8,.7)
 b.tube(black,x,.691,23.64,.176,1.25)
 b.line(iron,[x,6.84,23.64],[x,7.496,25.383],.068)
 b.box(iron,x,7.555,25.601,.456,.139,1.061)
 b.box(0xffefbc,x,7.47,25.601,.37,.081,.959)
}
function bunting(b,z){
 const y=x=>6.335+x*x*.014
 for(let i=0;i<32;i++){
  let x=(i-16)*.537
  b.line(dark,[x,y(x),z],[x+.54,y(x+.54),z],.017,4)
  const c=pick(colors)
  b.tube(c,x+.254,y(x+.254)-.289,z,.003,.566,3,80,.163,i*.48,.026*x)
 }
}
function gateway(){
 const b=new Batch(),stone=0xa6815d,trim=0xc19d76,deep=0x745539
 for(const i of [-1,1]){
  b.box(stone,8.03*i,7.42,0,6.06,14.84,6.01)
  b.box(deep,8.03*i,12.6,0,6.1,1.618,6.22)
  for(let j=0;j<6;j++)b.box(trim,(5.55+j)*i,12.56,0,.186,1.631,6.461)
  for(const j of [-1,1]){
   let x=10.212*i,z=2.612*j
   b.tube(stone,x,8.67,z,1.226,17.34,8)
   for(let y of [1,6,11.632,14.4,16.986])b.tube(trim,x,y,z,1.298,.334)
   b.tube(deep,x,18.247,z,.88,2.413)
   for(let n=0;n<8;n++)b.tube(trim,x+sin(n*pi/4),18.232,z+cos(n*pi/4),.129,2.426)
   b.tube(trim,x,19.475,z,1.447,.351)
   b.ball(stone,x,19.674,z,1.299,1.436,1.299,1)
   b.tube(gold,x,21.352,z,.206,1.362,8,.015)
   b.box(deep,i*7.269,5.452,j*3.032,2.494,9.534,.161)
   for(let k=0;k<3;k++){
    b.box(stone,i*7.269,1.9+k*3.18,j*3.131,2.229,2.994,.104)
    b.box(dark,i*7.269,2.173+k*3.18,j*3.19,.781,1.822,.032)
   }
  }
  for(let j=0;j<10;j++){
   let x=(j+.5)*.5,h=Math.sqrt(25-x*x)+7.885
   b.box(stone,x*i,(h+15.777)/2,0,.51,15.777-h,6)
  }
 }
 for(let j=0;j<=36;j++){
  let a=j*pi/36
  b.box(trim,5.199*cos(a),7.876+5.199*sin(a),0,.759,.522,6.474,0,0,a)
 }
 b.box(stone,0,15.247,0,21.98,2.392,6)
 for(let y of [14.417,16.235])b.box(trim,0,y,0,22.145,.28,6.84)
 for(let j=-13;j<=13;j++)b.box(stone,j*.698,16.596,0,.534,.61,6.12)
 b.decal(sign('gate','#a4552e','#ffe687','M U M B A I'),0,15.34,3.032,7.8,1.057)
 b.finish(scene,0,0,-64)
}
function roads(){
 const b=new Batch(road); b.box(0x575659,0,-.125,0,278,.25,278)
 for(let i=-2;i<=2;i++)for(let j=-2;j<2;j++)for(let k=0;k<2;k++){
  b.at(k?j*64+32:i*64,0,k?i*64:j*64+32,k*pi/2,()=>{
   for(let g of [-1,1]){
    b.box(0xd8a34e,g*.134,.006,0,.106,.011,44)
    b.box(0xa9a399,g*7.629,.006,0,.15,.012,47.91)
    for(let m=-4;m<=4;m++)b.box(0xbab1a2,g*4.186,.009,m*4.683,.135,.016,2.116)
    for(let m=-8;m<=8;m++)b.box(0xbeb4a3,m*.872,.011,g*23.326,.439,.016,1.807)
    b.box(0xc9beb0,g*3.874,.009,g*21.496,7.437,.015,.253)
   }
  })
 }
 bunting(b,-16);bunting(b,47)
 for(let i of [-1,1]){b.at(64*i,0,0,0,()=>{bunting(b,-29);bunting(b,18);bunting(b,27)})}
 for(let a=0;a<4;a++)b.at(0,0,0,pi*a/2,()=>{
  b.box(cream,0,.397,138.251,278,.785,1.445)
  for(let x=-132;x<=132;x+=12)b.tube(iron,x,.949,138,.172,1.961)
  b.box(iron,0,1.686,138,278,.104,.123)
 })
 b.finish(scene)
 gateway()
}
function ovalMaidan(){
 const space=group(scene)
 space.name='Oval Maidan · diagonal crossing'
 const rim=new Batch(),lane=new Batch(road)
 // A cross-town route passes between landscaped islands, with a fountain and bandstand.
 for(let i of sides){
  for(let j=-6;j<=6;j++){
   const t=32+3.2*j
   lane.box(0xb8aa88,t+.078*i,.009,-t+.078*i,.072,.012,4.54,0,-pi/4)
   lane.box(0xc9c3b5,t+3.93*i,.009,-t+3.93*i,.132,.012,4.54,0,-pi/4)
  }
 }
 for(const [x,z] of gardens){
  rim.tube(0x998772,x,.114,z,8.97,.218,48)
  rim.tube(0x526433,x,.219,z,8.62,.083,48)
  rim.tube(0xbca982,x,.478,z,4.523,.622,36)
  if(x<32){
   rim.tube(0x48747b,x,.81,z,4.262,.16,40)
   rim.tube(0x9b8763,x,1.893,z,.77,2.22,18,.661)
   rim.tube(0xb8a073,x,2.818,z,.76,.62,22,2.486)
   rim.ball(0x6d6553,x,3.523,z,.567,.591,.567,2)
  }else{
   for(let j=0;j<8;j++)rim.tube(0xb5a28a,x+3.461*cos(pi*j/4),2.574,z+3.461*sin(pi*j/4),.139,3.65,9)
   rim.tube(0x71432c,x,5.291,z,4.45,2.115,8,.24)
   rim.tube(0x9c8560,x,6.457,z,1.13,.251,8)
  }
  for(let j=0;j<6;j++){
   const t=pi*(j/3+.105)
   palm(space,x+6.84*cos(t),z+6.84*sin(t),6.73+1.72*sin(j*3.791))
  }
 }
 rim.finish(space);lane.finish(space)
}
export function city(){
 const first=scene.children.length
 roads()
 for(let i=-2;i<2;i++)for(let j=-2;j<2;j++){
  if(i===0&&j===-1)continue
  blocks.push(block(i*64+32,j*64+32))
 }
 ovalMaidan()
 for(const obj of scene.children.slice(first))fitDistrict(obj)
 market()
 return skyline()
}
