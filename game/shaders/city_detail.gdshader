shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/sunline.gdshaderinc"
uniform float night=0.;
uniform float amber=0.;
uniform vec3 solar=vec3(-.94,.23,.25);
varying vec3 wp;
varying vec3 outward;
varying flat float zone;
varying flat vec3 paint;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 outward=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 paint=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 zone=round(COLOR.a*255.);
}
void fragment(){
 vec3 d=normalize(CAMERA_POSITION_WORLD-wp);
 vec3 n=normalize(outward);
 float cos_i=clamp(abs(dot(d,n)),.0,1.);
 float sky=.41+.59*smoothstep(6.,110.,wp.y);
 float lit=amber>.0?in_light(wp+vec3(.0,1.22,.0)+2.88*n):1.;
 float grazing=pow(1.-cos_i,3.);
 float key=max(.0,dot(n,solar))*lit;
 float silver=smoothstep(.16,.88,abs(n.x)*.84+.16*abs(n.z));
 float louver=zone==2.?1.:.0;
 float slit=abs(fract(wp.y*3.42)-.5);
 float blade=mix(1.-smoothstep(.146,.316,slit),.432,smoothstep(.062,.37,fwidth(wp.y)));
 vec3 c=paint*(1.-louver*(.613-.484*blade));
 // Rain streaks below exterior fittings. Average away at distance.
 float runoff=sin(dot(wp.xz,vec2(41.7,35.9))+.18*sin(wp.y*3.1));
 float streak=smoothstep(.72,1.,runoff)*(1.-smoothstep(14.,58.,length(CAMERA_POSITION_WORLD-wp)));
 if(zone!=5.)c*=1.-.115*streak*(1.-abs(n.y));
 float sheen=.46+.54*sky;
 vec3 glint=vec3(1.,.786,.474)*key*(.091+.157*silver);
 vec3 bounce=vec3(.086,.118,.147)*(.36+grazing*.77)*sheen;
 if(zone==3.)glint+=vec3(1.33,.144,.055)*(.15+.85*night);
 if(zone==4.)glint+=vec3(1.,.654,.318)*(.023+night*.756);
 if(zone==5.){
  // Leaves and waterfront paths share a shaded base at the waterline.
  c*=.716+.327*n.y;
  glint*=.087;
  bounce*=.053;
 }
 ALBEDO=c*mix(.62,1.,lit);
 EMISSION=(glint*mix(.19,.92,amber)+bounce*(1.-.82*night))*(1.-louver*.56);
 METALLIC=zone==5.?.0:.39;
 SPECULAR=zone==5.?.16:.451;
 ROUGHNESS=mix(.294,.721,max(louver,zone==5.?1.:.0));
}
