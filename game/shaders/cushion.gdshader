shader_type spatial;
render_mode cull_disabled,blend_mix,unshaded,depth_draw_never,shadows_disabled;
void fragment(){
 vec2 p=2.*(UV-.5);
 float contact=1.-smoothstep(.0,.617,dot(p,p));
 float reach=1.-smoothstep(.04,.954,dot(p,p));
 ALBEDO=vec3(.008,.01,.012);
 ALPHA=contact*.59+reach*.36;
}
