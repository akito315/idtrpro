import {T,group,Batch,paint,glass,cloth,shadow,sign,label,pi,sin,cos} from './art'
import {human} from './people'
const iron=0x302e30,black=0x191c21,chrome=0xb7b3a2,gold=0xf6b239,ivory=0xf5ddb4
function tire(b,x,y,z,r,w,spokes=false){
 for(const [size,c,l] of [[1,black,1],[.74,chrome,1.04],[.64,0x242428,1.06],[.26,0x867e75,1.1]])
  b.tube(c,x,y,z,size*r,l*w,18,1,0,0,pi/2)
 for(let j=0;j<6;j++)b.box(spokes?chrome:iron,x,y,z,w*1.08,spokes?.014:.046,r*1.27,pi*j/6)
}
function truck(root,variant){
 const b=new Batch(paint),g=new Batch(glass),color=[0x1b7e88,0x9b3e26,0x387361,0x2f5680][variant]
 b.box(iron,0,.74,0,2.13,.34,6.04)
 b.soft(color,0,1.74,-2.19,2.34,2.31,2.04,.081)
 g.box(0x203341,0,2.22,-2.221,2.375,.91,1.843)
 b.box(0xe6dfc5,0,2.94,-2.18,2.41,.136,2.194)
 b.box(0x6c3b21,0,1.818,1,2.29,1.67,4.25)
 for(let i of [-1,1]){
  for(let z of [2.33,1.23,-2.21])tire(b,i, .481,z,.485,.38)
  for(let j=0;j<7;j++)b.box(j%2?color:0xa0522d,1.141*i,1.914,-1.11+.667*j,.085,2.03,.126)
  for(let y of [1.08,1.42,2.593])b.box(gold,1.155*i,y,1,.061,.055,4.19)
  b.box(black,1.29*i,2.167,-2.83,.14,.383,.186)
  b.box(chrome,i*.67,1.61,3.147,.059,1.231,.064)
  b.box(black,i*.88,.66,3.094,.468,.298,.169)
  b.box(0xff311b,i*.88,.706,3.198,.326,.119,.062)
  b.box(0xffac36,i*.88,.585,3.198,.326,.066,.065)
 }
 b.form(0x53644b,[[2.601,1.19,2.177,0,1,.079],[3.271,1.126,2.086,0,1,.099],[3.526,.72,2.063,0,1,.109]],32,.024)
 for(let i=-3;i<=3;i++)b.box(0x373a2c,0,3.338,1+i*.639,2.021,.266,.049)
 b.box(color,0,1.844,3.16,2.332,1.68,.096)
 for(let j=0;j<3;j++)b.box(ivory,0,1.068+j*.777,3.22,2.361,.043,.059)
 b.decal(sign('horn','#154654','#ffd074','HORN   PLEASE'),0,2.218,3.242,2.124,.583)
 b.decal(sign('india','#903e23','#ffefa8','•  GOOD  LUCK  •','शुभ यात्रा'),0,1.464,3.24,2.12,.641)
 b.box(iron,0,.428,3.106,2.4,.125,.185)
 b.decal(sign('truckno','#fcc94d','#222120','DL  04  1537'),0,.713,3.212,.641,.172)
 b.finish(root);g.finish(root);shadow(root,3.61,7.93)
}
function bike(root,v){
 const b=new Batch(paint),m=new Batch(cloth),color=[0xba3f25,0x27648b,0xc9c1a8,0x252f41][v]
 for(const d of [-1,1]){
  tire(b,0,.315,.667*d,.316,.143,true)
  b.line(chrome,[.093*d,.292,-.667],[.093*d,1.081,-.433],.038)
  b.line(iron,[0,.951,-.46],[.361*d,1.034,-.397],.021)
  b.line(chrome,[.283*d,1.016,-.419],[.332*d,1.202,-.48],.012)
  b.ball(black,.332*d,1.215,-.48,.072,.043,.027,1)
  b.line(iron,[.067*d,.31,.662],[.052*d,.381,-.193],.045)
  b.tube(0x94928a,.162*d,.403,.444,.058,.881,10,1,1.446)
  m.line(0x273248,[d*.114,.876,.151],[d*.232,.653,-.217],.113,9)
  m.line(0x273248,[d*.232,.653,-.217],[d*.236,.343,.081],.089,9,.692)
  m.soft(black,d*.234,.314,.035,.153,.121,.285,.226)
  m.line(color,[d*.181,1.313,.039],[d*.277,1.078,-.081],.076,8,.81)
  m.line(0x925439,[d*.277,1.078,-.081],[d*.322,1.036,-.406],.057,8,.63)
  m.ball(black,d*.324,1.038,-.409,.056,.048,.064,1)
 }
 b.soft(0x282627,0,.493,0,.345,.364,.696,.224)
 b.soft(black,0,.784,.226,.35,.116,.897,.191)
 b.ball(color,0,.728,-.242,.217,.151,.31,2)
 b.soft(color,0,.685,.679,.389,.153,.349,.172)
 b.box(0xff2a14,0,.718,.854,.194,.075,.041)
 b.decal(sign('moto','#efe8d5','#232931','MH 1203'),0,.607,.846,.238,.081,0,.06)
 m.form(color,[[.812,.139,.097,0,.172],[.931,.157,.125,0,.126],[1.148,.167,.128,0,.094],[1.32,.213,.123,0,.038],[1.406,.091,.079,0,.027]],21,.056)
 m.soft(0x393637,0,1.139,.185,.29,.339,.134,.227,.184)
 b.ball(v%2?ivory:0x303437,0,1.506,.007,.132,.157,.151,2)
 b.ball(0x161d22,0,1.495,-.049,.134,.087,.134,2)
 b.finish(root);m.finish(root);shadow(root,1.57,2.911)
}
function cow(root,v){
 const b=new Batch(cloth),c=[0xc9ab86,0x9d613b,0xded3bc,0x865441][v],dark=0x514033
 b.ball(c,0,1.01,0,.738,.422,.319,2)
 b.ball(c,.404,1.301,0,.241,.244,.233,2)
 b.line(c,[.385,1.147,0],[.792,1.325,0],.292,14,.5)
 b.ball(c,.835,1.307,0,.217,.228,.167,2,0,0,-.29)
 b.ball(0x837364,1.008,1.173,0,.135,.095,.145,1)
 b.tube(0x933e1c,.636,1.272,0,.227,.056,17,1,0,0,-1.24)
 b.ball(gold,.689,1.029,0,.073,.081,.069)
 b.line(dark,[-.652,1.163,0],[-.81,.602,0],.022)
 b.ball(0x433426,-.819,.513,0,.036,.126,.047)
 const legs=[]
 for(let d of [-1,1]){
  b.ball(black,.898,1.355,d*.147,.034,.029,.023,1)
  b.ball(c,.744,1.393,d*.21,.114,.049,.142,1,d*.27)
  b.line(ivory,[.778,1.43,d*.084],[.733,1.612,d*.172],.058,8,.572)
  b.line(dark,[.733,1.612,d*.172],[.76,1.739,d*.147],.033,8,.056)
  b.ball(black,1.116,1.19,.065*d,.024,.017,.017)
  for(let i of [-1,1]){
   const x=i*.455,z=d*.186,limb=group(root,x,.935,z),leg=new Batch(cloth)
   leg.line(c,[0,0,0],[-.021,-.439,0],.122,10,.6)
   leg.line(c,[-.021,-.426,0],[.014,-.883,0],.069,9,.674)
   leg.ball(dark,.025,-.879,0,.084,.061,.061,1)
   leg.finish(limb);legs.push({limb,dir:i*d})
  }
 }
 b.finish(root);shadow(root,2.9,1.492)
 return legs
}
export function make(root,a){
 const obj=group(root);let legs,person
 if(a.kind==='truck')truck(obj,a.paint)
 if(a.kind==='bike')bike(obj,a.paint)
 if(a.kind==='cow')legs=cow(obj,a.paint)
 if(a.kind==='walker')person=human(obj,a.paint+1)
 return {obj,pose(o,dt){
  obj.position.set(o.x,0,-o.d)
  if(person){
   person.rotation.y=-pi/2*Math.sign(o.vx||o.side)
   person.walk(dt,Math.abs(o.vx)*1.64)
  }
  if(legs){
   obj.rotation.y=o.side>0?0:pi
   legs.forEach(({limb,dir})=>limb.rotation.z=dir*Math.sin(o.age*7)*Math.abs(o.vx)*.28)
  }
  if(o.kind==='bike'){obj.rotation.y=-o.vx*.058;obj.rotation.z=-o.vx*.048}
 }}
}
