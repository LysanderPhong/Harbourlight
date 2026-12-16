shader_type spatial;
render_mode cull_disabled, diffuse_burley;
instance uniform vec4 trail=vec4(.0);
instance uniform vec4 drag_tail=vec4(.0);
void vertex(){
 // Two lagged kinematic samples ease through a sleeve-length constraint.
 float d=UV.y;
 vec3 slope_a=trail.xyz*.66;
 vec3 slope_b=mix(trail.xyz,drag_tail.xyz,.46);
 vec3 wind=mix(slope_a,slope_b,d);
 float length1=length(wind);
 wind=wind/max(1.,length1/.588);
 VERTEX+=wind*d;
 VERTEX.y+=d*smoothstep(.0,.61,length1)*.202;
 VERTEX.z+=sin(4.41*d-trail.w)*d*.065;
 VERTEX.x+=sin(6.73*d+drag_tail.w)*d*.034;
 float twist=(d*.91+sin(trail.w)*.43)*d;
 vec2 q=vec2(sin(twist),cos(twist));
 NORMAL.xz=mat2(vec2(q.y,q.x),vec2(-q.x,q.y))*NORMAL.xz;
}
void fragment(){
 float trim=smoothstep(.974,.978,UV.y)-smoothstep(.988,.994,UV.y);
 vec3 c=mix(vec3(.916,.87,.801),vec3(.643,.438,.233),trim);
 ALBEDO=c;
 ROUGHNESS=.762;
 BACKLIGHT=c*.175;
 EMISSION=c*(.136+.047*pow(1.-abs(dot(NORMAL,VIEW)),2.));
}
