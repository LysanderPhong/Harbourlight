shader_type spatial;
render_mode cull_back,depth_draw_never,blend_mix, specular_schlick_ggx;
uniform sampler2D interior : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 n;
varying vec3 p;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 v=normalize(CAMERA_POSITION_WORLD-p);
 vec3 r=reflect(-v,n);
 float f=pow(1.-clamp(dot(n,v),.0,1.),3.);
 vec2 coord=vec2(atan(r.x,r.z)*.15915494+.5,acos(clamp(r.y,-1.,1.))*.31830988);
 vec3 lobby=textureLod(interior,coord,2.7).rgb;
 vec2 border=min(UV,1.-UV);
 float seal=1.-smoothstep(.001,.01,min(border.x*2.,border.y));
 ALBEDO=vec3(.018,.028,.036);
 EMISSION=lobby*.55;
 SPECULAR=.51;
 ROUGHNESS=.172;
 ALPHA=clamp(.072+.315*f+.56*seal,.0,.88);
}
