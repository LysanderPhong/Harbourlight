shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
uniform sampler2D noise_tex:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float density=1.;
uniform float night=.52;
varying vec3 pos;
void vertex(){
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 float nd=abs(dot(v,n));
 float fres=.042+.62*pow(1.-nd,4.);
 vec2 s=vec2(dot(pos,cross(vec3(0.,1.,0.),n)),pos.y);
 vec3 d=reflect(-v,n);
 vec3 smudge=texture(noise_tex,s*vec2(.471,.273)).rgb-.5;
 float streak=smoothstep(.011,.071,smudge.g-smudge.b);
 float edge=abs(d.y)+.011;
 float a=abs(fract(dot((pos+d*(.91/edge)),abs(n))*.354)-.5);
 float shine=smoothstep(.0,.22,d.y)*(1.-smoothstep(.016,.059,a));
 vec3 tint=COLOR.rgb;
 float strata=abs(fract(s.y*2.+smudge.g*.143)-.5);
 vec3 env=mix(vec3(.073,.127,.135),vec3(.351,.471,.536),smoothstep(-.11,.815,d.y));
 vec3 gleam=env*(.284+fres*1.6)+shine*vec3(.69,.777,.811);
 float mixture=UV2.x>0.?UV2.x:.062;
 ALBEDO=tint*.236;
 ROUGHNESS=.144+smudge.r*.179;
 METALLIC=.34;
 SPECULAR=.164;
 EMISSION=gleam*(.74+UV2.y);
 ALPHA=clamp((mixture+streak*.012+fres*.619+shine*.107)*density,.028,.66);
}
