shader_type sky;
uniform float dusk=0.0;
uniform sampler2D clouds : repeat_enable,filter_linear_mipmap;
void sky(){
 vec3 d=EYEDIR;
 vec3 dir=normalize(vec3(-.31,.39,-1.));
 float tosun=distance(d,dir);
 float y=max(.0,d.y);
 vec2 st=d.xz/(y+.06)*.071;
 float vapor=texture(clouds,st).g*.72+texture(clouds,st*2.33).r*.28;
 vec3 azure=mix(vec3(.72,.63,.53),vec3(.095,.26,.49),smoothstep(.0,.68,y));
 azure=mix(azure,vec3(1.,.86,.669),smoothstep(.49,.63,vapor)*.52);
 azure+=vec3(.41,.28,.14)*exp(-7.*tosun)+vec3(3.,2.7,2.3)*exp(-29.*tosun);
 azure+=vec3(4.)*(1.-smoothstep(.019,.023,tosun));
 vec3 moon=mix(vec3(.093,.116,.185),vec3(.006,.013,.047),smoothstep(.0,.59,y));
 COLOR=mix(azure,moon,dusk);
}
