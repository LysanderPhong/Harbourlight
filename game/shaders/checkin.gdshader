shader_type spatial;
render_mode cull_back;
uniform sampler2D insignia: source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 crop;
void fragment(){
 vec4 art=texture(insignia,(crop.xy+crop.zw*UV)/2048.);
 ALBEDO=vec3(.52,.56,.591);
 EMISSION=vec3(.284,.293,.314);
 ROUGHNESS=.32;
 ALPHA=art.a;
}
