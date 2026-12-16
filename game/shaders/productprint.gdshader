shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D packaging:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying vec2 printed_uv;
void vertex(){
 float i=round(INSTANCE_CUSTOM.r);
 printed_uv=(vec2(mod(i,6.),floor(i/6.))+.013+UV*.974)/vec2(6.,4.);
}
void fragment(){
 vec3 albedo=texture(packaging,printed_uv).rgb;
 float foil=clamp((albedo.r-albedo.b)*3.,.0,1.);
 ALBEDO=albedo;
 ROUGHNESS=mix(.419,.24,foil);
 METALLIC=.392*foil;
 SPECULAR=.392;
 EMISSION=albedo*(.216+.134*foil);
}
