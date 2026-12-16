shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheet:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform int track=0;
uniform int phase=1;
uniform int page=1;
uniform int state=0;
uniform float seconds=.0;
uniform vec2 here=vec2(.0);
uniform vec2 there=vec2(.0);
float dot_cover(vec2 pt){
 float d=length(pt);
 float w=clamp(length(fwidth(pt))*.36,.75,64.);
 return (1.-smoothstep(8.5-w,10.3+w,d))*min(1.,16./w);
}
void fragment(){
 vec3 diffuse=vec3(.009,.012,.015);
 vec3 lit=vec3(.0);
 if(state==0){
  vec2 uv=(clamp(UV,vec2(.003,.031),vec2(.997,.969))+vec2(float(phase),float(page)))*vec2(.25,1./108.);
  vec3 tex=texture(sheet,uv).rgb;
  vec2 p=UV*vec2(288.,37.);
  float intensity=1.-smoothstep(.36,1.18,length(fwidth(p)));
  float grid=smoothstep(.342,.496,length(fract(p)-.5));
  lit=tex*(1.-.72*grid*intensity)*1.682;
 }else if(state==1){
  vec2 p=vec2(2048.,156.)*UV;
  vec3 printed=texture(sheet,vec2(UV.x,(clamp(UV.y,.011,.989)+float(track))*.1)).rgb;
  vec3 a=vec3(.09,1.,.29);
  vec3 b=vec3(1.,.19,.018);
  bool past=phase==3;
  float wave=sin(seconds*7.787);
  float pulse=.231+.769*smoothstep(-.16,.53,wave);
  float now=dot_cover(p-here);
  float next=dot_cover(p-there);
  float halo0=exp(-.047*length(p-here));
  float halo1=exp(-.048*length(p-there));
  lit=printed*(.91-.147*pow(UV.y,2.));
  if(!past)lit+=a*(1.682*now+.39*halo0);
  lit+=(past?a:b)*(past?1.:pulse)*(next*2.582+.387*halo1);
  diffuse=printed*.074;
 }else{
  vec3 c=pow(COLOR.rgb,vec3(2.2));
  bool on_side=UV2.x>.5;
  bool up=UV2.y>.0;
  float blink=smoothstep(-.18,.18,sin(19.468*seconds));
  float k=on_side?(phase==0?(up?.131:blink):(phase>=2?(up?blink:.07):.033)):.012;
  diffuse=c*.109;
  lit=c*(.03+2.617*k);
 }
 ALBEDO=clamp(diffuse*.697+lit*.16,vec3(.0),vec3(1.));
 EMISSION=clamp(lit*.654,vec3(.0),vec3(2.12));
 ROUGHNESS=.312;
 SPECULAR=.294;
}
