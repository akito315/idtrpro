shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
 vec2 p=(UV-.5)*2.;
 ALBEDO=vec3(.045,.029,.025);
 ALPHA=.43*pow(max(0.,1.-dot(p,p)),2.);
}
