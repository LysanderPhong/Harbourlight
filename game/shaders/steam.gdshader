shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never,shadows_disabled;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
void fragment(){
 float h=1.-UV.y;
 float t=TIME*.177;
 vec2 n=texture(noise,vec2(UV.x*.743+sin(t*1.37)*.33,h*.53-t)).gb-.5;
 float dist=abs(UV.x-.5-.08*sin(h*11.+TIME*2.43)*h-.093*n.y-.122*n.x);
 float plume=1.-smoothstep(.049,.086+h*.396,dist);
 float a=smoothstep(.01,.19,h)*(1.-smoothstep(.16,1.,h))*(.48+n.x*.98);
 ALBEDO=vec3(1.,.921,.813);
 ALPHA=plume*a*.32;
}
