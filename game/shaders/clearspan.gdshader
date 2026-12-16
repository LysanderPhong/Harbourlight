shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;
uniform sampler2D wash:filter_linear_mipmap,repeat_enable;
varying vec3 pos;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float edge=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),4.);
 float water=texture(wash,vec2(pos.x+pos.z,pos.y)*.37).g;
 ALBEDO=vec3(.073,.174,.221);
 ROUGHNESS=.087+.075*water;
 SPECULAR=.57;
 ALPHA=.106+.328*edge+.022*water;
}
