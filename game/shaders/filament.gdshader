shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform bool flyaway=false;
uniform vec4 shade=vec4(1.);
varying float fiber;
void vertex(){
 fiber=flyaway?UV.y:COLOR.r;
 if(flyaway){
  float gust=.55+.44*sin(TIME*1.62+VERTEX.z*24.);
  float bend=(UV.y>1.5 || UV.y< -3.)?.0:UV.y<.0?.218:1.;
  VERTEX+=vec3(.00147,.00083,.00043)*bend*gust*UV.x*UV.x*sin(TIME*3.52+VERTEX.z*21.+VERTEX.y*18.3+UV.y*.71);
 }
}
void fragment(){
 float height=clamp(UV.x,.0,1.);
 float tint=fiber<.0?-fiber-.01:fiber>1.5?fiber-2.:fiber;
 vec3 base=mix(vec3(.017,.007,.004),vec3(.079,.038,.019),clamp(tint,.0,1.));
 if(fiber>1.5)base=mix(vec3(.023,.014,.009),vec3(.146,.094,.068),tint);
 base*=.657+.37*height;
 float rim=pow(clamp(1.-abs(dot(NORMAL,VIEW)),.0,1.),4.);
 ALBEDO=base*shade.rgb;
 ROUGHNESS=.541+clamp(tint,.0,1.)*.237;
 SPECULAR=.163;
 RIM=(.088+rim*.076)*(fiber>1.5?.114:.791);
 RIM_TINT=.47;
 float lift=clamp((mat3(INV_VIEW_MATRIX)*NORMAL).y*.35+.65,.0,1.);
 EMISSION=ALBEDO*(.135+.142*lift)+vec3(.028,.021,.016)*rim*lift;
 BACKLIGHT=shade.w*vec3(.039,.018,.008)*(.44+.53*height+.49*rim)*(fiber>1.5?.135:.887);
 if(fiber< -3.){
  float crown=clamp(fiber+6.,.0,1.);
  float darkness=(.211+.789*exp(-8.73*height*height));
  ALBEDO=vec3(.139,.102,.076)*crown*darkness;
  ROUGHNESS=.672;
  SPECULAR=.032;
  RIM=.0;
  BACKLIGHT=vec3(.0);
 }
}
