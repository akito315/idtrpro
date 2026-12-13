// A compact, hand-traced interpretation of the supplied Bandra–Sion map.
// X runs east, Z south. Road polylines, GPS, traffic and bridges share the same data.
export const X=186,Z=158
export const nodes={
 gate:[0,86],bazaar:[0,39],post:[0,14],kala:[-40,33],mill:[-77,65],tea:[-30,75],
 d:[-124,94],dock:[-167,115],yard:[-111,134],club:[-142,41],sewri:[-54,129],
 ka:[-10,113],sion:[45,70],fort:[92,48],hill:[128,36],rail:[118,-3],
 curve:[76,29],park:[35,17],station:[80,99],south:[34,137],old:[141,120],east:[164,67],
 river:[-124,-3],drive:[-71,-18],bkc:[-17,-63],one:[59,-64],art:[91,-108],avenue:[22,-117],
 turn:[-48,-131],garden:[-104,-106],west:[-155,-20],bandra:[-154,-77],top:[-141,-134],
 school:[-84,-57],mall:[-128,-42],studio:[-29,-95],embassy:[112,-65],plaza:[38,-88],
 kor:[163,-52],kurla:[151,-123],hub:[51,46],stops:[-89,94],bend:[-91,35],film:[-35,51],
 works:[18,60],mid:[95,74],dairy:[105,136],north:[71,-135]
}
export const roads=[],net={}
function line(width,s){
 const list=s.split(' ')
 for(let i=1;i<list.length;i++){
  const a=list[i-1],b=list[i], [x,z]=nodes[a],[u,v]=nodes[b],len=Math.hypot(u-x,v-z)
  const r={a,b,x,z,u,v,dx:(u-x)/len,dz:(v-z)/len,width,len}
  roads.push(r)
  for(const [from,to] of [[a,b],[b,a]])(net[from]??=[]).push({to,len,r})
 }
}
line(13,'top bandra west river drive bkc one embassy art north')
line(13,'river bend mill kala post park curve fort hill east old dairy south ka sewri yard d dock')
line(12,'mill d club west mall school drive')
line(12,'dock yard stops mill')
line(12,'sewri tea gate bazaar post')
line(11,'gate sion fort rail embassy')
line(11,'south station mid fort')
line(11,'station old')
line(11,'rail kor kurla')
line(11,'north avenue turn garden top')
line(11,'bandra school garden')
line(11,'garden studio bkc')
line(11,'studio avenue plaza one')
line(11,'art plaza bkc')
line(10,'turn studio')
line(10,'art kurla')
line(9,'bandra mall river')
line(8,'school studio')
line(7,'hill rail')
line(7,'mid east')
line(7,'sion mid')
line(7,'ka gate works hub curve')
line(6,'station sion works bazaar')
line(6,'kala film tea ka')
line(6,'d stops sewri')
line(5,'bend club')
line(5,'film bazaar')
line(5,'tea mill')
line(5,'post hub sion')
line(5,'dairy station')
line(5,'west drive')
// River bends and tributary. Variable half-width gives the widened tidal reach.
export const rivers=[
 [[-193,30,6],[-139,17,6],[-95,12,5],[-64,6,6],[-35,-13,8],[-12,-34,10],[8,-51,10],[39,-38,8],[75,-27,8],[101,-25,6],[128,-32,7],[139,-55,8],[145,-81,8],[164,-121,8],[178,-166,9]],
 [[9,-51,9],[-4,-72,5],[-20,-111,4],[-24,-130,4],[-32,-167,4]]]
