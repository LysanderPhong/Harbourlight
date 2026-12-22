shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled;
uniform float night=0.;
varying float power;
void vertex(){
 vec4 eye=MODELVIEW_MATRIX*vec4(VERTEX,1.);
 float d=length(eye.xyz);
 float beacon=UV2.x;
 power=mix(.025,1.,smoothstep(.24,.93,night))*(1.-smoothstep(1750.,3350.,d));
 power*=mix(1.,.28,smoothstep(360.,1400.,d)*(1.-beacon));
 if(beacon>.5)power*=(.08+2.3*(1.-smoothstep(.04,.137,abs(fract(TIME*.79)-.5))));
 eye.xy+=UV*max(.52+beacon*2.,d*(.0036+beacon*.005));
 POSITION=PROJECTION_MATRIX*eye;
}
void fragment(){
 float r=dot(UV,UV);
 ALBEDO=COLOR.rgb*power*(5.2*exp(-34.*r)+.47*exp(-5.8*r));
 ALPHA=1.;
}
