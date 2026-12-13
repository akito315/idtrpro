import * as T from 'three'
import {noiseTile} from './finish'
// Apply short-range, depth-tested ambient shadowing before the final display curve.
export function cinema(renderer){
 const size=new T.Vector2(), scale=new T.Vector2(),world=new T.Matrix4()
 const target=new T.WebGLRenderTarget(1,1,{depthTexture:new T.DepthTexture(1,1),samples:Math.min(4,renderer.capabilities.maxSamples)})
 const screen=new T.Scene(),camera=new T.OrthographicCamera(-1,1,1,-1,0,1)
 const grade=new T.ShaderMaterial({
  uniforms:{weather:{value:noiseTile()},fromView:{value:world},halfFrame:{value:scale},frame:{value:target.texture},depth:{value:target.depthTexture},pixels:{value:size}},
  depthTest:false,depthWrite:false,
  vertexShader:`varying vec2 st;void main(){st=uv;gl_Position=vec4(position.xy,0.,1.);}`,
  fragmentShader:`
  uniform highp sampler2D depth;
  uniform sampler2D frame,weather;
  uniform mat4 fromView;
  uniform vec2 halfFrame;
  uniform vec2 pixels;
  varying vec2 st;
  float z(vec2 uv){return .06/(1.-texture2D(depth,uv).x*(1.-.06/460.));}
  float slope(float t,float r){
   return clamp(t/r,-1.,1.)*(1.-smoothstep(.18,1.,abs(t)));
  }
  // Trace the reflected eye ray against the current view's depth buffer.
  vec3 wetSurface(vec3 diffuse, vec3 v,vec3 world,float jitter){
   vec2 uv=world.xz;
   float mask=texture2D(weather,uv*.037).r*.68+texture2D(weather,uv*.139).r*.25+texture2D(weather,uv*.47).r*.07;
   if(world.y>.028)mask=.064+texture2D(weather,uv*.083).r*.74+texture2D(weather,uv*.42).r*.153;
   float damp=smoothstep(.504,.615,mask);
   if(damp<.01)return diffuse;
   vec3 up=vec3(fromView[0].y,fromView[1].y,fromView[2].y);
   vec3 ray=normalize(v),delta=reflect(ray,up);
   float f=pow(max(.0,1.+dot(ray,up)),3.);
   vec2 ripple=(texture2D(weather,uv*.147).gb-.5)*(.011-.006*damp);
   vec3 ref=vec3(.239,.252,.256);
   float prev=.044;
   for(int j=1;j<=17;j++){
    float stepIndex=float(j)+jitter*.086;
    float travel=.073*stepIndex*stepIndex+.051*stepIndex;
    vec3 p=v+travel*delta;
    vec2 t=.5+.5*p.xy/(-p.z*halfFrame)+ripple;
    if(t.y>.996||t.y<.002||p.z>-.01)break;
    float dz=-p.z-z(t);
    if(dz>=.0&&dz<travel*.31+.39){
     for(int k=0;k<3;k++){
      float mid=.5*(prev+travel);
      p=v+mid*delta;
      t=.5+.5*p.xy/(-p.z*halfFrame)+ripple;
      if(-p.z>z(t))travel=mid;else prev=mid;
     }
     vec2 soft=vec2(.0008,.0011)*(1.+travel*.12);
     ref=(texture2D(frame,t).rgb*2.+texture2D(frame,t+soft).rgb+texture2D(frame,t-soft).rgb)*.25;
     break;
    }
    prev=travel;
   }
   return mix(diffuse,ref,damp*(.079+.396*f));
  }
  void main(){
   float d=z(st);
   vec3 c=texture2D(frame,st).rgb;
   float shadow=0.;
   float angle=fract(52.982*fract(dot(gl_FragCoord.xy,vec2(.06711,.005837))))*3.14159265;
   vec3 viewPos=vec3((st*2.-1.)*halfFrame,-1.)*d;
   vec3 w=(fromView*vec4(viewPos,1.)).xyz;
   if(d<46.&&abs(w.y)<.055&&w.y>-.011)c=wetSurface(c,viewPos,w,angle*.31831);
   vec2 dir=vec2(sin(angle),cos(angle));
   mat2 rot=mat2(.3624,.932,-.932,.3624);
   vec3 glow=vec3(0.);
   for(int i=0;i<9;i++){
    float r=(2.+float(i)*1.84)*pixels.y/900.;
    vec2 offset=r*dir/pixels;
    float scale=max(.014,.73*r*d/pixels.y);
    float h=slope(d-z(st+offset),scale)+slope(d-z(st-offset),scale);
    shadow+=clamp(h-.14,0.,1.);
    glow+=max(vec3(0.),texture2D(frame,st+offset*1.1).rgb-.62);
    dir=rot*dir;
   }
   c*=1.-.095*shadow*(1.-smoothstep(20.,72.,d));
   c+=glow*.049;
   c*=vec3(1.054,1.051,1.032);
   c+=vec3(.0007,.0038,.0068)*(1.-smoothstep(.04,.31,c.r));
   float radius=dot(st-.5,st-.5);
   c*=1.-.48*radius;
   c=mix(vec3(dot(c,vec3(.22,.715,.065))),c,.916);
   c=c*(1.193*c+.119)/(c*(.983*c+.319)+.086);
   c+=.00165*(angle-1.57);
   gl_FragColor=vec4(max(c,vec3(0.)),1.);
   #include <colorspace_fragment>
  }`
 })
 screen.add(new T.Mesh(new T.PlaneGeometry(2,2),grade))
 return (scene,cam,high)=>{
  if(!high){renderer.render(scene,cam);return}
  renderer.getDrawingBufferSize(size)
  world.copy(cam.matrixWorld);scale.set(1/cam.projectionMatrix.elements[0],1/cam.projectionMatrix.elements[5])
  target.setSize(size.x,size.y)
  renderer.setRenderTarget(target);renderer.render(scene,cam);renderer.setRenderTarget(null)
  renderer.render(screen,camera)
 }
}
