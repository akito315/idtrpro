shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
}
vec3 reconstruct(vec2 uv,mat4 inv_proj,bool gl_compat){
 float d=texture(depth_map,uv).r;
 vec4 t=inv_proj*vec4(uv*2.-1.,(gl_compat ? d*2.-1. : d),1.);
 return t.xyz/t.w;
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec3 raw=texture(frame,uv).rgb;
 vec3 p=reconstruct(uv,INV_PROJECTION_MATRIX,OUTPUT_IS_SRGB);
 vec3 normal=normalize(cross(dFdx(p),dFdy(p)));
 if(normal.z<0.)normal=-normal;
 float occ=0.;
 if(-p.z<45.){
  float radius=clamp(.16*-p.z,.29,1.25);
  vec2 screen_radius=vec2(PROJECTION_MATRIX[0][0],PROJECTION_MATRIX[1][1])*.5*radius/max(-p.z,.3);
  vec2 dir=vec2(.93,.37);
  for(int i=0;i<12;i++){
   dir=mat2(vec2(-.7374,.6755),vec2(-.6755,-.7374))*dir;
   float q=float(i+1)/12.;
   vec3 v=reconstruct(uv+dir*(.05+.95*q*q)*screen_radius,INV_PROJECTION_MATRIX,OUTPUT_IS_SRGB)-p;
   float h=length(v);
   occ+=max(dot(normal,v)/max(h,.0001)-.12,0.)*(1.-smoothstep(.02,radius,h));
  }
 }
 vec3 col=raw*clamp(1.-occ*.134,.51,1.);
 float y=dot(col,vec3(.21,.71,.08));
 col=mix(vec3(y),col,.88);
 col=mix(col,col*col*(3.-2.*col),.155);
 col+=vec3(.012,.017,.026)*(1.-smoothstep(.06,.6,y));
 col*=1.-.167*dot((uv-.5)*1.38,(uv-.5)*1.38);
 ALBEDO=col;
}
