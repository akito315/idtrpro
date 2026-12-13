import {T,group,shadow,Batch,cloth,label,pi,cos,sin,clamp} from './art.js'
const ink=0x181b20,grain=0x55301c,brass=0xeab867
const both=[-1,1]
function head(b,hero,skin){
 let hair=hero?0x281d19:0x151517
 b.form(skin,[[1.456,.079,.073],[1.563,.067,.071,0,-.016],[1.615,.057,.066,0,-.029]],20)

 b.form(skin,[[1.568,.032,.041,0,-.076],[1.584,.054,.059,0,-.062,.7],[1.623,.069,.073,0,-.048],[1.658,.079,.09,0,-.031],[1.704,.078,.093,0,-.03],[1.764,.071,.085,0,-.027],[1.792,.044,.039,0,-.028]],22)
 b.form(hair,[[1.611,.048,.041,0,.011],[1.676,.078,.059,0,.011],[1.717,.086,.092,0,-.009],[1.753,.082,.096,0,-.024],[1.789,.065,.068,0,-.028],[1.808,.045,.046,0,-.024],[1.814,.006,.01,0,-.024]],22,.018)
 b.ball(skin,0,1.65,-.119,.015,.026,.02,1)
 b.box(0x653728,0,1.621,-.125,.048,.005,.005)
 for(let i of both){
  b.ball(skin,i*.079,1.659,-.026,.012,.025,.018,1)
  b.ball(hair,i*.073,1.708,-.035,.011,.037,.045,1)
  b.ball(0x2a201b,i*.037,1.694,-.119,.032,.006,.004,1)
  b.ball(ink,i*.033,1.673,-.12,.011,.006,.004)
 }
}
const pedestrians={}
export function human(root,style=1){
 const hero=false,base=group(root),body=group(base),arms=[],legs=[]
 if(!hero&&pedestrians[style]){
  const copy=pedestrians[style].clone()
  root.remove(base);root.add(copy)
  const torso=copy.children[0]
  for(let j=0;j<2;j++){
   const arm=torso.children[1+j*2],leg=torso.children[2+j*2]
   arms.push({arm,elbow:arm.children[1]});legs.push({leg,knee:leg.children[0]})
  }
  return animate(copy,torso,legs,arms)
 }
 const skin=hero?0xb47a59:style===1?0x995134:0x713720
 const shirt=hero?0x345a62:[0,0xf6d594,0xcc5433,0x267b8e,0x82597d][style]
 const pants=hero?0x887253:style===1?0x363638:0x34445a
 const b=new Batch(cloth),hips=b,upper=body
 head(b,false,skin)
 hips.form(pants,[[.858,.11,.088],[.92,.161,.122],[1.022,.151,.114]])
 b.form(shirt,[[.962,.155,.112],[.986,.17,.122],[1.008,.164,.121],[1.028,.167,.124],[1.061,.15,.111],[1.084,.161,.118],[1.157,.148,.107],[1.21,.158,.11],[1.32,.174,.129],[1.386,.191,.126],[1.442,.19,.114],[1.475,.151,.09],[1.506,.088,.079]],hero?36:12,.047)
 b.form(hero?0x143f49:shirt,[[1.472,.109,.093],[1.5,.093,.084],[1.548,.077,.078]],20)
 b.finish(upper).name=hero?'Traveller · shirt':'Pedestrian'
 for(let i of both){
  const arm=group(upper,i*.18,1.422,0),a=new Batch(cloth)
  a.form(shirt,[[-.182,.057,.063,.041*i],[-.145,.059,.066,.036*i],[-.037,.056,.071,.019*i],[.018,.045,.057],[.044,.021,.036,-.014*i]],14,.025)
  a.form(hero?0x133943:shirt,[[-.195,.06,.064,.044*i],[-.151,.061,.068,.04*i]])
  a.form(skin,[[-.332,.037,.037,.061*i,.013],[-.306,.046,.047,.061*i,.009],[-.246,.055,.058,.059*i],[-.184,.058,.061,.045*i]],14)
  a.finish(arm)
  const elbow=group(arm,.061*i,-.301,0),hand=new Batch(cloth)
  const wrist=hero?group(elbow,.006*i,-.231,0):null
  const forearm=hero?new Batch(cloth):hand
  const palm=[[hero?-.321:-.358,.021,.031,.006*i,-.009],[-.31,.023,.044,.007*i,-.015],[-.263,.027,.037,.005*i],[-.233,.024,.03,.006*i]]
  if(hero)hand.form(skin,[...palm,[-.217,.022,.026,.006*i]],16)
  forearm.form(skin,[...(hero?[[-.242,.024,.03,.006*i]]:palm),[-.159,.034,.041,.009*i],[-.097,.046,.051,.011*i],[-.059,.045,.047,.009*i],[-.004,.04,.04],[.028,.026,.026]],14)
  hand.ball(skin,-i*.012,-.298,-.038,.014,.037,.014,1,.338)
  if(hero){
   for(let j=0;j<4;j++){
    const z=-.043+j*.019,y=-.36+.009*Math.abs(j-1)
    hand.line(skin,[.013*i,-.304,z],[0,y,z+.003],.011,9,.88)
    hand.line(skin,[0,y,z+.003],[-.018*i,y-.019,z+.006],.0097,8,.73)
    hand.ball(skin,.016*i,-.311,z,.013,.021,.012,1)
   }
   if(i===-1){
    forearm.tube(0x271d16,.007*i,-.214,0,.035,.037,16)
    forearm.tube(0xa19880,.041*i,-.214,0,.026,.009,16,1,0,0,pi/2)
    forearm.tube(0x162635,.046*i,-.214,0,.021,.005,16,1,0,0,pi/2)
   }
  }
  if(hero)hand.finish(wrist,-.006*i,.231,0)
  forearm.finish(elbow);arms.push({arm,elbow,wrist})
  const leg=group(body,.081*i,.939,0),knee=group(leg,.037*i,-.415,0)
  const thigh=new Batch(cloth),calf=new Batch(cloth)
  thigh.form(pants,[[-.451,.049,.059,.037*i],[-.42,.064,.069,.036*i],[-.396,.062,.068,.036*i],[-.363,.066,.068,.036*i],[-.152,.082,.091,.024*i],[-.048,.085,.098,.003*i],[.06,.068,.072]],18,.045)
  calf.form(pants,[[-.431,.052,.061,.026*i,.011],[-.413,.058,.064,.026*i,.011],[-.399,.055,.058,.026*i,.008],[-.385,.059,.057,.026*i,.008],[-.354,.049,.057,.024*i,.003],[-.202,.062,.072,.017*i,.009],[-.126,.068,.078,.01*i,.01],[-.071,.06,.067,.01*i],[-.046,.064,.068],[0,.06,.067],[.041,.046,.051]],17,.05)
  const ankle=hero?group(knee,.026*i,-.415,0):null
  const shoe=hero?new Batch(cloth):calf
  if(hero){
   calf.ball(0x423c34,.026*i,-.418,.006,.051,.049,.056,1)
   shoe.ball(0x393533,.026*i,-.427,.004,.05,.051,.057,1)
  }
  shoe.soft(hero?0xb0a992:ink,.026*i,-.495,-.04,.124,.048,.275,.21)
  shoe.soft(hero?0x32393b:ink,.026*i,-.461,-.042,.119,.067,.267,.21)
  shoe.soft(0x393331,.026*i,-.435,.008,.111,.074,.156,.22)
  if(hero){
   shoe.soft(0x614833,.026*i,-.449,.073,.109,.062,.049,.331)
   shoe.soft(0x393835,.026*i,-.483,.045,.119,.016,.122,.215)
   shoe.box(0xa88759,.026*i,-.448,.098,.022,.037,.006)
   for(let j=0;j<7;j++)shoe.box(0x393731,.026*i,-.518,.066-j*.035,.112,.013,.021)
   for(let j=0;j<4;j++)shoe.box(0xe3dbc5,.026*i,-.427,-.066-j*.017,.076,.01,.006)
  }
  if(hero)shoe.finish(ankle,-.026*i,.415,0).name='Traveller · shoe'
  thigh.finish(leg);calf.finish(knee)
  legs.push({leg,knee,ankle})
 }
 const shade=shadow(base,1.13,.693)

 pedestrians[style]=base.clone()
 return animate(base,body,legs,arms)
}
function animate(base,body,legs,arms){
 let phase=0,motion=0
 base.walk=(dt,speed,jump=0)=>{
  motion+=(clamp(speed/3)-motion)*(1-Math.exp(-dt*14))
  const run=clamp((speed-3)/4.7)
  phase+=dt*(speed?5.84+speed*.795:1.79)
  for(let j=0;j<2;j++){
   const v=phase+j*pi,arm=arms[j]
   const idle=1-motion,side=j?1:-1
   legs[j].leg.rotation.y=-side*.14*idle
   legs[j].leg.rotation.z=side*.035*idle
   legs[j].leg.rotation.x=idle*(.054+side*.085)+motion*(sin(v)*(.52+.32*run)+.147)+jump*(j?.64:-.18)
   legs[j].knee.rotation.x=-.085*idle-motion*(.153+(.69+run*.65)*Math.max(0,-cos(v)))-jump*.41
   arm.arm.rotation.x=-.168+side*.119*idle-motion*(.436+.275*run)*sin(v)+.022*cos(phase)
   arm.arm.rotation.z=(j?1:-1)*(-.057+jump*.69+.013*sin(v))
   arm.elbow.rotation.x=.297+motion*(.21+run*.64+sin(v)*.11)
  }
  body.position.y=jump+.0037*sin(phase)+.046*motion*(Math.abs(cos(phase))-.69)
  body.rotation.y=.094*motion*cos(phase);body.rotation.x=-.041-.051*motion;body.rotation.z=.009*cos(phase*.74)*(1-motion)
 }
 return base
}
