shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheet:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float night=.5;
uniform float warmth=0.;
uniform float ambient=.51;
uniform float visible_gain=1.;
void fragment(){
 vec4 tex=texture(sheet,UV);
 vec3 paper=pow(COLOR.rgb,vec3(2.2))*tex.rgb;
 float lit=max(.0,UV2.x);
 float electric=UV2.y;
 float day=1.;
 if(electric>.5&&electric<1.5)day=.17+.96*night+.19*smoothstep(.58,1.,night)*smoothstep(.32,.81,lit);
 if(electric>1.5&&electric<2.5){
  vec2 cell=UV*vec2(3072.,2048.)/3.;
  float r=length(fract(cell)-.5);
  float mix_amt=1.-smoothstep(.5,1.21,length(fwidth(cell)));
  paper*=1.-.66*mix_amt*smoothstep(.376,.48,r);
 }
 float dull=.13+.87/(1.+lit*2.9);
 float display=smoothstep(.14,.74,lit);
 float face=clamp(abs(dot(NORMAL,VIEW)),.0,1.);
 ALBEDO=paper*ambient*max(dull,.46);
 EMISSION=paper*(lit/(1.+.509*lit))*day*visible_gain*(.72+.28*face);
 ROUGHNESS=mix(.55,.267,display);
 SPECULAR=.34;
 CLEARCOAT=display*.35;
 CLEARCOAT_ROUGHNESS=.24;
}
