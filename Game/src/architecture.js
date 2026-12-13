import {T,Batch,glass,group,V,sign,rng,pick,pi,cos,sin} from './art'
import {finish} from './finish'
import {shop} from './colaba'
const plaster=finish('plaster'),brick=finish('brick'),tin=finish('metal'),marble=finish('marble'),wood=finish('teak')
const both=[-1,1],iron=0x413b38,shade=0x272727
const fabrics=[0xbfb39d,0x823727,0x4d4957,0x4d5c65,0x173d39,0xb18146]
const kits=new Map()
export function instance(parent,key,fn,x,y,z,a=0){
 let kit=kits.get(key)
 if(!kit){kit=new T.Group();kit.name=key;fn(kit);kits.set(key,kit)}
 const node=kit.clone();node.position.set(x,y,z);node.rotation.y=a;parent.add(node)
 return node
}
function dharavi(root,w,id){
 const b=new Batch(plaster),m=new Batch(tin),wall=new Batch(brick),g=new Batch(glass)
 const cl=[0x91442e,0x536e70,0xab9073,0x647666,0xa8775e,0x727475,0x99836a,0x415554][id]
 const h=4.866+id%3*.61+(id%2)*.36
 const y=2.537+.164*(id%3),low=id%2?b:wall
 low.box(cl,0,y/2,-.347,w-.013,y,.694)
 const end=id%3===0?.062:.231
 const rust=pick([0x735841,0x474c4c,0x643e2d,0x4f4f53])
 if(id%3===2)wall.box(0x864937,0,(y+h)/2,end-.404,w,h-y,.812)
 else{
  m.box(rust,0,(y+h)/2,end-.414,w,h-y,.821)
  const n=33
  for(let j=0;j<n;j++){
   const x=w*((j+.5)/n-.5)
   m.box(j%11?rust:0x504239,x,(y+h)/2,end+.023,w/n*.42,h-y,.072)
  }
 }
 const door=id%2?-1.44:1.32
 b.box(0x312926,door,1.226,.039,1.819,2.438,.124)
 if(id%4!==0){
  for(let j=0;j<8;j++){
   const l=(j-3.5)*.209
   m.box(id%3===1?0x26595d:0x71503b,door+l,1.19,.126,.199,2.311,.102)
  }
  for(let i of both)m.box(iron,door,1.32+i*.568,.178,1.646,.056,.058)
  m.box(0x937858,door+.215,1.089,.235,.34,.079,.051)
 }else{
  b.box(0x694637,door,.586,.294,2.23,1.14,.547)
  m.box(0xb5a784,door,1.17,.298,2.361,.067,.64)
  if(id===0){
   for(let i=0;i<2;i++){
    const u=door-.394+i*.408
    m.tube(0x827a6b,u,1.429,.352,.184,.454,18)
    m.tube(0xc7c1a2,u,1.682,.352,.207,.069,18,.61)
    m.box(0x342c24,u,1.736,.352,.093,.076,.07)
    m.box(0x756758,u,1.264,.57,.058,.092,.119)
   }
   for(let j=0;j<5;j++)b.tube(0xb06742,door+.424+.143*(j%3),1.274+.125*Math.floor(j/3),.422,.061,.142,10,1.133)
   m.decal(sign('trade0','#32403b','#ecd79b','TEA STALL','चाय'),door,2.142,.157,2.531,.578)
   m.box(0x665642,door,2.393,.512,2.734,.067,1.038,.206)
  }else{
   for(let j=0;j<8;j++)b.box(fabrics[j%6],door-.584,1.244+j*.071,.281,.792,.071,.443,.012,.104*sin(j*2))
   for(let j=0;j<3;j++)b.tube(fabrics[j+1],door+.236+j*.221,1.547,.319,.114,.726,12,1,.182,0,.041)
   m.decal(sign('trade4','#803821','#f0d9b2','TAILORS','दर्जी'),door,2.219,.151,2.129,.43)
  }
 }
 b.box(0x706659,door,.093,.294,1.947,.181,.73)
 for(let level of [0,1]){
  let x=-door*(level?.837:1),u=level?y+1.354:1.472,z=level?end+.101:.035
  m.box(iron,x,u,z,1.683,1.234,.137)
  g.box(0x131a19,x,u,z+.071,1.517,1.083,.034)
  for(let k=0;k<8;k++)m.box(0x393939,x-.673+k*.184,u,z+.133,.029,1.098,.042)
  for(let d of both){
   m.box(iron,x,u+d*.25,z+.149,1.577,.029,.031)
   if(id%3!==1)b.box(0x2d5554,x+d*.939,u,z+.143,.401,1.247,.103,0,.42*d)
  }
  b.box(0x746855,x,u-.616,z+.091,1.891,.111,.371)
 }
 m.box(rust,0,y,.211,w+.023,.098,1.061,.115)
 m.box(0x504940,0,h,.044,w+.118,.102,1.198,.081)
 if(id%4!==1){
  let u=door*.938
  for(let k=0;k<4;k++){
   const col=pick(fabrics),dx=u+(k-1.5)*.492
   b.box(col,dx,y+.637,.622,.452,.797+rng()*.293,.044,.084,.071)
  }
  m.line(iron,[u-1.252,y+1.115,.58],[u+1.265,y+1.164,.58],.017,4)
 }
 if(id%2){
  const blue=id<5?0x183967:0x3c5041
  // patched overhanging tarpaulin with a sagged, pleated edge
  for(let k=0;k<21;k++){
   const t=(k+.5)/21
   b.box(blue,w*(t-.5),h+.064-.14*sin(pi*t)+rng()*.026,.301,w/21+.012,.066,1.753,.243)
   b.box(blue,w*(t-.5),h-.269-.19*sin(pi*t),1.124,w/21+.013,.268,.036,.16,.01,.04*sin(k))
  }
 }
 m.tube(0x514034,w*.43,h*.5,.311,.071,h+.372)
 for(let k=0;k<4;k++)m.box(0x503a29,w*.43,k*1.146+.791,.309,.188,.052,.207)
 // Cable runs fixed to each threshold, side-mounted aerials and patch repairs.
 for(let j=0;j<3;j++){
  const at=t=>[(t-.5)*w,y+.65+.137*j-(.268+j*.047)*sin(t*pi),.385+.071*sin(t*pi)]
  for(let k=0;k<7;k++)m.line(0x211e1c,at(k/7),at((k+1)/7),.012,5)
 }
 if(id===1||id===4||id===6){
  m.line(iron,[-w*.39,h-.36,.309],[-w*.39,h+.937,.589],.034,8)
  m.tube(0x9e9a86,-w*.39,h+.547,.567,.394,.094,16,1.125,1.135,.342)
  m.line(iron,[-w*.39,h+.227,.555],[-w*.39+.155,h+.824,.966],.019,6)
  m.ball(iron,-w*.39+.155,h+.824,.966,.061)
 }
 if(id%3===1){
  b.box(0x98948a,door,y+1.52,.271,1.098,.655,.481)
  m.tube(0x27292a,door,y+1.52,.527,.237,.041,16,1,pi/2)
 }
 b.finish(root);m.finish(root);wall.finish(root);g.finish(root)
}
function malabar(root,w,id){
 const b=new Batch(marble),m=new Batch(wood),g=new Batch(glass),levels=7+id*2
 const unit=3.383,height=levels*unit
 b.box(0x867c6b,0,height*.5,-.803,w-.033,height,.294)
 for(let j=0;j<levels;j++){
  const y=j*unit,x=(j%2?1:-1)*(id===1?.872:.252)
  g.box(pick([0x25363d,0x3d4753,0x1d3038]),0,y+1.674,-.541,w-.171,3.214,.204)
  for(let k=-6;k<=6;k++)m.box(k%3?0x272724:0x877965,k*1.281,y+1.655,-.315,.062,3.337,.132)
  if(j>0){
   for(let side of both){
    let t=side*(5.45+sin(j*2)*.387)
    const shade=side===1&&id===0?0xbdbdb1:0x966a42
    for(let k=0;k<10;k++)m.box(shade,t-.835+k*.178,y+1.676,-.127,.056,3.222,.462,0,.232)
    if((j+(side<0?id:1))%3===1){
     b.box(0x494338,t-.8,y+.481,.531,1.022,.66,.483)
     for(let k=0;k<11;k++){
      const v=t-.8+.424*sin(3.41*k)
      b.line(k%2?0x3a5323:0x496331,[v,y+.803,.498],[v+.222*sin(k*1.29),y+1.247+.296*sin(k*7),.49+.194*cos(k*5.41)],.091,4,.035)
     }
    }
   }
   b.box(0xdcd2bf,0,y+.097,.054,w,.256,1.74)
   b.box(0x292527,0,y+.244,.83,w,.081,.176)
   g.box(0x41575e,x,y+.709,.917,w-1.856,.88,.042)
   m.box(0x987441,x,y+1.168,.951,w-1.772,.056,.076)
   for(let i=-3;i<=3;i++)m.box(0x24272a,x+i*2.236,y+.699,.955,.029,.949,.046)
  }else{
   b.box(0xcfc8b7,0,2.945,.697,w-.35,.25,3.021)
   for(let k=0;k<15;k++)m.box(k%2?0x603c23:0x754e2d,0,2.799,-.241+k*.165,w-.504,.061,.135)
   for(let k=-3;k<=3;k++)m.tube(0xffe1b2,k*1.861,2.75,1.658,.079,.047,12)
   for(let d of both){
    m.box(0x977a4f,d*1.166,1.578,-.28,.076,2.614,.112)
    m.box(0xb78f56,d*.207,1.576,-.239,.038,.824,.061)
   }
   m.box(0x372d24,0,2.8,2.162,w,.125,.167)
   for(let d of both)for(let k=0;k<2;k++){
    const t=d*(2.477+3.92*k)
    b.box(0xd7d2c2,t,1.418,.473,.627,2.85,1.837)
    m.box(0x705139,t,1.417,1.434,.31,2.85,.105)
    m.box(0xffe4a1,t,1.723,1.513,.066,.939,.092)
   }
   b.box(0xc7c3b2,0,.227,.011,w,.28,2.522)
   for(let k=0;k<3;k++)b.box(0xaba89b,0,.194+k*.06,1.95-k*.35,4.71,.136,.593)
   b.decal(sign('tower'+id,'#392a27','#ebdcac',['SAHIL HOUSE','THE  BANYAN','SEA CREST'][id]),0,2.631,2.241,4.238,.551)
  }
 }
 for(let i of both){
  b.box(0xc2bca9,i*7.748,height*.5,.021,.491,height,1.721)
  if(id!==0)m.box(0x584738,i*7.225,height*.5,.035,.348,height,1.682)
 }
 b.box(0xddd4c5,0,height,.102,w+.327,.321,2.264)
 b.finish(root);g.finish(root);m.finish(root)
}
export function quarter(parent,zone,x,z,width){
 const root=group(parent,x,0,z);root.name='Courtyard '+zone
 const rich=zone==='Malabar',east=zone==='Dharavi'
 const walls=new Batch(),n=rich?1:east?3:2
 const id=Math.floor(rng()*3),height=rich?(7+id*2)*3.383:east?4.82:7.565
 const depth=rich?1.22:east?.763:1.891
 walls.box(east?0x625249:0x806655,0,height*.5,0,width-2*depth,height,width-2*depth)
 for(let m=0;m<4;m++){
  const face=group(root,0,0,0,m*pi/2);face.name='Frontage'
  const start=((parent.position.x+96)*3+(parent.position.z+96)+m*5+(x>0?7:0)+(z>0?3:0))%12
  const split=rich?0:east?0:[-.85,.65,.045][(start+m)%3]
  let left=-width/2
  for(let j=0;j<n;j++){
   const span=width/n+split*(j?-1:1)
   let k=rich?id:east?(start*3+j*5+Math.floor(rng()*3))%8:(start+j*7)%12
   const wx=parent.position.x+x,wz=parent.position.z+z
   if(m===1&&wx>-21&&wx<-10&&parent.position.z===32)k=z>0?[3,9][j]:[0,1][j]
   if(m===3&&wx<21&&wx>10&&parent.position.z===32)k=z>0?[2,8][j]:[5,4][j]
   if(!rich&&!east&&parent.position.z===-32&&Math.abs(wx)<21&&z>0)k=m===1?[10,9][j]:m===3?[7,6][j]:k
   const facade=instance(face,zone+' facade '+k,o=>(rich?malabar:east?dharavi:shop)(o,width/n,k),left+span/2,0,width/2)
   facade.scale.x=span/(width/n)
   const high=rich?height:east?4.866+k%3*.61+(k%2)*.36:4.474+[2,3,2,1,3,3,3,1,2,2,2,1][k]*3.159
   // Roof returns turn every facade into a solid volume even above neighbouring shops.
   walls.at(0,0,0,m*pi/2,()=>{
    walls.box(east?0x675344:0x938174,left+span/2,high-.061,width/2-depth*.616-1.03,span,.168,depth+1.826)
    for(let d of both)walls.box(0x877662,left+span/2+d*(span*.5-.1),(height+high)*.5,width/2-depth, .171,Math.abs(high-height)+.088,1.944*depth)
   })
   left+=span
  }
 }
 if(!rich)for(let i of both){
  walls.tube(0x212429,i*4.83,height+1.306,3,1.04,2.455,12)
  for(let j=0;j<5;j++)walls.tube(0x3c3b3a,i*4.83,height+.29+j*.492,3,1.071,.06,12)
  walls.tube(iron,-4.8,height+1.6,-3,.052,3.3)
  walls.tube(0xb1aba1,-4.8,height+2.61,-3,.474,.079,16,1,.911)
 }
 walls.finish(root)
}
