shader_type spatial;
render_mode unshaded;
uniform sampler2D logo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment(){
 vec2 sz=vec2(textureSize(logo,0));
 float f=sz.x/sz.y/3.65;
 vec2 q=(UV-.5)*vec2(max(1.,1./f),max(1.,f))*1.09+.5;
 vec4 c=texture(logo,clamp(q,.0,1.));
 float mask=step(.0,min(q.x,q.y))*step(max(q.x,q.y),1.);
 vec3 paper=vec3(.75,.81,.84);
 vec3 ink=mix(paper,c.rgb,c.a*mask);
 float edge=min(min(UV.x,1.-UV.x)*3.65,min(UV.y,1.-UV.y));
 ALBEDO=ink*(.84+.12*(1.-UV.y))*(.51+.49*smoothstep(.0,.025,edge));
}
