shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D weather:filter_linear_mipmap,repeat_enable;
uniform sampler2D grain:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float night=0.;
uniform float warmth=0.;
varying vec3 local;
varying vec4 material;
varying vec3 axis;
void vertex(){
 float width=INSTANCE_CUSTOM.x;
 float h=INSTANCE_CUSTOM.y;
 float style=floor(INSTANCE_CUSTOM.z+.0001);
 float seed=fract(INSTANCE_CUSTOM.z);
 float door=INSTANCE_CUSTOM.w;
 bool office=(style>=4.&&style<=7.)||style>=10.;
 float eave=office?6.64:4.14;
 float pitch=office?mix(1.41,1.98,seed):mix(2.38,3.13,seed);
 if(width>pitch*.867)pitch=width/max(1.,floor(width/pitch+.5));
 float storey=office?3.832:3.09;
 float i=UV2.y;
 int series=int(UV2.x+.5);
 float key=i*pitch;
 float centre=.5*width;
 vec3 offset=VERTEX;
 bool shaped=false;
 bool valid=true;
 if(series<=1){
  float bottom=abs(key-centre)<.5*door+.09?eave:(office?-.087:(series==1?-.286:eave));
  offset.y=mix(bottom,h,VERTEX.y);
  offset.x+=key;
  if(series==1){
   valid=office?(style==4.||style==7.||style==10.):seed>.174;
   if(!office)offset.y=mix(eave,h,VERTEX.y);
   offset.z*=office?.71+seed*1.483:1.;
  }
  if(key>.975*width+.088||bottom>h)valid=false;
 }else if(series==2){
  offset.x*=width;
  float step_y=eave+i*storey;
  offset.y+=step_y;
  valid=step_y<h-.497;
 }else if(series==3){
  float extent=max(.0,(width-door)*.5);
  offset.x=extent*VERTEX.x+i*(door+extent);
  valid=extent>.1&&(door<.01||extent<1.815||extent>19.5);
 }else if(series==4){
  offset.x*=width;
  offset.y+=eave;
  valid=h>eave+.01;
 }else if(series==5){
  offset.x*=width;
  offset.y+=h;
 }else if(series==6){
  offset.x+=i*width;
  offset.y*=h;
  offset.z*=1.127;
 }else if(series==7){
  offset.x+=mix(.25,width-.25,i);
  offset.y=mix(-.14,eave-.11,VERTEX.y);
  valid=width>5.7&&door<width-.613&&(office||seed>.79);
 }
 if(!valid)offset=vec3(.0);
 float brushed=office?.717:.087;
 // Keep material tint independent of instance parameters (which may be >1).
 float value=series==0?(VERTEX.z>.093?.614:.127):series==3?.168:series==4?.422:series==6?.294:.514;
 vec3 tint=vec3(value);
 if(office){
  tint*=mix(vec3(.42,.469,.51),vec3(.92,.84,.732),seed);
  if(style==5.||style==11.)tint*=.481;
  if(series==7){brushed=.135;tint*=vec3(1.13,1.12,1.16);}
 }else{
  tint*=mix(vec3(.722,.781,.812),vec3(.971,.817,.719),seed);
 }
 VERTEX=offset;
 local=offset;
 axis=abs(NORMAL);
 material=vec4(tint,brushed);
}
void fragment(){
 vec2 uv=vec2(local.x+local.z*axis.x,local.y+local.z*axis.y);
 vec3 wear=texture(weather,uv*vec2(.373,.1791)).rgb;
 float grime=texture(weather,uv*vec2(1.38,.059)).g;
 float t=material.a;
 vec3 c=material.rgb;
 if(t<.291){
  vec3 stone=texture(grain,uv*.73).rgb;
  c*=.479+stone*1.69;
  float patina=smoothstep(.513,.808,.644*grime+.356*wear.g);
  float streak=texture(weather,uv*vec2(1.821,.305)).b;
  c*=.687+grime*.417+.309*(streak-.5);
  c=mix(c,c*vec3(.413,.43,.386),patina*.844);
  c*=.669+.331*smoothstep(.0,.311,fract((local.y-.074)/3.09)*3.09);
  vec2 joint=abs(fract(uv*vec2(.639,.892)+.5)-.5);
  vec2 df=fwidth(uv);
  vec2 marks=1.-smoothstep(vec2(.002)-df,vec2(.002)+df,joint);
  c*=1.-.293*max(marks.x,marks.y);
 }else c*=.86+.211*wear.g+.058*grime;
 ALBEDO=clamp(c*(.712+.288*smoothstep(.0,.841,local.y)),vec3(.011),vec3(.793));
 METALLIC=t;
 ROUGHNESS=mix(.715,.183,t)+.081*(wear.g-.5);
 SPECULAR=.347;
}
