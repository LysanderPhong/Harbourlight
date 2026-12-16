shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/gold.gdshaderinc"
#include "res://shaders/sunline.gdshaderinc"
// Metric-space layers for jointing, mineral aggregate and dark runoff.
// No per-instance exposure correction is needed for instanced stone and metal.
uniform sampler2D weather:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D limestone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D timber:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bumptex:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float night=0.;
uniform float wet=0.;
uniform float warmth=0.;
varying vec3 coord;
varying vec3 nor;
varying vec3 pos;
varying vec2 part;
varying vec4 pigment;
void vertex(){
 coord=VERTEX;
 nor=MODEL_NORMAL_MATRIX*NORMAL;
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 part=UV2;
 pigment=vec4(pow(max(COLOR.rgb,vec3(.003)),vec3(2.2)),COLOR.a);
}
float line_aa(float t,float width){
 float f=max(.0002,fwidth(t));
 return (1.-smoothstep(width-.432*f,width+.553*f,abs(fract(t+.5)-.5)))*(1.-smoothstep(.064,.61,f));
}
void fragment(){
 int kind=int(floor(part.x+.001));
 vec3 n=normalize(nor);
 vec3 v=CAMERA_POSITION_WORLD-pos;
 float d=max(.001,length(v));
 v/=d;
 float close=1.-smoothstep(26.,167.,d);
 vec3 right=normalize(vec3(n.z+.00001,0.,-n.x));
 vec2 tex=abs(n.y)>.763?pos.xz:vec2(dot(pos.xz,right.xz),pos.y);
 vec3 dirt=texture(weather,tex*vec2(.167,.067)).rgb;
 float runoff=texture(weather,tex*vec2(1.239,.053)).b;
 float noise=texture(weather,tex*.86).r;
 float open=1.;
 if(amber>.01)open=in_light(pos+n*1.28);
 float k=clamp(dot(v,n),0.,1.);
 float fr=pow(1.-k,4.52);
 vec3 base=pigment.rgb;
 float gloss=.28;float spec=.344;float coat=.0;
 vec3 emission=vec3(.0);float metal=.0;
 bool hardware=(kind>=1&&kind<=4)||kind==6||kind==15;
 bool natural=kind==0||kind==7||kind==8||kind==9||kind==14;
 float water=wet*clamp(.25+.641*n.y+.481*runoff,.0,1.);
 if(natural){
  bool tile=kind==8||kind==14;
  vec2 dims=kind==8?vec2(.086,.051):kind==14?vec2(.298,.108):kind==9?vec2(2.43,1.21):kind==0?vec2(1.123,1.922):vec2(.978,.56);
  vec2 cells=tex/dims;
  if(kind==14)cells.x+=.5*mod(floor(cells.y),2.);
  if(kind==0)cells.y=(tex.y-15.222)/1.924;
  float grout=max(line_aa(cells.x,tile?.024:.0045),line_aa(cells.y,tile?.046:.0021));
  float dark=clamp((runoff-.49)*1.647+(dirt.r-.514)*1.251,.0,1.);
  float porosity=.947+.149*dirt.y-.189*dark-.053*noise;
  vec2 pick=fract(floor(cells)*vec2(.1031,.11369));
  float colorchip=fract(53.31*dot(pick,pick.yx+.237));
  vec3 quarry=texture(limestone,tex*.359).rgb;
  if(kind==7||kind==9)quarry=texture(rock,tex*vec2(.561,.497)).rgb;
  float grey=dot(quarry,vec3(.276,.662,.062));
  vec3 body=clamp(vec3(.748)+vec3(.457)*grey+.477*quarry,vec3(.46),vec3(1.26));
  base*=porosity*mix(.726,1.,pigment.a);
  base*=mix(vec3(.96),body,close);
  base*=1.+(colorchip-.5)*(tile?.263:.071)*close;
  base=mix(base,base*vec3(.19,.214,.226),grout*close*.877);
  gloss=kind==7?.322:tile?.446:kind==9?.761:.593;
  gloss+=.163*dark+.185*(noise-.47)+.237*grout;
  coat=kind==7?.26:tile?.11:.03;
  if(close>.001){
   vec3 relief=texture(bumptex,tex*vec2(.664,.718)).rgb*2.-1.;
   float gain=tile?.037:kind==7?.064:kind==9?.26:.138;
   vec3 u=abs(n.y)>.763?vec3(1.,0.,0.):right;
   vec3 q=normalize(cross(n,u));
   vec3 ns=normalize(n+close*gain*(relief.x*u+relief.y*q));
   NORMAL=normalize(mat3(VIEW_MATRIX)*ns);
  }
 }else if(hardware||kind==12){
  metal=kind==1?.619:kind==2?.836:kind==3?.638:kind==4?.263:kind==6?.374:kind==12?.32:.601;
  spec=.417;
  gloss=kind==2?.186:kind==1?.321:kind==3?.274:kind==4?.241:kind==6?.557:kind==12?.129:.41;
  float patina=.536*(dirt.g-.48)+.62*(runoff-.51);
  float grain=texture(weather,tex*vec2(.124,12.74)).g-.47;
  gloss+=.091*patina+.054*grain*close;
  base*=.935+.164*noise-.039*runoff;
  coat=kind==3||kind==4?.221:.018;
  if(kind==6){
   float bars=line_aa(tex.y/.114,.254);
   base*=.677+.445*bars;
  }
  vec3 ray=reflect(-v,n);
  float h=clamp(ray.y*.886+.116,.0,1.);
  vec3 sky=mix(vec3(.096,.102,.117),mix(vec3(.523,.681,.781),vec3(.898,.782,.611),warmth),h);
  float facing=clamp(.72+.34*n.y+abs(n.x)*.06-.17*n.z,.14,1.25);
  if(amber>.001){
   float sunward=max(.0,dot(ray,solar));
   vec3 pale=vec3(1.,.878,.672);
   sky=mix(vec3(.124,.119,.111),mix(vec3(.493,.609,.64),pale,exp2((sunward-1.)*5.3)),smoothstep(-.12,.43,ray.y));
   sky+=pale*open*(.31*pow(sunward,6.)+2.41*pow(sunward,117.));
  }
  float shade=mix(.36,1.,smoothstep(.0,86.,pos.y));
  vec3 tint=mix(vec3(1.),sqrt(base),.71);
  float reflectance=(.167+.57*fr)*metal+(kind==12?.349:.0);
  emission=sky*tint*(.31+.63*open)*reflectance*shade*(1.-.875*night)*facing;
  if(kind==12)base*=.518;
 }else if(kind==13){
  base*=texture(timber,tex*.529).rgb*1.642+vec3(.439);
  gloss=.437;
 }else if(kind==10){
  emission=base*part.y*(.237+2.343*night+.256*warmth);
  gloss=.34;
 }else if(kind==11){
  gloss=.591;
  base*=.859+.316*noise;
 }else{
  gloss=.736;
 }
 ALBEDO=clamp(base,vec3(.002),vec3(.89));
 METALLIC=metal;
 vec3 gx=dFdx(n),gy=dFdy(n);
 float vnorm=min(.056,.127*(dot(gx,gx)+dot(gy,gy)));
 float smooth_m=clamp(gloss-.147*water+.046*metal,.153,.934);
 ROUGHNESS=sqrt(min(.957,smooth_m*smooth_m+vnorm));
 SPECULAR=spec;
 CLEARCOAT=coat+.291*water;
 CLEARCOAT_ROUGHNESS=.24;
 AO=clamp(pigment.a,.09,1.);
 AO_LIGHT_AFFECT=.34;
 EMISSION=emission;
}
