shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying float phase;
void vertex(){
 phase=fract(dot(floor(VERTEX.xz*1.031),vec2(.6548,.4359)));
}
void fragment(){
 vec2 size=vec2(2432.,1920.);
 vec2 px=UV*size;
 float mode=round(UV2.y);
 vec2 dx=dFdx(UV),dy=dFdy(UV);
 vec2 pos=UV;
 if(mode>7.){
  // The tape is continuous across the physical sign and wraps within a
  // padded strip. Explicit derivatives avoid flashes at the moving seam.
  float x=(px.x-4.5)/2271.;
  pos.x=(4.5+2271.*fract(x+TIME*.0428+.137))/2432.;
 }
 vec3 col=textureGrad(sheet,pos,dx,dy).rgb;
 if(mode<7.){
  vec2 loc=px-vec2(mod(mode,3.)*760.+4.5,floor(mode/3.)*431.+4.5);
  vec2 aa=max(vec2(.71),fwidth(px)*.5);
  float detail=1.-smoothstep(3.,19.,length(aa));
  float play=TIME*.787+phase*34.47;
  float step0=floor(play);
  float s=smoothstep(.68,.985,fract(play));
  if(mode==0.||mode==2.||mode==4.){
   float delta=mix(sin(step0*1.871),sin((step0+1.)*1.871),s);
   float hover=338.+delta*119.;
   float graph=smoothstep(102.,108.,loc.y)*(1.-smoothstep(363.,368.,loc.y));
   float trace=1.-smoothstep(.383,aa.x+1.177,abs(loc.x-hover));
   float target=1.-smoothstep(.383,aa.y+.941,abs(loc.y-225.+delta*27.));
   float horizontal=target*(1.-smoothstep(485.,495.,loc.x));
   col+=vec3(.073,.194,.219)*max(trace,horizontal)*graph*detail;
   float sel=102.+24.*mod(floor(play*.91),12.);
   float tick=smoothstep(550.,562.,loc.x)*(1.-smoothstep(7.,12.,abs(loc.y-sel)));
   col+=vec3(.002,.061,.052)*tick;
  }else if(mode!=3.){
   float change=106.+23.*mod(floor(play*1.97),13.);
   float tick=(1.-smoothstep(7.,12.,abs(loc.y-change)))*(1.-smoothstep(44.,64.,abs(loc.x-480.)));
   col+=vec3(.029,.132,.095)*tick*pow(1.-fract(play*1.97),1.43);
  }else{
   vec2 spot=vec2(423.,171.)+vec2(sin(play*.827)*191.,cos(play*.751)*81.);
   float marker=1.-smoothstep(.0,1.235,min(abs(spot.x-loc.x)/5.,abs(spot.y-loc.y)/9.)+max(abs(spot.x-loc.x)/6.,abs(spot.y-loc.y)/12.));
   col*=1.-.791*detail*marker;
  }
 }
 float edge=clamp(dot(VIEW,NORMAL),.0,1.);
 float glow=.727+.271*pow(edge,.679);
 ALBEDO=vec3(.018,.019,.022);
 EMISSION=col*glow*UV2.x+vec3(.0014,.005,.007);
 SPECULAR=.118;
 ROUGHNESS=.257;
}
