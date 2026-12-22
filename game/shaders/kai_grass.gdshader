shader_type spatial;
uniform sampler2D field : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
varying vec2 uvw;
void vertex(){ uvw=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
void fragment(){
 vec2 v=texture(weather,uvw*.0037).gb;
 vec3 grass=texture(field,uvw*.019+v*.1).rgb;
 float light=.84+.13*v.x+.06*sin(dot(uvw,vec2(.424,-.435)));
 ALBEDO=mix(vec3(.103,.145,.047),grass*.79,.364)*light;
 ROUGHNESS=.96;
 SPECULAR=.054;
}
