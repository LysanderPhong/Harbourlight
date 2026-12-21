shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float showers=.0;
varying vec3 wp;
varying float height;
#include "res://shaders/branchfold.gdshaderinc"
void vertex(){
 // Tuck the lowest ring under the grade, retaining the original hinge
 // and deck clearance of a fallen trunk.
 if(fallen.y<.5){
  float socket=1.-smoothstep(.015,.33,VERTEX.y);
  VERTEX.y-=.165*socket;
  VERTEX.xz*=1.+.095*socket;
 }
 VERTEX=branch_fold(VERTEX,MODEL_MATRIX);
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 height=VERTEX.y;
}
void fragment(){
 vec3 variation=texture(grain,UV).rgb;
 vec3 color=pow(COLOR.rgb,vec3(1.82))*mix(vec3(.726),vec3(1.486),clamp(variation*3.7,vec3(0.),vec3(1.)));
 float ground=smoothstep(.0,.71,height+.12*(variation.g-.35));
 float damp=(1.-ground)*smoothstep(.022,.15,variation.g);
 color*=mix(vec3(1.),vec3(.72,.94,.64),damp*.63);
 ALBEDO=variation*color*vec3(.937,.989,.956)*(.529+.471*ground)*(1.-showers*.248);
 ROUGHNESS=.882-.219*showers;
 SPECULAR=.224;
 vec3 px=dFdx(wp);
 vec3 py=dFdy(wp);
 vec2 u=dFdx(UV);
 vec2 v=dFdy(UV);
 float det=u.x*v.y-u.y*v.x;
 vec3 data=texture(relief,UV).xyz*2.-1.;
 if(abs(det)>.0000001){
  vec3 t=normalize(px*v.y-py*u.y)*sign(det);
  vec3 b=normalize(py*u.x-px*v.x)*sign(det);
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(data.x*t-.82*data.y*b)*.711);
 }
}
