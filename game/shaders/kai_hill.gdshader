shader_type spatial;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 location;
varying vec3 blend;
void vertex(){
 location=VERTEX;
 vec3 n=pow(abs(NORMAL),vec3(3.));
 blend=n/max(dot(n,vec3(1.)),.001);
}
vec3 texture_rock(vec3 p){
 return texture(stone,p.zy).rgb*blend.x+texture(stone,p.xz).rgb*blend.y+texture(stone,p.xy).rgb*blend.z;
}
void fragment(){
 vec3 a=texture_rock(location*.096);
 vec3 b=texture_rock(location*.029);
 float d=dot(a+b,vec3(.23,.63,.14));
 float ledge=smoothstep(.36,.78,1.-blend.y);
 vec3 soil=mix(COLOR.rgb*vec3(.72,1.04,.88),vec3(.122,.113,.096),ledge*.74);
 ALBEDO=soil*(.53+d*1.68)+a*.054;
 SPECULAR=.046;
 ROUGHNESS=.96;
}
