shader_type spatial;
render_mode unshaded,shadows_disabled,cull_disabled;
#include "res://shaders/gold.gdshaderinc"
uniform sampler2D sunset:source_color,filter_linear_mipmap,repeat_enable;
uniform float evening=0.;
uniform float seed0=0.;
uniform float width=4.;
uniform float height0=4.;
varying vec3 ray;
varying vec3 vp;
void vertex(){
 vp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 ray=vp-CAMERA_POSITION_WORLD;
}
float noise1(vec2 p){return fract(sin(dot(p,vec2(19.151,17.723)))*21639.2112);}
void fragment(){
 vec3 v=normalize(ray);
 float phi=atan(v.x,v.z);
 vec2 uv=vec2(.5+phi*.1591549,.5-asin(v.y)*.318309);
 float dusk=clamp(evening,.0,1.);
 vec3 glass=textureLod(sunset,uv,1.).rgb;
 vec3 sky=mix(vec3(.85,1.02,1.28),vec3(.046,.078,.111),dusk)+glass*(1.02-.78*dusk);
 if(amber>.5){
  sky=golden_sky(v,.0)*.548+vec3(.092,.093,.104);
 }
 vec3 frame=mix(vec3(.481,.614,.739),vec3(.021,.039,.067),dusk);
 for(int i=0;i<3;i++){
  float f=float(i);
  vec2 t=vec2(phi*11.72+63.*seed0+.11*vp.x, v.y*8.)*(1.-f*.205)+vec2(23.19*f,0.);
  float j=floor(t.x);
  float h=noise1(vec2(j,seed0+f))*(width>50.?1.241:2.282)-f*.377;
  float present=(1.-smoothstep(.393,.422,abs(fract(t.x)-.5)))*(1.-smoothstep(h,h+.021,t.y));
  vec2 window=vec2(t.x*9.,t.y*7.6);
  vec2 sector=abs(fract(window)-.5);
  float lozenge=1.-smoothstep(.26,.321,max(sector.x,sector.y));
  vec3 color=frame*(1.-.106*f);
  if(amber>.5)color*=vec3(.637,.553,.449);
  color+=lozenge*mix(vec3(.093,.12,.141),vec3(.47,.29,.144),step(.743,noise1(floor(window))))*(.28+dusk);
  sky=mix(sky,color,present);
 }
 vec2 grain=UV*vec2(width,height0);
 float stagger=abs(fract(grain.y*15.)-.5);
 float dots=smoothstep(.25,.45,stagger);
 ALBEDO=sky*(.837+.046*dots);
 EMISSION=sky*.471;
}
