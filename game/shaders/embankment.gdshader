shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/runoff.gdshaderinc"
uniform sampler2D granite:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D brushed:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D structure:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D flow:filter_linear_mipmap,repeat_enable;
uniform sampler2D relief:filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool inscribed=false;
uniform float showers=.0;
uniform float night=.0;
uniform float warmth=.0;
varying vec3 world;
varying vec3 local;
void vertex(){
 from_main=(CAMERA_VISIBLE_LAYERS&8u)==0u?1.:0.;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 local=VERTEX;
}
void fragment(){
 vec3 eye=CAMERA_POSITION_WORLD-world;
 float dist=length(eye);
 float zone=UV2.x;
 float shift=UV2.y;
 bool edge=zone>3.51&&zone<4.51;
 vec2 p=edge?local.xy:local.xz;
 vec2 coords=vec2(p.x*.844+p.y*.517,-p.x*.517+p.y*.844);
 vec2 cut=coords*.236+vec2(shift,shift*.799);
 vec3 stone=texture(granite,cut).rgb;
 vec2 micro=texture(structure,cut).rg*2.-1.;
 vec3 brushed_stone=texture(brushed,coords*.468+vec2(.104,shift)).rgb;
 vec3 marbling=texture(flow,coords*.756).rgb;
 vec3 silt=texture(flow,coords*.043).rgb;
 float pools=silt.r*.63+marbling.g*.171+texture(flow,coords*.229).g*.199;
 float rain=clamp(.261+.314*night+.547*showers,.0,1.);
 float water=smoothstep(.682-rain*.43,.793-rain*.369,pools);
 float film=mix(.014,.943,water)*rain;
 float effect=1.-smoothstep(24.,98.,dist);
 vec3 n=normalize(NORMAL);
 vec3 tangent=normalize((VIEW_MATRIX*vec4(.99672,.0,-.080911,.0)).xyz);
 vec3 bitangent=normalize((VIEW_MATRIX*vec4(-.080911,.0,-.99672,.0)).xyz);
 float light=clamp(warmth,.0,1.);
 vec3 pigment=pow(COLOR.rgb,vec3(2.2));
 float spec=.238;
 float rough=.794;
 float metal=.0;
 vec2 slope=micro*(.214-.131*water)*.7+vec2(marbling.b-.5,marbling.r-.5)*.082;
 float sheeting=0.;
 if(inscribed){
  // The lettering is relief, fixed to the metal at world scale.
  vec2 q=UV/vec2(1.692,.456);
  float plate=texture(relief,q).r;
  float dx=texture(relief,q+vec2(.000788,.0)).r;
  float dy=texture(relief,q+vec2(.0,.002924)).r;
  float relief_edge=smoothstep(.165,.785,plate);
  slope+=vec2(plate-dx,dy-plate)*.66;
  pigment=mix(vec3(.063,.071,.056),vec3(.729,.496,.209),relief_edge);
  pigment*=.698+.449*marbling.g+.18*stone.g;
  rough=.558+.081*marbling.r-.193*relief_edge;
  spec=.287;
  metal=.516+.194*relief_edge;
  sheeting=.109;
 }else if(zone<1.5){
  vec2 lip=abs(UV-.5);
  vec2 border=clamp(fwidth(UV)*.41,vec2(.0001),vec2(.147));
  vec2 roll=smoothstep(vec2(.486,.479)-border,vec2(.499)+border,lip);
  float joint=max(roll.x,roll.y)*effect;
  slope+=.126*sign(UV-.5)*roll*effect;
  float diffuse=(.788+.97*stone.g+.47*brushed_stone.g);
  float depth=clamp(silt.b+.279*marbling.g,.0,1.);
  float settle=.066*(1.-depth);
  float salt=smoothstep(.651,.773,marbling.r)*(.46+.51*silt.b);
  float ao=mix(.684,1.,smoothstep(.116,.483,abs(p.y)));
  pigment*=diffuse*ao*(.946-.263*rain-.164*film-settle);
  pigment*=.877+.161*marbling.g+.143*salt;
  pigment*=1.-.389*joint;
  rough=clamp(.788+.149*(marbling.b-.5)-.146*rain-.413*film+.293*joint,.28+.142*light,.886);
  spec=.196+.073*film;
  sheeting=(.087*rain+film*.818)*(1.-.96*joint);
 }else if(zone<3.51){
  float alloy=zone<2.52?1.:.0;
  pigment*=vec3(.757,.786,.819)*(.828+.331*marbling.b);
  metal=.383+.291*alloy;
  rough=.647-.171*alloy-.134*film;
  spec=.235;
  sheeting=.114*rain+.09*film;
  slope*=.428;
 }else if(edge){
  float line=clamp((world.y+.51)*1.68,.0,1.);
  pigment*=(.662+.36*line)*(.604+brushed_stone.g);
  rough=.835;
  slope=vec2(.0);
 }else{
  rough=.612-.166*rain;
  pigment*=.811+marbling.g*.277;
 }
 ALBEDO=pigment;
 ROUGHNESS=rough;
 METALLIC=metal;
 SPECULAR=spec;
 if(!edge)NORMAL=normalize(n+effect*(tangent*slope.x+bitangent*slope.y));
 if(has_road&&from_main>.5&&!edge&&sheeting>.013){
  vec2 distort=slope*2.935+vec2(marbling.x-.5,marbling.g-.5)*.39;
  EMISSION=runoff(world,eye,SCREEN_UV,distort,sheeting,rough,.723);
 }
}
