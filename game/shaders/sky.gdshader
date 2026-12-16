shader_type sky;
#include "res://shaders/gold.gdshaderinc"
uniform sampler2D panorama:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D cloud_field:source_color,filter_linear_mipmap,repeat_enable;
uniform float twilight=.0;
uniform float storm=.0;
uniform float midnight=.0;
float luma(vec3 c){return dot(c,vec3(.23,.68,.09));}
void sky(){
 vec3 d=EYEDIR;
 float v=clamp(d.y,.0,1.);
 vec2 q=SKY_COORDS;
 vec3 incident=textureLod(panorama,q,.0).rgb;
 float lum=luma(incident);
 vec3 c=incident;
 if(twilight+midnight+storm>.001){
  // Read real high and low marine clouds at separate angular heights.
  // The silver edging is independent of the blue cast of the ambient dome.
  vec2 a=vec2(q.x-.033,.5-asin(v*.968)*.318309886);
  vec2 b=vec2(q.x+.349,.5-asin(v*.815)*.318309886);
  vec3 field=textureLod(cloud_field,a,.25).rgb;
  vec3 upper=textureLod(cloud_field,b,1.32).rgb;
  float veil=clamp((field.r-field.b*.41)*2.21,.0,1.);
  float cover=smoothstep(.062,.609,veil+.196*upper.r+.115*storm);
  float trim=smoothstep(.29,.876,field.r*.772+upper.r*.381);
  float variation=dot(field,vec3(.36,.52,.12));
  float western=pow(clamp(cos((q.x-.6)*6.283185)*.5+.5,.0,1.),2.732);
  float horizon=exp2(-v*6.12);
  float glow=western*exp2(-v*3.72);
  vec3 clear=incident*vec3(.261,.665,1.126)+vec3(.004,.012,.024);
  clear=mix(clear,incident*vec3(.755,.831,.953),.88*horizon);
  vec3 ash=mix(vec3(.055,.084,.141),vec3(.221,.286,.364),.262+.603*variation);
  ash*=mix(vec3(.723,.831,1.),vec3(1.518,.936,.731),glow);
  ash+=trim*mix(vec3(.083,.094,.119),vec3(.684,.378,.215),smoothstep(.0,.784,glow));
  vec3 evening=mix(clear,ash,cover*(.783-.344*glow));
  evening+=glow*vec3(.321,.138,.038)*(1.-cover*.514);
  evening+=vec3(.078,.091,.106)*horizon;
  evening=mix(evening,incident*vec3(1.232,.954,.766),smoothstep(.501,.913,lum)*.481);
  c=mix(c,evening,twilight);
  vec3 moon=incident*vec3(.755,.841,1.)*(.896-.183*cover)+.136*ash*cover;
  c=mix(c,moon,midnight);
  vec3 cloud=(luma(c)*.712+variation*.193*(1.-midnight*.692)+.03)*vec3(.589,.718,.911);
  c=mix(c,cloud,storm*.884);
 }
 if(amber>.01)c=golden_sky(d,storm);
 COLOR=max(vec3(.001),c);
}
