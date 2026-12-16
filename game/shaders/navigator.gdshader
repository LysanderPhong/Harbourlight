shader_type spatial;
render_mode cull_disabled;
uniform sampler2D image : filter_linear,repeat_disable;
uniform float night=0.;
void fragment(){
 vec3 ink=texture(image,UV).rgb;
 vec2 edge=min(UV,vec2(1.)-UV);
 float frame=smoothstep(.0,.019,min(edge.y,edge.x*1.85));
 float strip=.021*(1.-UV.y);
 vec3 pixels=pow(clamp(ink,vec3(.0),vec3(1.024)),vec3(1.86))*frame*(1.19-.65*night)+vec3(.48,.81,1.)*strip;
 ALBEDO=pixels*.273;
 EMISSION=pixels*.647;
 ROUGHNESS=.26;
 SPECULAR=.35;
}
