shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform float density=0.;
void fragment(){
 float tail=smoothstep(.0,.08,UV.y)*(1.-smoothstep(.12,1.,UV.y));
 float soft=smoothstep(.0,.9,dot(NORMAL,VIEW));
 ALBEDO=vec3(.91,.96,1.);
 ALPHA=.23*density*soft*tail;
}
