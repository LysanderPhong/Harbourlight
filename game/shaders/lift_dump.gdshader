shader_type spatial;
render_mode cull_disabled;
instance uniform vec3 motion;
void vertex(){
 float a=motion.x*(.85-.19*smoothstep(10.,28.,abs(VERTEX.x)));
 VERTEX.y+=UV2.x*sin(a)+(motion.y+sign(VERTEX.x)*motion.z)*UV2.y;
 VERTEX.z+=UV2.x*(cos(a)-1.);
 NORMAL=vec3(0.,cos(a),-sin(a));
}
void fragment(){
 vec2 edge=min(UV,1.-UV);
 float line=smoothstep(.002,.017,min(edge.x,edge.y));
 ALBEDO=mix(vec3(.083,.097,.111),NORMAL.y>-.05?vec3(.46,.5,.552):vec3(.21,.24,.27),line);
 ROUGHNESS=.4;
 METALLIC=.24;
}
