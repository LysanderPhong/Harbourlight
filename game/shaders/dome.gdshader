shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled,shadows_disabled;
// Projection onto a real hemispherical screen. The projector origin is fixed
// in the auditorium rather than in the camera, as in a physical planetarium.
uniform sampler2D stars:filter_linear_mipmap,repeat_enable;
uniform sampler2D galaxy:filter_linear_mipmap,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform int show=0;
uniform float seconds=0.;
uniform float radius=10.22;
uniform float spring=2.84;
varying vec3 location;
void vertex(){location=VERTEX;}
float sq(float x){return x*x;}
float gauss(float x){return exp(-x*x);}
float hash1(float x){return fract(sin(x*3.1481)*45177.643);}
mat2 rot(float a){
 vec2 b=vec2(cos(a),sin(a));
 return mat2(b,vec2(-b.y,b.x));
}
float shadow(vec3 start,vec3 sun,vec3 center,float r){
 vec3 d=center-start;
 float along=dot(d,sun);
 float h=length(d-sun*max(.0,along));
 return 1.-.906*smoothstep(r-.012,r+.006,h);
}
vec3 saturn(vec3 sky,vec3 v,float clock){
 // Intersect the camera ray with the planet and with the inclined ring
 // plane separately. The ring can lie on either side of the disk.
 vec3 c=normalize(vec3(.101+.051*sin(clock*.116),.562+.024*cos(clock*.138),-.821));
 vec3 axis=normalize(vec3(-.247,.971,.237));
 vec3 sun=normalize(vec3(-.635,.693,.355));
 float r=.211;
 float t=dot(c,v);
 float d=length(v*t-c);
 if(t<.0||d>r*2.26)return sky;
 float k=dot(axis,v);
 float plane=k>.01?dot(axis,c)/k:50.;
 float R=length(v*plane-c)/r;
 vec3 cut=plane*v-c;
 float to=t-sqrt(max(.0,r*r-d*d));
 float aa=.00167;
 float disc=1.-smoothstep(r-aa,r+aa,d);
 if(d<r+aa){
  vec3 n=normalize(v*to-c);
  float ndsun=dot(n,sun);
  float lat=dot(axis,n);
  float theta=atan(n.x,n.z);
  float sm=textureLod(grain,vec2(theta*.222-clock*.008,lat*.914),1.45).g-.5;
  float zones=lat+sm*.041+.0084*sin(lat*44.);
  float belts=.237*(sin(zones*46.)+.455*sin(zones*186.))+.246*sin(zones*16.76+.19);
  float tone=smoothstep(.02,.815,abs(lat)-belts*.162);
  vec3 col=mix(vec3(1.,.813,.514),vec3(.434,.325,.239),tone);
  col*=clamp(.942+belts*.433,.624,1.241);
  float trans=-dot(n*r,axis)/dot(sun,axis);
  float radius_shadow=length(n*r+sun*trans)/r;
  float sr=trans>0.?smoothstep(1.15,1.22,radius_shadow)*(1.-smoothstep(2.015,2.122,radius_shadow)):.0;
  float rim=pow(1.-clamp(-dot(n,v),.0,1.),2.52);
  vec3 day=col*(.06+.941*max(.0,ndsun+.035)*(1.-sr*.673));
  day+=rim*(vec3(.537,.436,.311)*smoothstep(-.21,.71,ndsun)+vec3(.053,.092,.137));
  sky=mix(sky,day,disc);
 }
 if(plane>.0&&plane<4.&&R>1.074&&R<2.126&&(disc<.31||plane<to)){
  float interval=smoothstep(1.125,1.231,R)*(1.-smoothstep(2.011,2.089,R));
  float edge=1.-smoothstep(.008,.026,abs(R-1.77));
  float bands=.53+.163*sin(R*74.41)+.075*sin(R*352.86)+.16*sin(R*19.51);
  float tau=interval*(.284+.508*bands+.293*smoothstep(1.323,1.413,R))*(1.-.903*edge);
  float e=1.-shadow(v*plane,sun,c,r)*.922;
  vec3 dust=mix(vec3(.906,.733,.531),vec3(.684,.664,.628),smoothstep(1.529,1.979,R))*(.461+.614*bands)*e;
  sky=mix(sky,dust,clamp(tau,.0,.987));
 }
 return sky;
}
vec3 eclipse(vec3 sky,vec3 v,float s){
 vec3 target=normalize(vec3(.021,.491,-.934));
 float d=length(v-target);
 float phase=sin(s*.218);
 vec3 moon=normalize(target+vec3(.058*phase,.017*sin(.391*s),.0));
 float halfmask=length(v-moon);
 float solar=1.-smoothstep(.214,.216,d);
 float disc=1.-smoothstep(.214,.217,halfmask);
 float theta=atan(v.x-target.x,v.y-target.y);
 vec3 st=textureLod(grain,vec2(theta*1.273,.429-s*.016+d*.62),1.21).rgb;
 float coronal=.71+.53*st.r+.341*st.g+.24*sin(theta*8.75+s*.077);
 float lift=max(.0,d-.214);
 float stream=exp(-lift*16./max(.31,coronal));
 vec3 sun=vec3(1.,.781,.436)*(solar*6.74+1.16*stream+.733*gauss(lift*59.)+.96*exp(-max(.0,halfmask-.216)*91.)*solar);
 float lightpath=1.-smoothstep(.217,.321,d);
 sky=sky*(1.-.736*lightpath)+sun;
 vec3 body=vec3(.003,.008,.018)+vec3(.242,.137,.074)*gauss((halfmask-.215)*393.);
 return mix(sky,body,disc);
}
vec3 morning(vec3 sky,vec3 v,float s){
 // An orbital sunrise and a moving silvery terminator, with an ozone limb.
 vec3 c=normalize(vec3(.0,-.528,-.831));
 vec3 point=normalize(vec3(.318*cos(s*.051),.412+sin(s*.184)*.091,-.898));
 float h=dot(v,c)-.555;
 float t=dot(v,point);
 float q=length(v-point);
 float intensity=clamp(.86+sin(s*.184)*.6,.3,1.4);
 sky*=.574;
 sky+=vec3(1.,.673,.273)*(.098*exp(-q*2.5)+1.916*exp(-q*12.)+6.55*gauss(q*39.))*intensity;
 vec3 rim=mix(vec3(.137,.495,1.),vec3(1.,.47,.132),exp(-q*3.452)*.79);
 sky+=rim*(.127*gauss(h*8.7)+.64*gauss(h*47.)+1.52*gauss(h*186.));
 if(h>.0){
  vec2 uv=vec2(atan(v.x,-v.z)*.366+s*.00192,sqrt(h)*1.229);
  vec3 p=textureLod(grain,uv*vec2(.923,.628),1.32).rgb;
  vec2 uv2=uv*vec2(2.47,.862)+(p.gb-.5)*.455;
  float m=textureLod(grain,uv2,.0).r+textureLod(grain,uv2*4.67,.0).g*.362;
  float cloud=smoothstep(.56,.908,m);
  vec3 blue=mix(vec3(.018,.055,.121),vec3(.381,.472,.521),cloud);
  blue*=exp(-h*4.314)*(.926+.364*t);
  blue+=vec3(.794,.453,.226)*pow(max(.0,t),15.)*(.176+.637*cloud);
  sky=mix(sky,blue,smoothstep(.0,.013,h));
 }
 return sky;
}
void fragment(){
 vec3 dir=normalize(location-vec3(.0,spring,.0));
 float s=seconds;
 vec3 pole=normalize(vec3(.578,.672,.423));
 vec3 s0=normalize(vec3(-.015,.539,-.81));
 vec3 tangent=normalize(cross(s0,pole));
 vec3 middle=normalize(cross(pole,tangent));
 vec2 equator=rot(-s*.0051)*vec2(dot(middle,dir),dot(tangent,dir));
 float u=atan(equator.y,equator.x)*.159154943+.5;
 float b=asin(clamp(dot(dir,pole),-1.,1.));
 vec2 mapuv=vec2(u,b*.318309886+.5);
 vec2 uv=vec2(u,b*.534+.5);
 float haze=1.-smoothstep(.753,.921,abs(b));
 vec2 cloud=textureLod(galaxy,uv,.404).rg;
 float brush=textureLod(grain,mapuv*vec2(9.,7.),.611).b;
 float spike=textureLod(stars,mapuv,.474).r;
 float mist=haze*sq(cloud.x)*(.78+.643*brush);
 vec3 dust=mix(vec3(.149,.343,.847),vec3(1.,.651,.354),cloud.y);
 vec3 sky=vec3(.0023,.006,.017)+haze*vec3(.021,.046,.092)*gauss(b*2.571)+dust*mist*.741;
 sky+=vec3(.823,.906,1.)*(spike*spike*4.717+spike*.6)*(.816+.347*brush);
 if(show==0)sky=saturn(sky,dir,s);
 if(show==1){
  if(dir.z<-.04){
   vec2 film=dir.xy/(-dir.z);
   for(int i=0;i<5;i++){
    float j=float(i);
    float k=fract(s*(.235+.051*hash1(j+.897))+j*.368);
    vec2 xy=vec2(.77+.71*(hash1(j+1.87)-.5),.561+.53*hash1(j+144.7));
    vec2 aim=normalize(vec2(.958,.271+.167*hash1(j*8.131)));
    vec2 diff=film-xy+aim*(1.611*k);
    float tail=dot(diff,aim);
    float line=dot(diff,vec2(aim.y,-aim.x));
    float ramp=smoothstep(.08,.261,k)*(1.-smoothstep(.691,.894,k));
    vec3 light=mix(vec3(.633,.774,1.),vec3(1.,.921,.817),hash1(j+1.4));
    sky+=light*(gauss(length(diff)*145.)*3.73+gauss(line*337.)*exp(-abs(tail)*14.)*step(.0,tail)*2.751)*ramp;
   }
  }
 }
 if(show==2)sky=eclipse(sky,dir,s);
 if(show==3)sky=morning(sky,dir,s);
 float seam=abs(fract(atan(dir.x,dir.z)*3.81971863)-.5);
 float panel=1.-.207*(1.-smoothstep(.00024,.0026,seam))*smoothstep(.027,.316,length(dir.xz));
 ALBEDO=sky*panel*smoothstep(-.032,.127,dir.y)+vec3(.0038,.0052,.0104);
}
