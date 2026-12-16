shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D image : filter_linear, repeat_disable;
uniform sampler2D left_field : filter_linear, repeat_disable;
uniform sampler2D right_field : filter_linear, repeat_disable;
uniform bool separate=false;
uniform float night=0.;
varying float side;
void vertex(){
 side=VERTEX.y<-.082?sign(VERTEX.x):.0;
}
void fragment(){
 vec2 uv=vec2(1.-UV.x,UV.y);
 vec3 reflected;
 float light=.89;
 float edge=1.;
 if (abs(side)>.5 && separate){
  // Re-centre each convex mirror. Its UVs also cover the relevant part
  // of the centre mirror feed when independent views are off.
  vec2 local=(UV-vec2(.5+side*.28,.514))/vec2(-.41,.804);
  vec2 edge_xy=abs(local)*2.;
  float lens=clamp(dot(edge_xy*edge_xy,edge_xy),.0,1.);
  vec2 rim=.5+local*(.89+.103*lens);
  reflected=side<.0?texture(left_field,rim).rgb:texture(right_field,rim).rgb;
  edge=1.-.225*smoothstep(.87,1.,lens);
  light=.817;
 }else{
  reflected=texture(image,uv).rgb;
  edge=1.-.26*smoothstep(.969,1.,max(abs(uv.x-.5),abs(uv.y-.5))*2.);
 }
 ALBEDO=mix(vec3(.02,.038,.046),pow(clamp(reflected,vec3(.0),vec3(2.)),vec3(1.85))*light*edge,.87-.11*night);
}
