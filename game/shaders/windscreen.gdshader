shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_never;
#include "res://shaders/mirrors.gdshaderinc"
uniform sampler2D caps:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world;
varying vec3 local_axis;
varying vec3 wnormal;
varying vec3 local_point;
#include "res://shaders/panel_form.gdshaderinc"
void vertex(){
 form_panels(VERTEX,NORMAL);
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wnormal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 local_point=VERTEX;
 local_axis=NORMAL;
}
void fragment(){
 vec3 v=CAMERA_POSITION_WORLD-world;
 float dist=length(v);
 v/=max(dist,.001);
 vec3 n=normalize(wnormal);
 float mu=abs(dot(n,v));
 float fresnel=.046+.86*pow(1.-mu,4.);
 float facing=smoothstep(.37,.96,mu);
 float dark=clamp(UV2.x,.0,.46);
 float fade=smoothstep(33.,66.,dist);
 vec2 dirty=texture(weather,(local_point.xy+local_point.z*vec2(.49,.72))*.632).rg;
 float clear=.0;
 float backlit=.0;
 vec3 coated=normalize(n+vec3(dirty-.5,.0)*(.0037+.007*showers));
 if(showers>.03 && dist<12.67){
  vec2 plane=vec2(dot(local_point,vec3(.853,.0,.898)),-local_point.y+.129*local_point.z);
  vec3 lens=texture(caps,plane*2.783).rgb;
  clear=lens.b*showers*(1.-smoothstep(5.23,12.67,dist));
  if(abs(local_axis.z)>.5 && local_axis.z<.0 && local_point.z<-.71 && UV2.y<7.9){
   // The windward, swept region carries less rain than the quarter-lights.
   float middle=1.-smoothstep(.493,.738,abs(local_point.x));
   clear*=1.-.667*middle;
  }
  vec3 across=normalize(abs(n.y)>.961?vec3(1.,.0,.0):cross(vec3(.0,1.,.0),n));
  vec2 shift=lens.rg-.5;
  coated=normalize(coated+(across*shift.x+cross(n,across)*shift.y)*clear*1.594);
  backlit=clear*(.073+.416*smoothstep(.186,.459,length(shift)));
  NORMAL=normalize(mat3(VIEW_MATRIX)*coated);
 }
 vec3 ref=reflect(-v,coated);
 vec3 reflection=skyline(world,n,ref,dist+.86,.26);
 bool inside=dot(v,n)<.0;
 ALBEDO=inside?vec3(.009,.013,.018):vec3(.019,.033,.043)*(.48+(1.-facing)*.69);
 ROUGHNESS=.143+.059*dirty.r+.046*clear;
 METALLIC=.249;
 SPECULAR=.209;
 EMISSION=inside?vec3(.0014):reflection*vec3(.827,.981,1.)*(.311+fresnel*.819+fade*.029+backlit);
 ALPHA=inside?.382:clamp(.396+fresnel*.507+dark*.413+fade*.46+backlit*.754,.408,.977);
 if(UV2.y>7.9){
  vec2 q=(UV-.5)*2.;
  float edge=smoothstep(.766,.998,max(abs(q.x),abs(q.y)));
  float rib=sin(285.*local_point.x+3.14*local_point.y);
  ALBEDO=vec3(.015,.024,.033);
  ALPHA=inside?.021:clamp(.119+.229*fresnel+.221*edge,.121,.467);
  ROUGHNESS=.103+.035*edge+.012*rib;
  SPECULAR=.334;
  METALLIC=.093;
  EMISSION=reflection*vec3(.869,1.,1.112)*(.563+fresnel*.611);
 }
}
