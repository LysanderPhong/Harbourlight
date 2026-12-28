shader_type spatial;
render_mode unshaded;
uniform sampler2D atlas:source_color, filter_linear, repeat_disable;
void fragment(){
 vec3 ink=texture(atlas,UV).rgb;
 float fresnel=pow(1.0-max(0.,dot(NORMAL,VIEW)),4.);
 vec3 r=reflect(-VIEW,NORMAL);
 float sheen=1.-smoothstep(.0,.24,abs(r.x*.86-r.y*.35-.38));
 ALBEDO=ink*.975+vec3(.61,.79,.96)*(.003+.016*fresnel+.009*sheen);
}
