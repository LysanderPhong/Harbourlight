shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/panel_form.gdshaderinc"
uniform sampler2D detail : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float night=.0;
uniform float warmth=.0;
uniform int style=0;
uniform float rough=.4;
uniform float metal=.0;
varying vec3 pos;
void vertex(){
 pos=VERTEX;
 form_panels(VERTEX,NORMAL);
}
void fragment(){
 vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 vec3 glow=vec3(.0);
 if(style==9){
  base*=texture(detail,UV).rgb;
  base*=mix(.637,.86,night);
  glow=base*(.121+night*1.019)*(UV2.x>.0?UV2.x:1.);
 }else if(style==12){
  float grain=texture(detail,vec2(pos.x*.37+pos.z*.25,pos.y*.461+pos.z*.06)).g;
  base*=.88+grain*.28;
  glow=base*.102;
 }
 // A separate recessed mesh behind the bright metal louvres. Fade to
 // the average cell colour before this pattern falls below two pixels.
 if(UV2.x>8.51){
  vec2 p=pos.xy*vec2(59.2,93.73);
  float level=1.-smoothstep(.216,.829,max(fwidth(p.x),fwidth(p.y)));
  float even=mod(floor(p.y),2.);
  vec2 a=abs(fract(p+vec2(.5*even,.0))-.5);
  float ribs=max(a.x,a.x*.5+a.y*.773);
  float weave=smoothstep(.386,.456,ribs);
  base=mix(vec3(.007,.009,.012),mix(vec3(.002,.002,.003),vec3(.044,.049,.052),weave),level);
  glow=vec3(.006,.0065,.0075)*weave*level;
 }
 float rim=1.-abs(dot(NORMAL,VIEW));
 vec3 glint=mix(vec3(.005,.011,.017),vec3(.063,.079,.098),rim*rim);
 glow+=glint*metal*(1.-rough)*(.72+.28*warmth);
 float shade=clamp(COLOR.a,.089,1.);
 AO=.226+.774*shade;
 AO_LIGHT_AFFECT=.243;
 glow*=.46+.54*shade;
 ALBEDO=clamp(base*(.628+.372*shade),vec3(.0001),vec3(1.));
 ROUGHNESS=rough+.058*(1.-shade);
 METALLIC=metal;
 EMISSION=clamp(glow,vec3(.0),vec3(2.82));
 CLEARCOAT=style==10?.9:0.;
 CLEARCOAT_ROUGHNESS=.16;
}
