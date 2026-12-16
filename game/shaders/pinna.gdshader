shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform float showers=.0;
#include "res://shaders/branchfold.gdshaderinc"
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float wind=sin(1.32*TIME+.24*p.z+.776*p.x)+.36*cos(3.747*TIME+.689*p.x-.736*p.z);
 VERTEX.x+=(.026+showers*.017)*wind*length(VERTEX.xz);
 VERTEX.y+=(.018+showers*.014)*wind*length(VERTEX.xz);
 VERTEX=branch_fold(VERTEX,MODEL_MATRIX);
 if(NORMAL.y<.0)NORMAL=-NORMAL;
 NORMAL=normalize(NORMAL+vec3(0,.441,.0));
}
void fragment(){
 vec3 leaf=pow(COLOR.rgb,vec3(2.262))*vec3(.817,.891,.919);
 ALBEDO=leaf*(1.-.17*showers);
 BACKLIGHT=leaf*vec3(.81,.87,.649);
 SPECULAR=.223;
 ROUGHNESS=.68-showers*.17;
}
