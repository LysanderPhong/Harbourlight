shader_type spatial;
render_mode blend_mix,unshaded,cull_disabled,depth_draw_never,shadows_disabled;
void fragment(){
 vec2 d=(UV-.5);
 ALBEDO=vec3(.003,.002,.001);
 ALPHA=exp2(-dot(d,d)*21.)*.931*(1.-smoothstep(.174,.249,dot(d,d)));
}