export const green=[[-61,12],[-32,-10],[-2,-28],[28,-27],[65,-17],[91,-12],[84,9],[71,19],[32,7],[4,4],[-28,18],[-51,23]]
export function park(x,z){
 let yes=false
 for(let i=0,j=green.length-1;i<green.length;j=i++){
  const [a,b]=green[i],[c,d]=green[j]
  if((b>z)!=(d>z)&&x<(c-a)*(z-b)/(d-b)+a)yes=!yes
 }
 return yes
}
export const ribbons=[]
for(const path of rivers)for(let j=1;j<path.length;j++){
 const [x,z,w]=path[j-1],[u,v,h]=path[j],len=Math.hypot(u-x,v-z)
 ribbons.push({x,z,u,v,w,h,len,dx:(u-x)/len,dz:(v-z)/len})
}
export const along=(r,s,l=0)=>[r.x+s*r.dx-l*r.dz,r.z+s*r.dz+l*r.dx]
export function projection(r,x,z){
 const s=Math.min(r.len,Math.max(0,(x-r.x)*r.dx+(z-r.z)*r.dz))
 const [u,v]=along(r,s)
 return {s,x:u,z:v,d:Math.hypot(x-u,z-v),r}
}
export function river(x,z){
 let gap=Infinity
 for(const r of ribbons){
  const {d,s}=projection(r,x,z);gap=Math.min(gap,d-(r.w+(r.h-r.w)*s/r.len))
 }
 return gap
}
export function closest(x,z,edge=false){
 let min=Infinity,p
 for(const r of roads){
  const q=projection(r,x,z),d=q.d-(edge?r.width*.5:0)
  if(d<min){min=d;p=q}
 }
 return {...p,gap:min}
}
export function pathTo(x,z,u,v){
 const p=closest(x,z),q=closest(u,v)
 const start=[p.x,p.z],end=[q.x,q.z]
 if(p.r===q.r)return [start,end]
 const costs={},seen=new Set(),prev={}
 for(const [k,cost] of [[p.r.a,p.s],[p.r.b,p.r.len-p.s]])costs[k]=cost
 let dest,min=Infinity
 while(true){
  let here,low=Infinity
  for(const k in costs)if(!seen.has(k)&&costs[k]<low){here=k;low=costs[k]}
  if(!here||low>=min)break
  seen.add(here)
  if(here===q.r.a||here===q.r.b){
   const val=low+(here===q.r.a?q.s:q.r.len-q.s)
   if(val<min){min=val;dest=here}
  }
  for(const {to,len} of net[here])if(low+len<(costs[to]??Infinity)){prev[to]=here;costs[to]=low+len}
 }
 const result=[end]
 while(dest){result.unshift(nodes[dest]);dest=prev[dest]}
 return [start,...result]
}
export function district(x,z){
 if(park(x,z))return 'MAHARASHTRA NATURE PARK'
 if(river(x,z)<1)return 'MITHI RIVER'
 if(x>116&&z<0)return 'KURLA'
 if(z<-45||z<8&&x<-70||z<-.87*x-46&&x<10)return x<-115?'BANDRA EAST':x<-56?'JIO WORLD DRIVE':'BKC'
 return x>58&&z>17?'SION':x<-76?'KOLIWADA':z<30?'KALA QILA':'DHARAVI'
}
// Each solid comes from the same transform that draws the facade, railing or tree.
export const lots=[],solids=[]
const cells=new Map(),key=(x,z)=>Math.floor(x/12)*1000+Math.floor(z/12)
export function rect(x,z,w,d,a=0,type='wall'){
 return {x,z,w:w*.5,d:d*.5,a,c:Math.cos(a),s:Math.sin(a),type}
}
export function register(o){
 solids.push(o)
 const r=Math.hypot(o.w,o.d)+2
 for(let i=Math.floor((o.x-r)/12);i<=Math.floor((o.x+r)/12);i++)
 for(let j=Math.floor((o.z-r)/12);j<=Math.floor((o.z+r)/12);j++){
  const k=i*1000+j
  if(!cells.has(k))cells.set(k,[])
  cells.get(k).push(o)
 }
 return o
}
export function intersects(a,b,gap=0){
 const u=a.x-b.x,v=a.z-b.z
 const c=Math.abs(a.c*b.c+a.s*b.s),s=Math.abs(a.s*b.c-a.c*b.s)
 return Math.abs(u*a.c-v*a.s)<a.w+b.w*c+b.d*s+gap&&Math.abs(u*a.s+v*a.c)<a.d+b.w*s+b.d*c+gap&&
 Math.abs(u*b.c-v*b.s)<b.w+a.w*c+a.d*s+gap&&Math.abs(u*b.s+v*b.c)<b.d+a.w*s+a.d*c+gap
}
export function blocked(x,z,r=.3,camera=false){
 for(const o of cells.get(key(x,z))||[]){
  if(camera&&o.type!=='building')continue
  const u=x-o.x,v=z-o.z
  const a=Math.max(0,Math.abs(u*o.c-v*o.s)-o.w),b=Math.max(0,Math.abs(u*o.s+v*o.c)-o.d)
  if(a*a+b*b<r*r)return true
 }
 return false
}
export const stamps=['bazaar','d','art','avenue','hill','post','drive','station','rail']
export const films=['film','hub','turn','studio','club','south','ka','plaza','kor','stops']
