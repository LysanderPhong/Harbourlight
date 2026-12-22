shader_type spatial;
render_mode unshaded, cull_disabled, blend_mul, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec4 legs;
uniform vec4 lengths;
instance uniform vec2 gap;
varying vec2 loc;
void vertex(){loc=VERTEX.xz;}
float patch(vec2 delta,vec2 size,float lift){
 vec2 q=delta/(size+.51*lift);
 return pow(max(0.,1.-dot(q,q)),2.)*(1.-smoothstep(.0,2.8,lift));
}
void fragment(){
 float x=abs(loc.x);
 float z=loc.y+lengths.z*.5;
 float main=patch(vec2(x-legs.x,z-legs.y),vec2(1.21,lengths.y),gap.x);
 float inner=patch(vec2(x-legs.z,z-legs.w),vec2(1.12,1.88+lengths.w),gap.x);
 float front=patch(vec2(x,z-lengths.x),vec2(.96,.95),gap.y);
 float ambient=patch(vec2(x,z-lengths.z*.77),vec2(7.7,lengths.z*.49),gap.x);
 ALBEDO=vec3(1.)-vec3(.79,.77,.72)*max(max(main,inner),front)-.115*ambient;
 ALPHA=1.;
}
