shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Narrow occlusion patches line up with the front and rear contact prints.
// One translucent surface for the whole chassis, regardless of axle count.
instance uniform vec4 tyres : instance_index(0)=vec4(.0);
instance uniform vec4 extent : instance_index(1)=vec4(.0);
varying vec2 yard;
void vertex(){
 yard=VERTEX.xz*extent.xy;
}
void fragment(){
 vec2 q=abs(UV-.5)*2.;
 q*=q;
 float d=sqrt(sqrt(dot(q,q)));
 float a=.69*(1.-smoothstep(.47,.991,d));
 if(tyres.w>.05){
  float x=abs(yard.x)-tyres.x;
  float z=min(abs(yard.y-tyres.y),abs(yard.y-tyres.z));
  if(extent.w>.5)z=min(z,abs(yard.y-extent.z));
  vec2 print_uv=vec2(x*1.16,z*.828)/tyres.w;
  float r=dot(print_uv,print_uv);
  float shadow=exp2(-r*1.52);
  float ground=(1.-smoothstep(.0,.263,r))*.723+.483*shadow;
  a=1.-(1.-clamp(ground,.0,.975))*(1.-a);
 }
 ALBEDO=vec3(.003,.004,.007);
 ALPHA=a;
}
