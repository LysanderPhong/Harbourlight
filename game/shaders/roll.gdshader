shader_type spatial;
render_mode unshaded, cull_disabled, blend_mul, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D mask : filter_linear_mipmap, repeat_disable;
instance uniform vec4 frames;
instance uniform vec2 attenuation;
varying vec2 q;
void vertex(){
 q=VERTEX.xz/174.+.5;
}
float coverage(float k,vec2 st,float blur){
 vec2 dim=vec2(15.,18.);
 vec2 uv=(vec2(mod(k,15.),floor(k/15.))+st)/dim;
 return textureLod(mask,uv,blur).r;
}
void fragment(){
 float footprint=288.*max(length(dFdx(q)),length(dFdy(q)));
 float lod=clamp(log2(max(1.,footprint))+attenuation.y,.0,3.54);
 float cov=mix(coverage(frames.x,q,lod),coverage(frames.y,q,lod),frames.z);
 float fall=1.-smoothstep(.423,.494,max(abs(q.x-.5),abs(q.y-.5)));
 float v=frames.w*cov*fall*attenuation.x;
 // Multiplicative coverage leaves runway paint and surface detail intact.
 ALBEDO=mix(vec3(1.),vec3(.201,.294,.403),v);
 ALPHA=1.;
}
