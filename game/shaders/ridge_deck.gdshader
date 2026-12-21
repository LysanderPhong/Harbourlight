shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D oak:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying float seed;
void vertex(){
 seed=UV2.x;
}
void fragment(){
 // Courses run across the trail. The 2.25 m bays contain 15 full boards.
 float course=UV.y*15.;
 vec2 fw=fwidth(vec2(UV.x,course));
 float board=floor(course);
 float n=fract(sin(board*31.29+8.89)*4185.79);
 float local=fract(course);
 float near_detail=1.-smoothstep(.11,.51,fw.y);
 float seam=1.-smoothstep(.008,.024+fw.y*.48,min(local,1.-local));
 float end=min(UV.x,1.-UV.x)*2.86;
 vec2 st=vec2(UV.x*.74+board*.139,UV.y*.49+n*.84+seed*.19);
 vec3 grain=textureGrad(oak,st,dFdx(UV)*vec2(.74,.49),dFdy(UV)*vec2(.74,.49)).rgb;
 vec3 timber=vec3(.264,.172,.102)*(.77+.21*seed+.17*n);
 timber*=clamp(vec3(.45)+grain*2.24,vec3(.43),vec3(1.51));
 timber=mix(timber,vec3(.151,.116,.078),.17);
 timber*=mix(.63,1.,smoothstep(.007,.24,end));
 float rivet=length(vec2(end-.226,(local-.5)*.15));
 float rail_wear=1.-smoothstep(.08,.6,abs(end-.82));
 timber*=1.+.12*rail_wear;
 float steel=(1.-smoothstep(.004,.008+.74*fw.x,rivet))*near_detail;
 ALBEDO=mix(timber*(1.-.76*near_detail*seam),vec3(.21,.215,.197),steel);
 METALLIC=.74*steel;
 ROUGHNESS=clamp(.68-.065*rail_wear+.08*n-.09*grain.r+.15*seam-.34*steel,.28,.96);
}