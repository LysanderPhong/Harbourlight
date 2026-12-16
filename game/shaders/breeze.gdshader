shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D cloth : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float span=2.88;
uniform float offset=0.;
varying float fold;
vec3 ripple(vec2 q,float t) {
 float u=q.x;
 float y=q.y;
 float wind=.5+.5*sin(t*.956+offset*.21);
 float phase=7.4*u-3.44*t+offset+.59*y+.33*cos(5.4*y-2.9*u-1.1*t);
 float b=sin(phase);
 float c=sin(1.82*phase+.81*y-.64*u+.68*t);
 float roll=sin(3.92*phase+.66*t+5.*y);
 float gust=.58+.42*wind;
 float fringe=smoothstep(.76,1.,u);
 float sag=-u*(.091-.059*wind)-.043*sin(u*3.14);
 float wave=(.079*b+.019*c+.006*roll)*gust*smoothstep(.0,.46,u);
 float corner=.022*sin(14.*y+9.*t+offset)*u*u*u;
 float x=u*(.967-.036*gust)+.009*sin(2.*phase)*u;
 float h=(.5-y)*.666667+sag+u*(.012*b+.015*c)+fringe*corner*.64;
 float z=wave+.056*sin(4.2*u-t*1.89+offset)*u+fringe*corner;
 return vec3(x-.5,h,z)*span;
}
void vertex(){
 vec2 dx=vec2(.002,0.);
 vec3 p=ripple(UV,TIME);
 vec3 dp=ripple(UV+dx,TIME)-ripple(UV-dx,TIME);
 vec3 dq=ripple(UV+dx.yx,TIME)-ripple(UV-dx.yx,TIME);
 NORMAL=normalize(cross(dq,dp));
 VERTEX=p;
 fold=clamp(.5+.5*NORMAL.z-.20*abs(NORMAL.x),.56,1.);
}
void fragment(){
 if(!FRONT_FACING)NORMAL=-NORMAL;
 vec3 base=texture(cloth,UV).rgb;
 vec2 border=min(UV,1.-UV)*vec2(1.,.667);
 float outer=min(border.x,border.y);
 float hem=1.-smoothstep(.007,.010,outer);
 float stitch=1.-smoothstep(.0004,.0012,abs(outer-.0064));
 float close=1.-smoothstep(.00041,.002,length(fwidth(UV)));
 float yarn=sin(UV.x*2771.)*sin(UV.y*1781.)*close;
 float seam=(1.-smoothstep(.007,.014,UV.x));
 float warp=.016*yarn+.046*stitch*close;
 base=mix(base,vec3(.84,.796,.72),seam*.9);
 ALBEDO=base*(.784+.041*hem+warp)*fold*fold;
 BACKLIGHT=base*.102;
 ROUGHNESS=.742+.105*hem;
 SPECULAR=.173;
 RIM=.089;
 RIM_TINT=.82;
}