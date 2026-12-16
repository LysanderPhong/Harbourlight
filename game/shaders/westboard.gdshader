shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D schedule:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D hall:source_color,filter_linear_mipmap,repeat_enable;
uniform float now_minutes=1101.;
uniform float seconds=.0;
const int SEG[10]=int[10](119,36,93,109,46,107,123,37,127,111);
float band(vec2 q,vec2 r,float aa){
 vec2 d=abs(q)-r;
 return 1.-smoothstep(-aa,aa,max(d.x,d.y));
}
float digit(vec2 p,int k,float aa){
 int m=SEG[k];
 float v=.0;
 v=max(v,float(m&1)*band(p-vec2(.0,-18.),vec2(11.,2.83),aa));
 v=max(v,float((m>>1)&1)*band(p-vec2(-11.,-9.),vec2(2.71,8.1),aa));
 v=max(v,float((m>>2)&1)*band(p-vec2(11.,-9.),vec2(2.71,8.1),aa));
 v=max(v,float((m>>3)&1)*band(p,vec2(10.7,2.73),aa));
 v=max(v,float((m>>4)&1)*band(p-vec2(-11.,9.),vec2(2.71,8.1),aa));
 v=max(v,float((m>>5)&1)*band(p-vec2(11.,9.),vec2(2.71,8.1),aa));
 v=max(v,float((m>>6)&1)*band(p-vec2(.0,18.),vec2(11.,2.83),aa));
 return v;
}
float time_read(vec2 p,float ticks,float aa,float blink){
 int total=int(mod(ticks,1440.));
 int hours=total/60;
 int minutes=total%60;
 float c=digit(p+vec2(69.,0.),hours/10,aa);
 c=max(c,digit(p+vec2(29.,0.),hours%10,aa));
 c=max(c,digit(p-vec2(29.,0.),minutes/10,aa));
 c=max(c,digit(p-vec2(69.,0.),minutes%10,aa));
 c=max(c,blink*band(vec2(p.x,abs(p.y)-8.),vec2(2.74),aa));
 return c;
}
void fragment(){
 vec2 xy=UV*vec2(2048.,864.);
 float page=mod(floor(seconds/6.25),2.);
 vec3 ink=texture(schedule,vec2(UV.x,.5*(UV.y+page))).rgb;
 float aa=max(.91,length(fwidth(xy))*.373);
 float ticks=now_minutes+floor(seconds/60.);
 if(xy.y<119.&&xy.x>1680.){
  float m=time_read((xy-vec2(1853.,62.))*.724,ticks,aa*.724,.41+.59*step(.397,fract(seconds)));
  ink=mix(ink,vec3(.81,.946,.972),m);
 }
 if(xy.x<333.&&xy.y>212.){
  float j=clamp(round((xy.y-262.)/92.),.0,6.);
  vec2 p=xy-vec2(191.,262.+92.*j);
  float dep=now_minutes+floor(seconds/120.)*2.+2.+9.*j+5.*floor(j/2.);
  ink=mix(ink,vec3(.68,.933,1.),time_read(p,dep,aa,1.));
 }
 float pulse=sin(6.28*seconds*.548);
 float page_light=step(1502.,xy.x)*step(211.,xy.y)*step(xy.y,492.);
 float scan=1.-smoothstep(2.,6.,aa);
 float panel=sin(3.14159*xy.y)*.048*scan;
 vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
 vec2 q=vec2(atan(ray.x,ray.z)*.15915494+.5,acos(clamp(ray.y,-1.,1.))*.31830988);
 float d=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
 vec3 glare=textureLod(hall,q,1.93).rgb*(.154+.367*d);
 glare+=vec3(.23,.179,.139)*exp(-abs(ray.y-.326+.145*ray.x)*139.);
 float bevel=min(min(xy.x,2048.-xy.x),min(xy.y,864.-xy.y));
 float lit=smoothstep(11.-aa,11.+aa,bevel);
 ALBEDO=vec3(.013,.018,.022);
 EMISSION=lit*(ink*(1.627+.054*pulse*page_light+panel)*(.781+.219*abs(dot(NORMAL,VIEW)))+glare);
 ROUGHNESS=.196;
 CLEARCOAT=.29;
 SPECULAR=.36;
}
