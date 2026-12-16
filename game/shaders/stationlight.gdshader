shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_opaque,fog_disabled;
#include "res://shaders/gold.gdshaderinc"
uniform float dusk=.0;
uniform float night=.0;
uniform float rain=.0;
uniform sampler2D exterior:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D clouds:filter_linear_mipmap,repeat_enable;
varying vec3 point;
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash1(float q){return fract(sin(q*43.169+102.711)*368.8372);}
void fragment(){
 vec3 v=normalize(point-CAMERA_POSITION_WORLD);
 float vert=max(.015,v.y);
 float az=atan(v.x,v.z);
 vec2 st=v.xz/(vert+.156)*.219;
 float h=texture(clouds,st*.631).g*.63+texture(clouds,st*2.441).r*.35;
 float cloud=smoothstep(.258,.58,h+rain*.34);
 float horizon=exp(-vert*3.11);
 vec3 sky=mix(vec3(.44,.811,1.154),vec3(1.844,2.149,2.41),horizon);
 sky=mix(sky,mix(vec3(.31,.519,.779),vec3(2.,1.192,.679),horizon),dusk);
 sky=mix(sky,vec3(2.39,2.324,2.302),cloud*.657);
 sky=mix(sky,vec3(.024,.063,.114),night);
 vec3 tex=textureLod(exterior,vec2(az*.15915494+.5,acos(clamp(v.y,.002,1.))*.31830988),.54).rgb;
 sky=mix(sky,tex*vec3(1.513,1.687,1.826),.817-.202*rain);
 float sun=pow(max(0.,dot(v,normalize(vec3(-.32,.77,-.51)))),19.);
 sky+=sun*vec3(2.113,1.516,.773)*(1.-night)*(.8-.4*rain);
 if(amber>.02)sky=golden_sky(v,rain)*1.08;
 // Buildings beyond the fritted high clerestory. No view-space offsets.
 vec2 k=(abs(v.x)>abs(v.z)?point.zy:point.xy);
 float id=floor(k.x/16.5);
 float h1=hash1(id);
 float mast=(h1>.887?69.:.0)+14.+h1*74.;
 float win=fract(k.x/16.5);
 if(win>.044&&win<.867&&point.y+170.<mast&&v.y<.39){
  float q=hash1(floor(k.y/3.4)*7.53+floor(k.x/1.9)*3.139);
  float seam=(fract(k.y/3.4)<.239||fract(k.x/1.9)<.111)?1.:0.;
  vec3 facade=mix(vec3(.257,.424,.558),vec3(.793,.854,.846),h1)*(1.-seam*.34);
  sky=mix(sky,facade*(.674+.263*q)*(1.-.935*night)+step(.71,q)*night*vec3(.93,.719,.467)*(1.-seam),.764);
 }
 ALBEDO=sky*(1.079-.326*rain);
}
