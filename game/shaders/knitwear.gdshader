shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Shared by the costume and face. Slot 5 belongs to eye fixation.
instance uniform vec4 resident_detail : instance_index(6) = vec4(0.0);
uniform sampler2D cotton:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D fold:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D shade:hint_default_white,filter_linear_mipmap,repeat_disable;
uniform sampler2D slub:filter_linear_mipmap,repeat_enable;
uniform vec3 dye:source_color=vec3(.88,.79,.71);
uniform float oxford=0.;
uniform float stripes=0.;
uniform float simple=0.;
uniform sampler2D twill:filter_linear_mipmap_anisotropic,repeat_disable;
void vertex(){
 float height=textureLod(twill,UV,.847).a-.5;
 VERTEX+=NORMAL*max(.082*height,height)*.00461;
}
void fragment(){
 vec3 ink=texture(cotton,UV).rgb;
 vec4 cut=texture(twill,UV);
 vec3 crease=texture(fold,UV).rgb;
 float ao=texture(shade,UV).r;
 bool sleeve=simple<.5 && UV.y>.512 && UV.x>.761;
 bool shirt=(UV.y<.446)||sleeve;
 vec3 pigment=ink;
 if(shirt){
  float w=UV.x;
  float v=UV.y;
  float line=sleeve?(UV.y-.672):w;
  float pitch=(simple>.5?46.:30.);
  float phase=fract(line*pitch);
  float tape=1.-smoothstep(.018,.063,abs(phase-.28));
  float base=1.-smoothstep(.076,.391,fwidth(line)*pitch);
  vec3 detail=texture(slub,UV*3.16).rgb-.5;
  vec2 rnd=UV*1582.;
  float warp=cos(rnd.x*6.283)*sin(rnd.y*6.283);
  float fine=warp*(1.-smoothstep(.13,1.1,length(fwidth(rnd))));
  pigment=dye*(.693+.169*detail.y+.223*detail.x+.108*fine);
  float band=base*tape*mix(stripes,.29+.18*resident_detail.z,abs(resident_detail.z));
  pigment*=vec3(1.)+resident_detail.y*vec3(.12,.04,-.094);
  pigment=mix(pigment,pigment*vec3(.41,.43,.48),.74*band);
  if(simple<.5){
   float edge=1.-smoothstep(.008,.021,w-.456);
   if(w>.48)edge=smoothstep(.485,.501,w)*(1.-smoothstep(.502,.512,w));
   else edge=smoothstep(.444,.452,w)*(1.-smoothstep(.456,.471,w));
   float rib=smoothstep(.003,.199,ink.r-ink.g);
   pigment*=1.-.307*rib;
  }
  // Broad light on texturing; inverse view transform keeps a subtle
  // upward fill on the lit shoulder in shadowed or indoor conditions.
  pigment*=.955+.093*clamp((mat3(INV_VIEW_MATRIX)*NORMAL).y,.0,1.);
  float ridge=smoothstep(.49,.78,cut.a);
  SPECULAR=.202+.054*ridge+.061*resident_detail.x;
  ROUGHNESS=.764+.057*resident_detail.z-.086*ridge-.212*resident_detail.x;
  RIM=.14;
  RIM_TINT=.871;
 }else{
  pigment*=mix(vec3(.86,.909,.957),vec3(.551,.549,.487),oxford);
  SPECULAR=.232;
  ROUGHNESS=.69;
 }
 ALBEDO=pigment*(1.-.156*resident_detail.x)*(.749+.251*cut.b)*(1.-.478*max(.0,.5-cut.a));
 AO=ao*cut.b;
 AO_LIGHT_AFFECT=.373;
 NORMAL_MAP=vec3(clamp(crease.xy+(cut.rg-.5)*.948,vec2(.064),vec2(.936)),1.);
 NORMAL_MAP_DEPTH=shirt?.827:.91;
}
