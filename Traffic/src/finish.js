// All surface variation is synthesised at startup. No external image sources.
import * as T from 'three'
export const night={value:0}
const size=512
let tile
export function noiseTile(){
 if(tile)return tile
 let state=37582
 const random=()=>(state=Math.imul(state,1664525)+1013904223>>>0)/4294967296
 const data=new Uint8Array(size*size*4)
 const sum=new Float32Array(size*size)
 const ease=x=>x*x*(3-2*x)
 for(let f=4;f<=size;f*=2){
  const r=Float32Array.from({length:f*f},random)
  for(let y=0;y<size;y++)for(let x=0;x<size;x++){
   const u=x*f/size,v=y*f/size,i=Math.floor(u),j=Math.floor(v),p=ease(u-i),q=ease(v-j)
   const lerp=j=>r[j*f+i]*(1-p)+r[j*f+(i+1)%f]*p
   sum[y*size+x]+=((1-q)*lerp(j)+q*lerp((j+1)%f)-.5)*Math.pow(f/4,-.41)
  }
 }
 for(let i=0;i<sum.length;i++){
  const bit=random(),s=sum[i]
  data.set([T.MathUtils.clamp(128+137*s,0,255),bit*255,255*random(),255],i*4)
 }
 tile=new T.DataTexture(data,size,size)
 tile.wrapS=tile.wrapT=T.RepeatWrapping
 tile.generateMipmaps=true;tile.magFilter=T.LinearFilter;tile.minFilter=T.LinearMipMapLinearFilter;tile.needsUpdate=true
 return tile
}
export function finish(type='stone'){
 const cloth=type==='cotton', road=type==='road',gloss=type==='paint',window=type==='window'
 const iron=type==='metal',masonry=type==='plaster'||type==='brick',wood=type==='teak'
 const m=new T.MeshPhongMaterial({vertexColors:true,shininess:window?52:gloss?66:iron?38:road?24:18,
  specular:window?0x9fb2bb:gloss?0x797571:iron?0x62605b:cloth?0x292522:road?0x584733:0x211e19})
 m.name=type
 m.onBeforeCompile=shader=>{
  shader.uniforms.wear={value:noiseTile()}
  shader.uniforms.night=night
  shader.vertexShader='varying vec3 pWorld;varying vec3 objectPos;\n'+shader.vertexShader.replace('#include <project_vertex>',`
    pWorld=(modelMatrix*vec4(transformed,1.)).xyz;
    objectPos=position;
    #include <project_vertex>
  `)
  shader.fragmentShader='uniform float night;uniform sampler2D wear;varying vec3 pWorld;varying vec3 objectPos;\n'+shader.fragmentShader
   .replace('#include <color_fragment>',`#include <color_fragment>
    vec3 P=${cloth||gloss?'objectPos':'pWorld'};
    vec3 N=abs(normalize(cross(dFdx(P),dFdy(P))));
    vec2 grainUV=N.y>max(N.x,N.z)?P.xz:(N.x>N.z?P.zy:P.xy);
    vec3 grain=texture2D(wear,grainUV*.47).rgb;
    vec3 stain=texture2D(wear,grainUV*.139).rgb;
    float rough=texture2D(wear,grainUV*4.).r;
    float dirt=smoothstep(.23,.57,stain.r*.72+grain.r*.28);
    float grit=texture2D(wear,grainUV*.19).b;
    float wearFactor=(stain.r-.5)*.31+(grain.r-.5)*.37+(grit-.5)*.42+(rough-.5)*.31;
    diffuseColor.rgb*=1.+${gloss?'.27':type==='marble'?'.3':cloth?'.19':window?'.15':'1.'}*wearFactor;
    ${type==='stone'||masonry?`
     float edge=smoothstep(.12,1.22,P.y+stain.r*.41);
     float rain=texture2D(wear,vec2(grainUV.x*1.14,P.y*.051)).r;
     float plume=texture2D(wear,vec2(grainUV.x*.17,P.y*.036)).r;
     float drip=rain*.31+plume*.39+grain.r*.16+rough*.14;
     diffuseColor.rgb*=mix(.49,1.,edge)*(.64+.38*dirt)*(.66+.59*drip);
     float erode=smoothstep(.65,.698,stain.r*.31+grain.r*.36+rough*.19+grit*.14);
     diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*.39+vec3(.033,.027,.022),erode);
    `:''}
    ${masonry?`
     float bare=smoothstep(.603,.631,drip*.42+grain.r*.306+rough*.19+grit*.059+.114*(1.-edge));
     diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.19,.149,.113)*(.4+grain.r),bare*.72);
     // Occluded plaster behind shop thresholds, water stains below cornices.
     float lintel=mod(P.y-1.297,3.159);
     float streak=smoothstep(2.32,3.14,lintel+.32*rain);
     diffuseColor.rgb*=1.-.3*streak*(1.-N.y);
     vec2 under=vec2(objectPos.z,P.y);
     float cavity=(1.-smoothstep(-1.45,.46,under.x))*(1.-smoothstep(2.98,3.46,under.y));
     diffuseColor.rgb*=mix(vec3(1.),vec3(.47,.38,.28),cavity);
    `:''}
    ${type==='brick'?`
     vec2 brick=grainUV*vec2(3.86,10.45)+.032*(rough-.5);
     brick.x+=mod(floor(brick.y),2.)*.5;
     vec2 q=abs(fract(brick)-.5);
     vec2 fw=min(vec2(.1),fwidth(brick)*.43);
     vec2 face=1.-smoothstep(vec2(.475,.45)-fw,vec2(.478,.465)+fw,q);
     float variation=texture2D(wear,(floor(brick)+.5)/512.,-3.).g;
     float grout=1.-face.x*face.y;
     diffuseColor.rgb=mix(diffuseColor.rgb*(.68+variation*.62),vec3(.154,.128,.091)*(.43+grain.r),grout*.86);
    `:''}
    ${type==='marble'?`
     float vein=texture2D(wear,vec2((grainUV.x+grainUV.y*.44)*.27,grainUV.y*.062)+grain.r*.054).r;
     vec2 joint=abs(fract(grainUV*vec2(.76,1.26))-.5);
     float seam=smoothstep(.491,.497,max(joint.x,joint.y));
     diffuseColor.rgb*=(.91+.16*vein-.102*smoothstep(.72,.88,vein))*(1.-.195*seam);
    `:''}
    ${wood?`
     float trunk=texture2D(wear,grainUV*vec2(1.95,.068)).r;
     float fiber=texture2D(wear,grainUV*vec2(10.8,.166)+.071*trunk).r;
     diffuseColor.rgb*=.569+.49*trunk+.369*fiber;
    `:''}
    ${iron?`
     float corrosion=smoothstep(.628,.727,.39*stain.r+.11*grain.r+.28*rough+.22*grit);
     diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.162,.073,.04)*(.6*grain.r+.4),corrosion*.89);
     diffuseColor.rgb*=.85+.21*texture2D(wear,vec2(grainUV.x*4.,P.y*.039)).r;
    `:''}
    ${cloth?`
     vec3 weave=texture2D(wear,grainUV*1.47).rgb;
     diffuseColor.rgb*=.715+.129*grain.b+.171*weave.r+.257*texture2D(wear,grainUV*17.).r;
    `:''}
    ${road?`
     vec3 asphalt=texture2D(wear,P.xz*.037).rgb;
     float damp=smoothstep(.515,.66,asphalt.r*.68+stain.r*.25+grain.r*.07+.114*night);
     vec2 paving=P.xz*2.66+.29*texture2D(wear,P.xz*1.71).rr;
     vec2 loc=fract(paving);
     vec2 edgePair=vec2(9.);
     for(int m=-1;m<=1;m++)for(int n=-1;n<=1;n++){
      vec2 cell=vec2(float(m),float(n));
      vec2 hit=texture2D(wear,(floor(paving)+cell+.5)/512.,-4.).gb;
      float r=length(cell+.19+.62*hit-loc);
      edgePair=vec2(min(edgePair.x,r),min(edgePair.y,max(edgePair.x,r)));
     }
     float split=edgePair.y-edgePair.x;
     float fissures=smoothstep(.445,.641,stain.r*.63+grain.r*.37)*(1.-smoothstep(10.,27.,length(vViewPosition)));
     diffuseColor.rgb*=1.-.73*(1.-smoothstep(.001,.048,split))*fissures;
     diffuseColor.rgb+=vec3(.039,.031,.018)*fissures*smoothstep(.081,.291,split);
     diffuseColor.rgb*=mix(vec3(1.18,1.11,1.01),vec3(.96,1.,1.03),night);
     vec3 pebble=texture2D(wear,P.xz*.117).rgb;
     float chipping=smoothstep(.582,.707,grain.r*.31+rough*.26+pebble.g*.43);
     float gritShade=.36+pebble.b*.49+grit*.51+stain.r*.312;
     if(P.y>.002&&P.y<.024)diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.074,.072,.068),.17+.81*chipping);
     diffuseColor.rgb*=gritShade*(1.-damp*.48)*(1.-chipping*.54);
     vec2 curb=abs(mod(P.xz+32.,64.)-32.);
     float tracks=min(curb.x,curb.y);
     diffuseColor.rgb*=1.-.247*exp(-7.*pow(abs(abs(tracks-3.23)-.81),2.));
     float cracks=abs(texture2D(wear,P.xz*.29+.007*rough).r-.373);
     diffuseColor.rgb*=1.-.46*(1.-smoothstep(.001,.022,cracks))*smoothstep(.52,.73,stain.r);
    `:''}
   `)
   .replace('#include <normal_fragment_maps>',`#include <normal_fragment_maps>
    normal=normalize(normal+(vec3(grit,rough,grain.b)-.5)*${road?'(.261-.208*damp)':window?'.012':gloss?'.026':'.094'});
    ${type==='brick'?'normal=normalize(normal+vec3(dFdx(grout)*.23,dFdy(grout)*.23,0.));':''}`)
   .replace('#include <opaque_fragment>',`
    float fr=pow(clamp(1.-dot(normal,normalize(vViewPosition)),0.,1.),3.);
    ${road?`outgoingLight+=mix(vec3(.12,.16,.22),vec3(.52,.38,.24),asphalt.r)*fr*(.02+.21*damp); `:''}
    ${window||gloss||iron?`
     vec3 R=inverseTransformDirection(reflect(-normalize(vViewPosition),normal),viewMatrix);
     float u=atan(R.x,R.z)*.72;
     float cityLine=texture2D(wear,vec2(floor(u*26.)/26.,.45)).r;
     float sunlit=pow(max(0.,dot(R,normalize(vec3(-.2,.357,-1.)))),64.);
     vec3 horizon=mix(vec3(.358,.341,.307),vec3(.195,.401,.601),smoothstep(.017,.617,R.y));
     vec3 refl=mix(vec3(.021,.025,.032)+vec3(.084,.068,.055)*cityLine,horizon,smoothstep(.097,.125,R.y+.201*(cityLine-.5)));
     outgoingLight+=(refl+vec3(1.,.697,.394)*sunlit)*(${window?'.245+.423':iron?'.027+.17':'.038+.37'}*fr);
    `:''}
    ${cloth?'outgoingLight+=vec3(.074,.057,.044)*fr;':''}
    ${iron||wood?'if(vColor.r>.89&&vColor.g>.54)outgoingLight+=vec3(.23,.129,.053);':''}
    if(night>.001){
     vec3 lampColor=vec3(1.,.558,.201);
     ${window?`float room=fract(sin(dot(floor(pWorld/vec3(2.3,3.28,2.61)),vec3(1.,17.,4.)))*17.731);
      outgoingLight*=1.-.81*night;
      outgoingLight+=lampColor*night*smoothstep(.48,.92,room)*.64*step(2.9,pWorld.y);`:''}
     ${gloss?`if(vColor.r>.83&&vColor.g>.64)outgoingLight+=night*vec3(1.,.8,.59);
      if(vColor.r>.32&&vColor.g<.038)outgoingLight+=night*vec3(.64,.023,.002);`:''}
     ${iron||wood||type==='stone'||type==='marble'?`if(vColor.r>.89&&vColor.g>.54)outgoingLight+=lampColor*night*2.6;`:''}
    }
    #include <opaque_fragment>`)
 }
 m.customProgramCacheKey=()=>type
 return m
}
