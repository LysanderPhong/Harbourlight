shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D patina : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D terrazzo : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D indirect : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D terminal : source_color, filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D express : source_color, filter_linear_mipmap_anisotropic,repeat_disable;
varying float contact;
varying vec3 q;
varying vec3 n;
varying flat int kind;
varying vec3 look;
void vertex(){
 q=VERTEX;
 contact=UV2.y;
 n=NORMAL;
 kind=int(UV2.x+.5);
 vec3 camera=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
 look=camera-q;
}
float cell(vec2 uv){
 vec3 f=fract(uv.xyx*vec3(.107,.139,.1289));
 f+=dot(f,f.yxz+18.344);
 return fract((f.x+f.z)*f.y);
}
float band(float x,float w,float b){return 1.-smoothstep(w,w+b,abs(x));}
float repeat_m(float z,float step0){return abs(mod(z+step0*.5,step0)-step0*.5);}
float entry(float z){return min(abs(z-25.93),min(abs(z+47.41),abs(z-101.12)));}
vec3 lamps(vec2 st,float radius){
 float x=abs(st.x+310.);
 float z=repeat_m(st.y,7.59);
 float bar=(band(x-3.79,.091,radius)+band(x-2.51,.089,radius))*(1.-band(z,.19,radius));
 float spots=band(length(vec2(x-1.726,repeat_m(st.y-2.297,7.59))),.165,radius);
 return vec3(.932,.849,.724)*(bar+spots*1.24)*(.375/max(.19,.17+radius));
}
// Project the two game hall probes onto the virtual walls beyond the glass.
// Near the doors use the central axis of the check-in hall.
vec3 portal(vec3 origin,vec3 view,float station,float centre,float rear){
 float side=1.-2.*station;
 float d=max(.015,-side*view.x);
 float dist=rear/max(.18,d);
 vec3 at=origin-view*dist;
 float x=side*(at.z-centre);
 vec2 uv=vec2(.5)+vec2(x,-at.y+1.674)/(vec2(4.361,1.453)*rear);
 float vignette=smoothstep(.0,.132,d);
 uv=clamp(uv,.002,.998);
 return (station>.5?texture(express,uv).rgb:texture(terminal,uv).rgb)*vignette;
}
void fragment(){
 vec3 base=pow(COLOR.rgb,vec3(2.16));
 vec3 eye=normalize(look);
 vec3 norm=normalize(n);
 if(dot(norm,eye)<.0)norm=-norm;
 vec3 ray=reflect(-eye,norm);
 float edge=pow(1.-clamp(dot(norm,eye),.0,1.),4.);
 vec2 st=abs(norm.y)>.69?q.xz:vec2(abs(norm.x)>.72?q.z:q.x,q.y);
 vec3 wear=texture(patina,st*.472).rgb;
 vec3 vein=texture(terrazzo,st*.374).rgb;
 float top=clamp(q.y*.19,.0,1.);
 float wall=abs(q.x+310.18);
 float light=mix(.392,.639,top)*(.943+.232*(wear.r-.5));
 vec3 fill=mix(vec3(.644,.786,.885),vec3(1.,.877,.703),.351+.478*top);
 float ambient=.5+.5*smoothstep(.0,.281,q.y);
 light*=mix(ambient,1.,abs(norm.y));
 float gloss=.483;
 float metal=.0;
 vec3 f=vec3(.0);
 float indirect_light=(.066+.934*pow(contact,1.387));
 if(kind==2){
  vec3 ao=texture(indirect,(q.zx+vec2(124.,318.))/vec2(304.,16.)).rgb;
  indirect_light=(.041+.959*ao.x)*(.074+.926*ao.y)*(.38+.677*ao.z);
  vec2 uv=q.xz/vec2(1.175,.824);
  vec2 grid=abs(fract(uv+.5)-.5);
  vec2 fw=max(vec2(.00001),fwidth(uv));
  float seam=max(band(grid.x,.0019,fw.x),band(grid.y,.0027,fw.y));
  vec2 tile=floor(uv);
  float a=cell(tile);
  float b=cell(tile+.53);
  base*=vec3(.971,.988,1.)*(.71+.221*vein.r+.226*wear.g+.083*(a-.5))*(1.-.472*seam);
  light=.371+.146*cos((q.x+310.)*1.479)*.56+.08*cos(.8278*q.z);
  float d=entry(q.z);
  float sun=(1.-smoothstep(1.11,4.8,d))*(.3+.7*smoothstep(2.,5.36,wall));
  light+=.179*sun;
  fill=mix(fill,vec3(1.,.78,.488),sun*.389+min(.239,.331*ao.z));
  light*=1.-.667*smoothstep(4.43,6.193,wall);
  light*=1.-.299*smoothstep(1.6,2.1,wall)*(1.-smoothstep(2.13,4.976,wall))*band(d-2.4,.168,.664);
  vec3 r=normalize(ray+.013*vec3(wear.r-.3,a-.5,wear.g-.413)+.017*(vein-.38));
  float ceiling=5.033/max(.001,r.y);
  float plane=(6.016-(q.x+310.)*sign(r.x))/max(.001,abs(r.x));
  vec3 p=q+r*min(ceiling,plane);
  float blur=.164+.009*min(ceiling,plane)+.228*wear.g;
  vec3 above=lamps(p.xz,blur)+vec3(.263,.276,.284);
  float zone=entry(p.z);
  vec3 side=mix(vec3(.183,.285,.346),vec3(.018,.062,.144),band(p.y-3.691,.431,blur));
  side+=vec3(.831,.777,.654)*band(p.y-4.102,.072,blur);
  side+=vec3(.632,.571,.455)*band(zone,1.737,blur)*band(p.y-1.59,1.246,blur);
  side*=1.-.46*band(repeat_m(p.z,1.889),.084,blur);
  f=mix(above,side,smoothstep(-.21,.21,ceiling-plane))*(.153+.451*edge)*(.77+.373*wear.g)*(1.-.764*seam);
  gloss=.284+.132*wear.b+.089*b+.138*seam;
 }else if(kind==1){
  gloss=.247+.173*(wear.r-.32);
  metal=.64;
  float strip=band(ray.y-.443,.021,.221);
  f=(.056+.32*edge+strip*.181)*vec3(.671,.731,.764);
  base*=.864+.261*wear.g;
 }else if(kind==3 || kind==7){
  float pane=cell(floor(vec2(q.z*.52,q.y*.30)));
  vec3 h=vec3(.063,.097,.138);
  float d=clamp((5.-q.y)/max(.003,ray.y),.0,32.);
  vec2 hit=q.xz+ray.xz*d;
  float crosslight=repeat_m(hit.y,3.68);
  vec3 ceiling=vec3(.249,.281,.318)+band(crosslight,.068,.121)*vec3(.749,.674,.581);
  vec3 back=mix(vec3(.172,.247,.309),vec3(.45,.381,.257),pane);
  float y=q.y-eye.y*2.944;
  h+=back*(.37+.29*pane)+vec3(.538,.427,.288)*band(y-3.86,.098,.119);
  h=mix(h,ceiling,smoothstep(.04,.33,ray.y)*(.263+edge*.42));
  h+=vec3(.174,.253,.282)*band(q.y+ray.y*7.61-3.79,.36,.3);
  f=h*(.412+.39*edge)*(.946+.113*wear.g);
  if(kind==3){
   float station=step(q.x,-310.);
   float centre=q.z< -10.74?-47.41:(q.z>63.53?101.12:25.93);
   float window_distance=q.z-centre;
   float privacy=smoothstep(7.8,14.82,abs(window_distance));
   float width=16.721;
   centre+=round(window_distance/width)*width*step(12.,abs(window_distance));
   vec3 room=portal(q,eye,station,centre,11.271);
   float front=(1.-edge)*(1.-.924*privacy);
   f=f*(1.-.418*front)+room*vec3(.744,.891,.946)*(.561-.204*station)*front;
  }else{
   f*=.486;
   f+=portal(q,eye,.0,.0,10.71)*(.67-.49*edge);
  }
  base*=.029;
  gloss=.152;
  metal=.352;
 }else if(kind==4){
  f=base*vec3(1.57,1.429,1.278);
  base*=.012;
  gloss=.218;
 }else if(kind==5){
  float centre=q.z< -10.74?-47.41:(q.z>63.53?101.12:25.93);
  f=portal(q,eye,.0,centre,11.23)*1.124;
  base*=.013;
 }else if(kind==6){
  f=base*.648;
  gloss=.31;
 }
 if(kind==4 || kind==6 || kind==7 || abs(q.x)<4.)indirect_light=1.;
 if(kind==0 && q.y>4.85)indirect_light*=.728+.158*cos(q.x*1.64);
 base*=indirect_light;
 f*=sqrt(indirect_light);
 ALBEDO=base*.298;
 ROUGHNESS=gloss;
 METALLIC=metal;
 SPECULAR=.317;
 EMISSION=base*fill*light+f;
}
