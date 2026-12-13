import {animateTraveller} from './locomotion.js'
import {T,group,shadow,Batch,cloth,label,pi,cos,sin,clamp} from './art.js'
const ink=0x181b20,grain=0x55301c,brass=0xeab867
const both=[-1,1]
// Interpolate the fitted garment sections and allow diagonal tension folds between seams.
function fabric(batch,c,profile,phase=0){
 const rows=[]
 for(let j=0;j<profile.length-1;j++){
  const a=profile[j],b=profile[j+1]
  const n=Math.ceil((b[0]-a[0])/.009)
  for(let k=0;k<n;k++)rows.push(Array.from({length:5},(_,i)=>(a[i]||0)*(1-k/n)+(b[i]||0)*(k/n)))
 }
 rows.push(profile[profile.length-1])
 const h=rows[0][0],top=rows[rows.length-1][0]
 batch.form(c,rows,36,0,(y,t)=>{
  const p=t+phase, edge=clamp(Math.min(y-h,top-y)*44)
  const ruffle=Math.max(0,cos(y*94+3*sin(p+4*y)+phase))**3
  const strength=.37+.63*Math.pow(sin(20*y+phase+cos(p)),2)
  const fold=edge*(.0034*sin(7*p+1.3*sin(14*y+p))+.00168*cos(p*14-y*17)+.0072*strength*ruffle)
  return [fold,.0062*cos(3*p)+.0034*sin(4*t+phase+y*7)]
 })
}
// A shaped head with cheekbones, eye sockets, mouth, chin and a stubble gradient.
function travellerHead(b,skin){
 const profile=[[1.563,.016,.024,-.078],[1.57,.034,.047,-.069],[1.584,.051,.061,-.055],[1.599,.062,.068,-.046],[1.621,.067,.077,-.039],[1.639,.071,.084,-.033],[1.656,.075,.091,-.031],[1.676,.075,.093,-.029],[1.69,.077,.098,-.028],[1.717,.078,.097,-.028],[1.756,.074,.081,-.024],[1.793,.033,.048,-.023]]
 const p=[],index=[],rgb=[],sides=100
 function bell(x){return Math.exp(-x*x)}
 const face=new T.Color(skin),beard=new T.Color(0x392820),lip=new T.Color(0x8d4f43)
 const rows=97
 for(let n=0;n<rows;n++){
  const y=1.563+.23*n/(rows-1)
  let h=1
  while(h<profile.length-1&&y>profile[h][0])h++
  const a=profile[h-1],c=profile[h],t=clamp((y-a[0])/(c[0]-a[0]))
  const [,w,d,oz]=a.map((v,i)=>v+(c[i]-v)*t)
  for(let j=0;j<sides;j++){
   const u=2*pi*j/sides,x=w*sin(u),r=Math.abs(x),f=Math.max(0,-cos(u))
   const cheeks=bell((r-.044)/.022)*bell((y-1.648)/.016)
   const eyes=bell((r-.033)/.025)*bell((y-1.671)/.012)
   const nose=bell(r/.0112)*bell((y-1.652)/.026)
   const tip=bell(r/.012)*bell((y-1.643)/.008)
   const nostril=bell((r-.012)/.007)*bell((y-1.639)/.006)
   const mouth=1.61+.0014*cos(x*174)-.0026*(r/.029)**2
   const lips=bell((y-mouth)/.0058)*bell((r/.025)**2)
   const chin=bell((y-1.582)/.014)*bell(r/.031)
   const relief=.012*cheeks-.009*eyes+.021*nose+.01*tip+.009*nostril+.006*lips+.008*chin+.007*bell((y-1.617)/.017)*bell(r/.029)
   const z=oz+cos(u)*d-f*relief
   p.push(x,y,z)
   const line=1.596+.049*(r/.073)**2+.011*bell((r-.021)/.014)
   const moustache=bell((y-1.622)/.007)*bell((r-.014)/.016)
   const tint=clamp((line-y)/.019+.51*moustache+.22*sin(j*193+n*786)*cos(j*137-n*7))
   const v=face.clone().multiplyScalar(.953+.039*sin(j*3+n*47)-.24*eyes)
   if(z<-.009)v.lerp(beard,.88*tint)
   if(f>.5)v.lerp(lip,lips).multiplyScalar(1-.732*bell((y-mouth)/.0017)*bell((r/.027)**2))
   rgb.push(...v.toArray())
   let l=n*sides+j,k=n*sides+(j+1)%sides
   if(n)index.push(l-sides,k-sides,l,k-sides,k,l)
  }
 }
 const g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setIndex(index);g.computeVertexNormals()
 const col=b.parts[0].color,len=col.length
 b.add(g,skin,0,0,0,1,1,1)
 for(let j=0;j<rgb.length;j++)col[j+len]=rgb[j]
 b.form(0x32231c,[[1.616,.052,.04,0,.01],[1.648,.068,.057,0,.009],[1.679,.078,.064,0,.009],[1.712,.081,.086,0,-.007],[1.762,.076,.083,0,-.024]],28,.026)
 for(let k=0;k<54;k++){
  const a=-1.29+2.58*k/53
  const strand=t=>[(.078-t*.019)*sin(a+.047*t),1.69-t*(.072-.033*a*a+.006*sin(17*k)),.009+(.067-.024*t)*cos(a)]
  b.line(k%3?0x39271e:0x543626,strand(0),strand(.54),.006,5,.82)
  b.line(k%3?0x39271e:0x543626,strand(.54),strand(1),.005,5,.12)
 }
 for(let i of both){
  b.ball(skin,i*.075,1.654,-.019,.0125,.028,.016,2,-.24,0,-.184*i)
  b.ball(0x9f5c49,i*.085,1.656,-.019,.0037,.017,.01,2)
  b.line(0xcb8760,[i*.087,1.646,-.028],[i*.086,1.666,-.015],.0033,6)
  b.ball(0x33251c,i*.071,1.684,-.045,.009,.026,.016,2)
  b.ball(0x53342a,i*.009,1.636,-.13,.004,.0017,.003,1)
  b.soft(0x251f19,i*.037,1.669,-.124,.065,.044,.009,.326,0,i*.356,.059*i)
  b.soft(0x15232a,i*.037,1.669,-.127,.058,.037,.007,.327,0,i*.356,.059*i)
  b.line(0x262422,[i*.066,1.681,-.116],[i*.083,1.673,-.018],.0038,7)
  b.ball(brass,i*.065,1.682,-.12,.0023)
 }
 b.line(0x262422,[-.013,1.681,-.135],[.013,1.681,-.135],.0035,8)
 // Fitted six-panel cotton sun cap. Brim follows the forehead and curls down at the sides.
 const navy=0x273237
 b.form(navy,[[1.696,.089,.109,0,-.024],[1.722,.091,.112,0,-.026],[1.76,.085,.104,0,-.026],[1.792,.066,.079,0,-.026],[1.807,.038,.049,0,-.026],[1.812,.008,.011,0,-.026]],42,.012)
 b.form(0x20272a,[[1.693,.089,.11,0,-.024],[1.701,.09,.111,0,-.024]],42)
 b.ball(0x42494b,0,1.812,-.026,.008,.005,.008,1)
 for(let j=0;j<6;j++){
  const u=j*pi/3+pi/6
  const seam=a=>[.092*sin(u)*cos(a),1.721+.092*sin(a),-.026+.113*cos(u)*cos(a)]
  for(let k=0;k<10;k++)b.line(0x3a4447,seam(pi*k/20),seam(pi*(k+1)/20),.0017,5)
  b.ball(0x151818,.076*sin(u),1.778,-.026+.095*cos(u),.0037)
 }
 for(let j=-16;j<=16;j++){
  const t=j/16,x=.083*t,h=1.709-.019*t*t,front=-.202+.053*t*t
  b.box(navy,x,h,front+.059,.0057,.006,.118,-.138,0,-.43*t)
  b.box(0x615949,x,h-.006,front,.0058,.002,.002,0,0,-.43*t)
 }
 b.soft(0x826443,0,1.749,-.134,.06,.03,.006,.137,-.243)
 b.line(0xdcc092,[-.021,1.744,-.14],[-.005,1.757,-.136],.0019)
 b.line(0xdcc092,[-.005,1.757,-.136],[.009,1.744,-.14],.0019)
 b.line(0xdcc092,[.003,1.749,-.139],[.012,1.754,-.137],.0018)
 b.line(0xdcc092,[.012,1.754,-.137],[.022,1.744,-.14],.0018)
 b.soft(0x191a1a,0,1.702,.086,.081,.017,.007,.224)
 b.soft(0x997951,-.021,1.701,.091,.019,.017,.004,.15)
}

