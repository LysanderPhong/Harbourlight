shader_type spatial;
render_mode cull_disabled;
uniform float night=0.;
void fragment(){
 vec3 c=pow(COLOR.rgb,vec3(2.2));
 ALBEDO=c*.59;
 float illumination=UV2.x;
 EMISSION=c*(illumination>.5?1.65:.072+.178*max(dot(NORMAL,normalize(vec3(-.58,.56,.64))),0.)+.059*max(NORMAL.y,0.));
 ROUGHNESS=.71;
}