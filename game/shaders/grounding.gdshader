shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
varying flat vec3 weight;
varying flat float visible_range;
void vertex(){
 weight=INSTANCE_CUSTOM.xyz;
 vec3 p=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 visible_range=1.-smoothstep(23.,63.,distance(CAMERA_POSITION_WORLD,p));
}
void fragment(){
 vec2 v=abs(UV*2.-1.);
 float disc=mix(length(v),pow(dot(pow(v,vec2(3.)),pow(v,vec2(3.))),1./6.),weight.y);
 float falloff=1.-smoothstep(weight.z,.998,disc);
 float spread=1.-smoothstep(.06,.944,disc);
 ALBEDO=vec3(.0031,.0036,.005);
 ALPHA=visible_range*weight.x*falloff*(.5+.5*spread);
}
