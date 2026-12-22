shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D pattern:repeat_enable,filter_linear_mipmap;
instance uniform float elapsed;
varying float life;
varying float seed;
void vertex(){
 life=max(.0,elapsed-UV2.x);
 seed=UV2.x*41.+UV2.y;
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 p+=MODEL_MATRIX[0].xyz*(UV2.y*life*(.67+.36*sin(seed)));
 p.y+=.18+life*(.79+.34*cos(seed));
 vec2 size=vec2(3.47+5.78*life,.36+1.64*life);
 p+=(INV_VIEW_MATRIX[0].xyz*size.x*(UV.x-.5)+vec3(0.,size.y*(UV.y-.5),0.));
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
 vec2 q=UV*2.-1.;
 float noise=texture(pattern,UV*.77+vec2(seed,life*.19)).g;
 q.y+=.45*(noise-.5);
 float fall=1.-smoothstep(.0,1.,dot(q,q)+.47*(noise-.5));
 ALBEDO=vec3(.68,.69,.69);
 ALPHA=fall*noise*.182*smoothstep(.0,.061,life)*(1.-smoothstep(.13,2.05,life));
}
