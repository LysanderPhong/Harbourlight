shader_type spatial;
#include "res://shaders/gear_linkage.gdshaderinc"
uniform int family;
instance uniform float gear=1.;

void vertex(){
 fold_gear(VERTEX,NORMAL,family,gear);
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=mix(.53,.19,COLOR.a);
 METALLIC=mix(.18,.89,COLOR.a);
 if(UV2.y>.5){
  bool front=UV2.y<1.5;
  float turn=front?nose_leg.y:truck.z;
  float motion=front?nose_leg.z:truck.w;
  float r=length(UV);
  float a=atan(UV.y,UV.x+.00001)+turn;
  float aa=clamp(fwidth(r),.008,.095);
  float ring=1.-smoothstep(.103-aa,.103+aa,abs(r-.69));
  float holes=smoothstep(.23,.51,cos(a*10.))*ring;
  float bolts=smoothstep(.51,.78,cos(a*12.))*(1.-smoothstep(.042,.074,abs(r-.415)));
  float recess=mix(holes,.37*ring,motion);
  float collar=1.-smoothstep(.242-aa,.242+aa,r);
  float ridge=1.-smoothstep(.025,.065,abs(r-.92));
  float metal=.45+.26*ridge-.24*collar+.034*cos(28.*r);
  float face=metal-.44*recess+.33*bolts*(1.-motion);
  face+=.14*smoothstep(.05,.55,UV.x)-.105*smoothstep(.2,.42,r);
  ALBEDO=vec3(.97,.98,1.)*max(.023,face);
  METALLIC=.57+.26*ridge;
  ROUGHNESS=.35+.26*recess;
 }
}
