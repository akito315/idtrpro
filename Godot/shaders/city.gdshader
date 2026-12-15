shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D pigment : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wear : filter_linear_mipmap,repeat_enable;
uniform sampler2D flake : source_color,filter_linear_mipmap,repeat_enable;
uniform int family;
uniform vec4 expression;
uniform vec3 lag;
uniform vec2 knee_plane;
uniform vec2 gaze;
uniform vec3 knee_left;
uniform vec3 knee_right;
uniform vec3 hip_left;
uniform vec3 hip_right;
uniform vec3 heel_left;
uniform vec3 heel_right;
uniform float wetness=0.;
uniform float rain=0.;
uniform float metres=3.0;
uniform float dusk;
uniform bool terrain=false;
uniform bool perimeter_batch=false;
uniform vec2 map_extent;
varying vec3 loc;
varying vec3 wall;
varying vec3 nw;
varying vec3 tint;

float ground(vec2 p){
 return smoothstep(0.,33.,abs(p.y+.31*p.x+23.)-24.)*(1.75*sin(p.y*.022)*cos(.027*p.x)+1.08*sin(.034*p.x+.017*p.y)+4.7*exp(-dot(p-vec2(104.0,51.0),p-vec2(104.0,51.0))*.00095));
}
void vertex(){
 if(family==20){
  // Vertical deltas match the Lids, Smile and Brows keys on the Blender rig.
  VERTEX.y+=dot(CUSTOM0.xyz,expression.xyz);
  float weight=max(0.,CUSTOM0.w);
  float strand=CUSTOM0.w>=-1.0?max(0.,-CUSTOM0.w):0.;
  if(CUSTOM0.w<=-4.)VERTEX.y-=.011*gaze.y*(-4.-CUSTOM0.w);
  else if(CUSTOM0.w<=-2.)VERTEX.x+=.002*gaze.x*(-2.-CUSTOM0.w);
  float wind=sin(expression.w*2.37+VERTEX.y*8.+VERTEX.x*12.);
  VERTEX.xz+=weight*(lag.xz+vec2(.015,.009)*wind);
  VERTEX.y+=weight*(abs(lag.x)*.22+abs(lag.z)*.26+.005*wind);
  // Keep the front folds outside each bent knee in skinned object space.
  float knee=mix(knee_plane.x,knee_plane.y,smoothstep(-.04,.04,VERTEX.x));
  float fold=weight*(1.-smoothstep(.10,.38,abs(VERTEX.y-.51)))*(1.-smoothstep(-.04,.0,VERTEX.z));
  VERTEX.z-=fold*max(0.,knee+VERTEX.z+.045)*.87;
  if(weight>.001){
   for(int i=0;i<2;i++){
    vec3 centre=i==0?knee_left:knee_right;
    vec3 hip=i==0?hip_left:hip_right;
    vec3 heel=i==0?heel_left:heel_right;
    for(int limb=0;limb<2;limb++){
     vec3 axis=(limb==0?hip:heel)-centre;
     float along=clamp(dot(VERTEX-centre,axis)/max(.0001,dot(axis,axis)),0.,1.);
     vec3 radial=VERTEX-(centre+along*axis);
     float dist=length(radial);
     float radius=mix(.093,limb==0?.116:.063,along);
     VERTEX+=radial/max(.001,dist)*max(.0,radius-dist)*smoothstep(.02,.16,weight);
    }
   }
  }
  VERTEX.xz+=strand*(lag.xz*.04+.0028*vec2(wind,cos(expression.w*2.14)));
 }
 vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 wall=pos;
 loc=VERTEX;
 nw=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 tint=COLOR.rgb;
 if(terrain) {
  float dh=ground(pos.xz);
  VERTEX.y+=dh;
  if(family==9) VERTEX.y=-.024+dh*.96;
 }
 if(family==21){
  float hang=clamp(-VERTEX.y,0.,1.);
  VERTEX.z+=sin(VERTEX.x*38.+pos.x)*.026+.09*hang*sin(TIME*1.16+pos.z+VERTEX.x*6.2+VERTEX.y);
  VERTEX.x+=.054*hang*cos(TIME*1.34+pos.x*.84);
  VERTEX.y+=hang*(.02*cos(VERTEX.x*29.1+pos.x)+.02*sin(TIME*1.8+pos.x));
 }
 if(family==19){
  VERTEX.y+=.036*sin(TIME*1.7+pos.z*3.64+pos.x*1.7);
  VERTEX.xz+=vec2(.13*sin(TIME*.68+pos.z),.39*sin(TIME*.51+pos.x*.45));
 }
 if(family==15){
  float wave=sin(TIME*1.66+pos.z*.82+pos.x*.68)*.076+.028*sin(TIME*3.4+pos.x);
  VERTEX.x+=wave*(1.-fract(UV.y*2.));
 }
 if(family==10){
  float gust=sin(TIME*1.31+.46*pos.z+.27*pos.x)+.44*sin(TIME*2.7+pos.y+pos.z);
  VERTEX.x+=.057*gust;
  VERTEX.y+=.017*sin(4.51*TIME+pos.x*11.+pos.z*8.)+.016*gust;
 }
}
float hash(vec2 p){
 vec3 k=fract(p.xyx*vec3(.1031,.1030,.0973));
 k+=dot(k,k.yzx+33.33);
 return fract((k.x+k.y)*k.z);
}
vec3 soft_n(vec3 n,vec2 uv,vec3 p,vec3 bump){
 vec3 a=dFdx(p),b=dFdy(p);
 vec2 u=dFdx(uv),v=dFdy(uv);
 vec3 x=cross(b,n),y=cross(n,a);
 vec3 t=x*u.x+y*v.x,bt=x*u.y+y*v.y;
 float q=inversesqrt(max(1e-14,max(dot(t,t),dot(bt,bt))));
 return normalize(n*bump.z+(t*bump.x+bt*bump.y)*q);
}
void fragment(){
 vec3 n=normalize(nw),an=abs(n),P=wall;
 // In city.pak only this combined batch holds the outer walls and the bridge railings.
 // Clip the narrow strips at the map extent, leaving interior bridge railings intact.
 if(perimeter_batch && any(lessThan(abs(abs(P.xz)-map_extent),vec2(.21)))) discard;
 float view_dist=length(VERTEX);
 vec3 col=pow(max(tint,vec3(.003)),vec3(2.0));
 if (OUTPUT_IS_SRGB)col=pow(col,vec3(.4545));
 float facing=1.0-step(.61,an.y);
 vec3 side=normalize(vec3(n.z+.0000001,0.,-n.x));
 vec2 metric=mix(vec2(P.x,-P.z),vec2(dot(side,P),P.y),facing);
 vec2 st=metric/metres;
 float rough=.76;
 vec3 extra=vec3(0);
 if(family<=6){
  vec3 look=texture(pigment,st).rgb;
  vec3 maps=texture(arm,st).rgb;
  vec3 bump=texture(relief,st).xyz*2.-1.;
  vec3 weather=texture(wear,st*.237+vec2(.23,.79)).rgb;
  float tonal=dot(look,vec3(.24,.63,.13));
  float variation=clamp(tonal*(OUTPUT_IS_SRGB?1.74:3.4),.23,1.65);
  float detail=1.-smoothstep(12.,48.,view_dist);
  rough=clamp(maps.g,.29,.96);
  if(family==0 || family==1){
   // Local loss of plaster exposes the substrate along water lines and wall bases.
   float drip=texture(wear,vec2(metric.x*.14,metric.y*.021)).g;
   float runoff=1.-smoothstep(.15,.6,drip+.18*weather.r-.16);
   float y=max(0.,P.y);
   float foot=1.-smoothstep(.04,1.05,y+.27*(weather.g-.65));
   float crust=texture(wear,st*.73).g;
   float chips=smoothstep(.73,.79,weather.g*.38+crust*.33+weather.b*.29+foot*.135+runoff*.09);
   vec3 coat=col*(.32+variation*.67)*(.84+maps.r*.16);
   vec3 brick=texture(flake,metric/3.6).rgb;
   col=mix(coat,brick*.92,family==1?.84:chips*facing*.72);
   col*=1.-.27*runoff-.37*foot;
   col=mix(col,vec3(.174,.205,.091),.43*foot*weather.b*facing);
   vec2 trickle=vec2(metric.x*2.8+.08*sin(metric.y*8.),metric.y*.24);
   float streak=smoothstep(.54,.78,texture(wear,trickle).r)*runoff;
   col*=1.-.16*streak;
   bump.xy*=1.+chips*.54;
   rough=mix(rough,.39,foot*.38+streak*.26);
  }else if(family==2){
   col=mix(col*(.62+.49*variation),look,.32);
   vec2 q=abs(fract(metric*vec2(.645,.848))-.5);
   col*=1.-.23*smoothstep(.491,.498,max(q.x,q.y))*detail;
   rough=.34+.36*maps.g;
  }else if(family==3){
   col=mix(look,col*variation,.35);
   METALLIC=.33*maps.r;
  }else if(family==4 || family==5){
   // Aggregate, damp patches and a low angle sky reflection.
   float t=texture(wear,P.xz*.051).b;
   float wet=family==4?smoothstep(.501,.662,t*.69+weather.g*.204+maps.g*.107+.051*dusk+.184*rain):.0;
   col=mix(col*variation,look,family==4?.53:.41)*(.935-.32*wet);
   if(family==4&&max(tint.r,tint.g)>.62)col=mix(col,tint,.7);
   rough=mix(.81,.17,wet);
   bump.xy*=1.-.85*wet;
   float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
   float light=pow(max(0.,dot(reflect(-VIEW,NORMAL),normalize((VIEW_MATRIX*vec4(-.31,.39,-1.,0.)).xyz))),39.);
   extra+=wet*f*mix(vec3(.105,.138,.16)+vec3(.38,.26,.12)*light,vec3(.09,.13,.21),dusk);
  }else col*=.51+.57*variation;
  NORMAL=soft_n(NORMAL,st,VERTEX,vec3(bump.xy*.82*detail,max(.39,bump.z)));
  AO=maps.r;
 }else if(family==7){
  vec4 plate=texture(pigment,UV);
  if(plate.a<.51)discard;
  col=plate.rgb;extra=col*(.074+1.04*dusk);
 }else if(family==8){
  vec3 R=reflect(normalize(P-CAMERA_POSITION_WORLD),n);
  vec2 cell=floor(metric*vec2(.498,.302));
  float lit=hash(cell),f=pow(1.-abs(dot(normalize(P-CAMERA_POSITION_WORLD),n)),3.);
  float outline=.06+.178*hash(vec2(floor(atan(R.z,R.x)*20.),1.));
  vec3 sky=mix(vec3(.126,.172,.19),vec3(.41,.586,.747),smoothstep(outline,outline+.018,R.y));
  extra=sky*(.28+.59*f)*(.93-.77*dusk)+vec3(1.,.95,.77)*pow(max(dot(R,normalize(vec3(-.31,.39,-1.))),0.),64.)*(1.-dusk);
  vec2 blind=fract(metric*vec2(.498,.302));
  float frame=smoothstep(.015,.033,min(blind.x,blind.y))*(1.-smoothstep(.972,.997,max(blind.x,blind.y)));
  extra+=dusk*step(2.75,P.y)*smoothstep(.48,.79,lit)*vec3(1.,.684,.367)*frame*(.56+.32*step(.25,fract(P.y*6.)));
  // Shallow interior parallax behind the office glazing.
  vec3 ray=normalize(P-CAMERA_POSITION_WORLD);
  vec2 into=vec2(dot(side,ray),ray.y)/max(.26,abs(dot(n,ray)));
  vec2 pane=blind+into*.53;
  float room=hash(cell+floor(pane));
  float ceiling=step(.91,fract(pane.y))*step(.33,room);
  float shutter=step(.68,lit)*step(.51,blind.y)*smoothstep(.05,.24,fract(metric.y*10.));
  float glass=frame*step(1.2,P.y);
  // Broken-up skyline, horizontal light shelves and occasional half-lowered blinds.
  float sector=hash(cell*vec2(.83,.49));
  float height=hash(vec2(floor(atan(R.x,R.z)*34.),2.))*.28;
  float silhouette=1.-smoothstep(height-.012,height+.016,R.y);
  extra*=1.-silhouette*.44*(1.-f);
  float shelf=step(.953,fract(pane.y+sector*.041));
  float halfblind=step(.62,sector)*step(.28+.43*room,blind.y);
  col=mix(col,vec3(.18,.156,.123),glass*halfblind*.33);
  extra+=glass*(shelf*.071+halfblind*.059)*vec3(.96,.87,.69);
  col*=.51+.39*lit;
  extra*=.78+.33*room;
  extra+=glass*vec3(.17,.143,.108)*(ceiling*.31+shutter*.32+.22*room);
  extra+=dusk*glass*ceiling*vec3(.25,.24,.21);
  rough=.143+.077*sector; METALLIC=.31;
 }else if(family==9||family==18){
  vec2 wp=P.xz*.083;
  vec3 rip=texture(relief,wp+TIME*.016).rgb+texture(relief,wp.yx*.54+TIME*.019).rgb-1.;
  NORMAL=soft_n(NORMAL,wp,VERTEX,vec3(rip.xy*.453,.84));
  col=vec3(.066,.253,.287);
  extra=vec3(.425,.502,.536)*(.13+.61*pow(1.-max(0.,dot(NORMAL,VIEW)),3.))*(1.-.66*dusk);
  rough=.166; METALLIC=.22;
  if(family==18){
   vec2 drift=P.xz*vec2(.33,.102)+vec2(.003,TIME*.037)+rip.xy*.047;
   float scum=texture(wear,drift).b;
   float patch=texture(wear,drift*.37).g;
   float eddy=texture(pigment,wp+drift*2.2).g;
   float edge=1.-smoothstep(.2,5.8,min(abs(P.x),abs(84.15-P.x))+scum*2.);
   col=mix(vec3(.119,.158,.083),vec3(.35,.243,.103),patch*1.38-eddy*.32);
   float film=smoothstep(.51,.697,patch*.5+scum*.26+eddy*.21+.18*edge);
   col=mix(col,vec3(.64,.55,.354),film);
   extra*=.43;
   rough=.296+.43*film;
   METALLIC=.11;
  }
 }else if(family==10){
  float leaf_light=clamp(.38+n.y*.38+.24*texture(wear,P.xz*.73).g,0.,1.);
  col*=.57+.67*leaf_light;
  extra=col*(.067+.11*max(0.,-dot(n,normalize(vec3(-.31,.39,-1.)))))*(1.-.83*dusk);
 }else if(family==11){
  float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
  float film=texture(wear,loc.xz*.82+loc.y*.38).r;
  float dirt=(1.-smoothstep(.03,.73,loc.y))*smoothstep(.33,.8,film);
  rough=.29+.23*dirt-.092*rain;
  METALLIC=.24;
  col=mix(col,vec3(.21,.137,.088),.34*dirt);
  extra+=vec3(.18,.202,.245)*rim*(1.-.71*dusk);
 }
 else if(family==12){
  float rust=smoothstep(.63,.71,texture(wear,st).g);
  col=mix(col,vec3(.43,.192,.081),rust*.51);
  rough=.416+.3*rust;METALLIC=.38;
 }else if(family==13){
  col*=.82+.35*texture(pigment,st).r;
 }else if(family==20){
  vec2 fabric=vec2(loc.x+loc.z*.63,loc.y+loc.z*.17);
  float skin=clamp(UV2.y,0.,1.);
  float hair=clamp(-UV2.y,0.,1.);
  float cornea=step(1.5,UV2.y);
  if(UV2.x>.005){
   vec3 texel=textureLod(pigment,UV,clamp(log2(max(.5,view_dist*.31)),0.,6.)).rgb;
   col=mix(col,texel*mix(.82,.91,skin),clamp(UV2.x,0.,1.));
  }
  float wash=texture(wear,fabric*3.).r;
  float weave=texture(wear,fabric*6.).r;
  float grain=texture(flake,fabric*2.).r;
  float ao=.63+.31*smoothstep(.0,.84,loc.y);
  col*=ao*mix(.81+.135*wash+.145*weave+.107*grain,1.,skin);
  float facing_angle=clamp(dot(NORMAL,VIEW),0.,1.);
  float pores=texture(wear,fabric*38.).r;
  float micro=texture(flake,fabric*29.).r;
  rough=mix(.74+.12*weave,.49+.23*pores,skin);
  SPECULAR=mix(.17,.27,skin);
  rough=mix(rough,.64+.19*wash,hair);
  SPECULAR=mix(SPECULAR,.16,hair);
  rough=mix(rough,.19,cornea);
  SPECULAR=mix(SPECULAR,.38,cornea);
  col*=mix(1.,.94,cornea);
  col*=.957+.071*pores+.036*micro;
  vec3 strands=texture(relief,fabric*vec2(8.,1.4)).xyz*2.-1.;
  vec3 pore=texture(relief,fabric*26.).rgb*2.-1.;
  vec3 threads=texture(relief,fabric*vec2(13.,22.)).xyz*2.-1.;
  float textile=(1.-skin)*(1.-hair);
  NORMAL=normalize(NORMAL+strands*.124*hair+pore*.054*skin*(1.-cornea)+threads*.051*textile);
  rough=clamp(rough+.041*(threads.r+threads.g)*textile,.07,.94);
  float wet_cloth=max(wetness,rain*.88);
  rough=mix(rough,.28,wet_cloth*.74);
  col*=1.-wet_cloth*mix(.27,.083,skin);
  extra+=pow(facing_angle,12.)*vec3(.065,.052,.031)*skin;
  // Diffuse bounce off the pavement and the open sky on shadowed faces.
  float bounce=clamp(dot(n,normalize(vec3(.73,.54,.35))),0.,1.);
  extra+=col*(.018+.135*bounce)*(1.-.74*dusk);
  extra+=skin*(1.-cornea)*vec3(.019,.009,.006)*(1.-dusk*.75);
  float rim=pow(1.-facing_angle,3.);
  extra+=col*(.036+.17*rim)*(1.-cornea)*mix(vec3(.92,.94,1.),vec3(1.,.56,.41),skin);

 }
 if(family==21){
  float band=1.-smoothstep(.009,.014,abs(abs(UV.y-.5)-.426));
  col=tint*(.53+.29*texture(pigment,UV).r+.105*cos(loc.x*38.+P.x));
  col=mix(col,vec3(.84,.68,.41),band*.58);
  rough=.91;
 }
 if(family==22){
  col=tint*(.68+.32*texture(pigment,st).r);
  rough=.61;
  if(tint.r>.91 && tint.g>.71)extra+=col*(.29+1.55*dusk);
 }
 if(family==15){
  vec4 leaf=texture(pigment,UV);
  if(leaf.a<mix(.42,.19,smoothstep(9.,58.,view_dist)))discard;
  col=leaf.rgb*tint*vec3(.77,.79,.64)*(.67+.3*smoothstep(2.,6.,P.y));
  extra=col*.18;
  rough=.85;
  NORMAL=normalize(NORMAL*.52+(VIEW_MATRIX*vec4(0.,.62,0.,0.)).xyz);
 }
 if(family==16){col=texture(pigment,st).rgb*vec3(.51,.74,.37);}
 if(family==19){col*=.74;rough=.47;}
 if(family==17){col*=.47+texture(pigment,st).rgb*.93;rough=.54;}
 if(family!=20 && family!=15 && family!=13 && family!=7 && family!=8 && tint.r>.89 && tint.g>.603)extra+=vec3(1.32,.82,.337)*dusk;
 if(family<=6 || family==11 || family==12){
  float sheen=rain*(.23+.52*max(0.,n.y));
  rough=mix(rough,.109,sheen);
  col*=1.-sheen*.27;
  extra+=vec3(.13,.154,.18)*sheen*pow(1.-max(.0,dot(NORMAL,VIEW)),2.);
 }
 ALBEDO=col;
 ROUGHNESS=rough;
 EMISSION=extra;
}
