shader_type spatial;
#include "res://shaders/gear_linkage.gdshaderinc"
uniform int family;
instance uniform float gear=1.;

void vertex(){
 fold_gear(VERTEX,NORMAL,family,gear);
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=mix(.53,.19,COLOR.a);
 METALLIC=mix(.18,.89,COLOR.a);
}