function pack(b){
 // A slouching canvas daypack, rolled flap, webbing and brass zip pulls.
 b.form(0x433727,[[1.015,.109,.064,0,.162,.55],[1.044,.156,.096,0,.169,.54],[1.232,.164,.098,0,.183,.65],[1.426,.159,.088,0,.157,.67],[1.507,.115,.06,0,.141,.74]],32)
 fabric(b,0x785538,[[1.033,.127,.081,0,.182],[1.079,.164,.096,0,.191],[1.171,.171,.109,0,.183],[1.262,.163,.11,0,.178],[1.398,.159,.099,0,.171],[1.464,.131,.086,.004,.157],[1.491,.076,.063,.011,.149]],.52)
 b.form(0x573420,[[1.032,.114,.055,0,.171,.58],[1.049,.149,.082,0,.184,.66],[1.097,.168,.097,0,.195,.53]],32,.03)
 b.soft(0x59412e,0,1.172,.279,.262,.154,.064,.279)
 b.soft(0x90623f,0,1.174,.284,.246,.137,.061,.312)
 b.soft(0x503321,0,1.209,.313,.216,.012,.013,.202)
 b.soft(0x886342,0,1.402,.238,.291,.186,.091,.28,.119)
 b.soft(0x613a25,0,1.331,.278,.274,.041,.023,.24,.14)
 for(let i of both){
  const x=.113*i
  b.line(grain,[x*.46,1.473,.147],[x*.282,1.544,.142],.011,8)
  b.line(grain,[x*.282,1.544,.142],[0,1.549,.142],.011,8)
  b.line(grain,[x*1.24,1.156,.104],[x*1.612,1.269,-.012],.023)
  b.form(0x413728,[[1.18,.018,.009,i*.154,-.058,.5],[1.281,.026,.012,i*.134,-.085,.45],[1.365,.028,.011,i*.128,-.108,.38],[1.422,.029,.013,i*.123,-.111,.42],[1.467,.03,.023,i*.119,-.088,.36],[1.494,.029,.057,i*.115,-.041,.48],[1.51,.024,.089,i*.109,.015,.46],[1.516,.023,.065,i*.105,.022,.4]],24)
  b.line(0x35291e,[x,1.44,.145],[x*.97,1.505,.057],.025)
  b.soft(0x292622,i*.133,1.3,-.097,.056,.037,.018,.13,.28)
  b.soft(0xb49468,i*.133,1.305,-.109,.041,.018,.005,.13,.28)
  b.soft(0x403328,i*.133,1.305,-.113,.034,.01,.005,.13,.28)
  b.soft(0x533722,x,1.388,.282,.026,.169,.011,.078,.131)
  b.soft(0xb58c57,x,1.338,.301,.034,.034,.012,.104)
  b.box(0x392717,x,1.338,.308,.021,.02,.005)
  b.box(0x613b24,x,1.298,.303,.021,.071,.009,.044,0,.044*i)
  b.line(0x36281d,[x,1.261,.221],[x*1.48,1.272,.171],.01)
  b.soft(0x604331,x*1.407,1.173,.175,.069,.144,.134,.321)
  b.line(0xcda375,[x*.707,1.207,.323],[x*.728,1.178,.329],.004)
  b.line(0x463323,[x*.726,1.178,.33],[x*.781,1.15,.328],.006)
  for(let j=0;j<8;j++)b.box(0xa07b50,x-.008,1.368+.012*j,.291-.00145*j,.002,.006,.002)
 }
 b.tube(0x596768,.166,1.262,.176,.043,.172,18)
 b.tube(0x89938b,.166,1.354,.176,.042,.028,18,.61)
 b.tube(0x303733,.166,1.381,.176,.028,.028,16)
 b.tube(0x423024,-.162,1.262,.182,.039,.206,12)
 b.tube(0xc5ab80,-.162,1.363,.182,.033,.026,12)
 b.soft(0x493629,0,1.407,.285,.132,.079,.009,.13,.102)
 b.decal(label('badge',c=>{
  c.fillStyle='#eee4c8';c.fillRect(0,0,512,128)
  c.fillStyle='#b22c23';for(let i=0;i<=12;i+=2)c.fillRect(0,i*9.846,512,10)
  c.fillStyle='#243e60';c.fillRect(0,0,219,69);c.fillStyle='#fff4cf'
  for(let j=0;j<5;j++)for(let k=0;k<8;k++)c.fillRect(8+k*27,6+j*13,10,5)
 }),0,1.407,.291,.114,.065,0,.102)
}
function head(b,hero,skin){
 let hair=hero?0x281d19:0x151517
 b.form(skin,[[1.456,.079,.073],[1.563,.067,.071,0,-.016],[1.615,.057,.066,0,-.029]],20)
 if(hero)return travellerHead(b,skin)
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
export function human(root,style=0){
 const hero=!style,base=group(root),body=group(base),arms=[],legs=[]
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
 const shirt=hero?0x345a62:[0,0xe6dab6,0xb85738,0x3d7276,0x764356,0x324654,0xb08929,0x373940,0xe6a788][style]||0x715e95
 const pants=hero?0x887253:style===1?0x363638:0x34445a
 const b=new Batch(cloth)
 // The hero's pelvis and spine rotate about the hip line. Each child retains
 // its authored rest coordinates so the static model export stays in sync.
 const chest=hero?group(body,0,.973,0):body
 const upper=hero?group(chest,0,-.973,0):body
 const neck=hero?group(upper,0,1.514,-.014):null
 const bag=hero?group(upper,0,1.432,.134):null
 const hips=hero?new Batch(cloth):b
 if(hero){
  const skull=new Batch(cloth),satchel=new Batch(cloth)
  head(skull,true,skin)
  skull.finish(neck,0,-1.514,.014).name='Traveller · head'
  pack(satchel)
  satchel.finish(bag,0,-1.432,-.134).name='Traveller · pack'
 }else head(b,false,skin)
 hips.form(pants,[[.858,.11,.088],[.92,.161,.122],[1.022,.151,.114]])
 if(hero)hips.finish(body).name="Traveller · pelvis"
 if(hero)fabric(b,shirt,[[.939,.17,.131],[.98,.18,.136],[1.044,.169,.125],[1.074,.173,.133],[1.108,.157,.118],[1.244,.169,.121],[1.338,.191,.132],[1.424,.206,.134],[1.459,.185,.107],[1.517,.078,.078]],1.41)
 else b.form(shirt,[[.962,.155,.112],[.986,.17,.122],[1.008,.164,.121],[1.028,.167,.124],[1.061,.15,.111],[1.084,.161,.118],[1.157,.148,.107],[1.21,.158,.11],[1.32,.174,.129],[1.386,.191,.126],[1.442,.19,.114],[1.475,.151,.09],[1.506,.088,.079]],hero?36:12,.047)
 b.form(hero?0x143f49:shirt,[[1.472,.109,.093],[1.5,.093,.084],[1.548,.077,.078]],20)
 if(hero){
  for(let i of both){
   b.form(0x365962,[[1.385,.002,.003,i*.034,-.142],[1.461,.033,.008,i*.055,-.117,.42],[1.497,.026,.016,i*.066,-.088,.56],[1.533,.01,.009,i*.064,-.063]],15)
  }
  b.form(0x2b4a52,[[.945,.016,.004,0,-.131,.38],[1.05,.016,.005,0,-.134,.36],[1.167,.016,.005,0,-.122,.41],[1.382,.016,.005,0,-.138,.42],[1.434,.017,.006,0,-.136,.42]],16)
  b.soft(0x3b5f63,-.064,1.311,-.125,.087,.084,.018,.161,0,.221)
  b.soft(0x28474d,-.064,1.346,-.136,.089,.023,.01,.139,0,.221)
  for(let j=0;j<6;j++)b.ball(0xaea585,0,.998+j*.08,-[.14,.135,.127,.134,.138,.144][j],.005)
 }
 b.finish(upper).name=hero?'Traveller · shirt':'Pedestrian'
 for(let i of both){
  const arm=group(upper,i*.18,1.422,0),a=new Batch(cloth)
  if(hero){
   fabric(a,shirt,[[-.213,.069,.074,.042*i],[-.154,.073,.079,.042*i],[-.057,.066,.081,.023*i],[.008,.059,.075],[.036,.044,.053,-.014*i],[.05,.022,.027,-.032*i]],i)
   fabric(a,0x42656c,[[-.222,.069,.074,.047*i],[-.191,.074,.079,.044*i],[-.174,.071,.075,.043*i]],2*i)
   a.form(0x26434a,[[-.223,.069,.074,.047*i],[-.217,.071,.075,.047*i]],28)
  }else{
  a.form(shirt,[[-.182,.057,.063,.041*i],[-.145,.059,.066,.036*i],[-.037,.056,.071,.019*i],[.018,.045,.057],[.044,.021,.036,-.014*i]],14,.025)
  a.form(hero?0x133943:shirt,[[-.195,.06,.064,.044*i],[-.151,.061,.068,.04*i]])
  }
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
  if(hero){
   fabric(thigh,pants,[[-.458,.055,.062,.037*i],[-.431,.069,.076,.036*i],[-.396,.07,.079,.035*i,-.006],[-.352,.073,.077,.034*i],[-.262,.074,.083,.031*i],[-.127,.091,.103,.017*i],[-.067,.092,.11,.005*i],[.053,.079,.081]],i*.729)
   fabric(calf,pants,[[-.44,.062,.07,.026*i,.012],[-.419,.065,.072,.026*i,.014],[-.396,.063,.066,.026*i,.011],[-.369,.071,.073,.026*i,.014],[-.335,.061,.068,.023*i,.007],[-.282,.058,.063,.02*i,.008],[-.161,.069,.084,.017*i,.016],[-.112,.072,.081,.012*i,.013],[-.055,.066,.076,.009*i,.007],[-.032,.069,.077,.004*i],[.01,.066,.072],[.046,.054,.058]],i*1.31)
   thigh.soft(0x776349,.102*i,-.212,.005,.055,.173,.147,.181)
   thigh.soft(0x8f7656,.125*i,-.162,.005,.018,.052,.141,.106)
   thigh.soft(0x72593e,.015*i,-.067,.098,.121,.114,.024,.155)
   thigh.soft(0x84694d,.015*i,-.035,.112,.122,.035,.016,.093)
   thigh.ball(0x4f4230,.016*i,-.042,.121,.006,.006,.004)
   calf.form(0x725b42,[[-.444,.064,.072,.026*i,.012],[-.431,.066,.073,.026*i,.012]],26,.023)
  }else{
  thigh.form(pants,[[-.451,.049,.059,.037*i],[-.42,.064,.069,.036*i],[-.396,.062,.068,.036*i],[-.363,.066,.068,.036*i],[-.152,.082,.091,.024*i],[-.048,.085,.098,.003*i],[.06,.068,.072]],18,.045)
  calf.form(pants,[[-.431,.052,.061,.026*i,.011],[-.413,.058,.064,.026*i,.011],[-.399,.055,.058,.026*i,.008],[-.385,.059,.057,.026*i,.008],[-.354,.049,.057,.024*i,.003],[-.202,.062,.072,.017*i,.009],[-.126,.068,.078,.01*i,.01],[-.071,.06,.067,.01*i],[-.046,.064,.068],[0,.06,.067],[.041,.046,.051]],17,.05)
  }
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
 base.rig={body,chest,neck,bag,legs,arms,shade}
 if(hero)return animateTraveller({base,body,chest,neck,bag,legs,arms,shade})
 pedestrians[style]=base.clone()
 return animate(base,body,legs,arms)
}
function animate(base,body,legs,arms){
 base.rig={body,legs,arms}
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
