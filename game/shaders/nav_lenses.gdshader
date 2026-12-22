shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,fog_disabled;
instance uniform vec2 flexion=vec2(0.);
instance uniform float phase=0.;
instance uniform float running=0.;
instance uniform float fade=1.;
varying float attenuation;
void vertex(){
 vec3 p=VERTEX;
 if(UV2.x!=0.)p.y+=UV2.y*(flexion.x+UV2.x*flexion.y);
 vec4 eye=MODELVIEW_MATRIX*vec4(p,1.);
 float d=length(eye.xyz);
 attenuation=(1.-smoothstep(1100.,2050.,d))*fade;
 eye.z+=.074;
 eye.xy+=UV*max(UV2.x==0.?1.7:1.02,.008*d);
 POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
 float t=fract(TIME*.91+phase);
 float red=1.-smoothstep(.05,.139,abs(t-.18));
 float flash=1.-smoothstep(.021,.052,min(abs(t-.58),abs(t-.716)));
 bool beacon=abs(UV2.x)<.5;
 vec3 colour=UV2.x>.5?vec3(.012,1.,.28):vec3(1.,.016,.006);
 vec3 power=beacon?colour*red*running*2.4:colour*.85+vec3(.92,.97,1.)*flash*running*3.;
 float r=dot(UV,UV);
 ALBEDO=power*(5.*exp(-92.*r)+.38*exp(-5.*r))*attenuation;
 ALPHA=1.;
}
