shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform vec3 cotton:source_color=vec3(0.95,0.94,0.91);
uniform vec3 border:source_color=vec3(0.24,0.35,0.34);
uniform int style=0;
void fragment(){
 vec3 cloth=cotton;
 float m=UV.x;
 float across=abs(UV.y-.5)*2.;
 float selvedge=1.-smoothstep(.0002,.002,abs(m-.16));
 float edge=abs(m-.722);
 if(style==1){
  float band=1.-smoothstep(.094,.096,edge);
  float stitch=1.-smoothstep(.001,.003,abs(edge-.082));
  vec2 motif=UV*vec2(65.,53.);
  float diamonds=1.-smoothstep(.03,.13,abs(abs(fract(motif.x)-.5)+abs(fract(motif.y)-.5)-.34));
  cloth=mix(cloth,mix(border,border*1.28,diamonds*.64),band);
  cloth=mix(cloth,vec3(.65,.48,.24),stitch);
  cloth*=1.-.22*selvedge-.071*smoothstep(.92,.995,across);
  cloth*=1.-.19*exp(-abs(m-.141)*106.);
 }else if(style==2){
  cloth=mix(cloth,border,1.-smoothstep(.008,.02,abs(UV.y-.5)));
 }else if(style==3){
  cloth*=.74+.23*UV.y;
 }
 vec2 weave=UV*vec2(716.,533.);
 float weave_strength=1.-smoothstep(.32,1.5,max(fwidth(weave).x,fwidth(weave).y));
 float thread=sin(weave.x*6.283)*cos(weave.y*6.283);
 float yarn=fract(sin(dot(floor(weave*.19),vec2(42.13,19.71)))*7531.);
 ALBEDO=cloth*(.958+.064*yarn+.04*thread*weave_strength);
 ROUGHNESS=.823+.076*yarn;
 SPECULAR=.21;
 RIM=.13;
 RIM_TINT=.74;
 if(!FRONT_FACING){NORMAL=-NORMAL;}
}