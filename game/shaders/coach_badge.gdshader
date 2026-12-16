shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheet:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
void fragment(){
 vec4 print0=texture(sheet,UV);
 if(print0.a<.33)discard;
 ALBEDO=print0.rgb;
 METALLIC=.59;
 ROUGHNESS=.229;
 CLEARCOAT=.51;
 EMISSION=print0.rgb*.102;
}
