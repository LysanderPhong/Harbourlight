shader_type spatial;
#include "res://shaders/afterglow.gdshaderinc"
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://shaders/gold.gdshaderinc"
#include "res://shaders/sunline.gdshaderinc"
uniform sampler2DArray spectrum : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool use_spectrum=false;
uniform sampler2D planar : filter_linear, repeat_disable;
uniform sampler2D waves : filter_linear_mipmap, repeat_enable;
uniform sampler2D chop : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D coast : filter_linear, repeat_disable;
uniform sampler2D sky_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float night=0.;
uniform float warmth=.35;
uniform float gain=1.;
uniform float sky_yaw=.38;
uniform float reflect_scene=1.;
uniform vec4 wake=vec4(0.,0.,1.,0.);
uniform vec4 boats[5];
uniform int splashes=0;
uniform vec4 breaks[4];
uniform vec4 launches[3];
uniform float wake_power=0.;
uniform float showers=0.;
uniform vec3 sun_dir=vec3(-.96,.16,-.22);
varying vec3 world;
varying vec3 eye;
varying vec2 rest;
varying float breakers;
varying float rise;

vec2 ship_coords(vec2 p,vec4 ferry){
 vec2 rel=p-ferry.xy;
 return vec2(dot(rel,vec2(ferry.w,-ferry.z)),dot(rel,ferry.zw));
}
vec2 trail(vec2 s,float noise,float t){
 float along=s.y;
 float across=abs(s.x);
 float run=clamp(along+15.82,0.,138.);
 float bow=min(3.68,run*.57);
 float fade=smoothstep(-16.,-9.,along)*(1.-smoothstep(29.,122.,along));
 float edge=across-bow-.235*run;
 float stern=exp(-across/(2.3+run*.069))*smoothstep(9.9,17.4,along);
 float foam=exp(-abs(edge+.85*noise)/(.42+run*.045))+.96*stern;
 foam+=.8*exp(-abs(across-bow)*1.9)*(1.-smoothstep(8.,15.,along));
 float swell=(.146+.09*cos(along*1.43+3.2*t))*exp(-abs(edge)/1.34)*cos(edge*2.);
 swell+=.087*exp(-abs(edge+1.9)*.39)*sin(edge*2.7+along*.2);
 return vec2(fade*foam,fade*swell);
}
// A superposition of dispersive gravity waves. Keep analytic slopes independent
// of triangle size so that the rings of coarser geometry never show in the highlights.
void wave(vec2 p,vec2 dir,float k,float amp,float phase,float t,inout vec3 disp,inout vec2 slope){
 float a=k*dot(p,dir)-sqrt(9.81*k)*t+phase;
 float cs=cos(a);
 float sn=sin(a);
 disp+=vec3(.58*dir.x*cs,sn,.58*dir.y*cs)*amp;
 slope+=dir*(k*amp*cs);
}
void gravity(vec2 p,float t,float d,out vec3 shift,out vec2 grad){
 shift=vec3(.0);
 grad=vec2(.0);
 float shoal=1.-smoothstep(38.,178.,d);
 float swell=1.-smoothstep(139.,690.,d);
 wave(p,vec2(.822,.57),.318,.087,.42,t,shift,grad);
 wave(p,vec2(-.171,.985),.56,.077,3.2,t,shift,grad);
 wave(p,vec2(.396,.918),.913,.046*swell,.31,t,shift,grad);
 wave(p,vec2(.711,.703),1.273,.028*swell,2.47,t,shift,grad);
 wave(p,vec2(-.833,.553),1.745,.021*shoal,4.78,t,shift,grad);
 wave(p,vec2(.253,.967),2.697,.012*shoal,1.627,t,shift,grad);
 shift*=1.+showers*.51;
 grad*=1.+showers*.51;
}
// Spectrum is one solution to the finite-depth wave equation with
// wind-wave and crossing harbour lobes. Lerp phases, never UV positions.
vec4 moments(vec4 q){
 return (q-.5)*vec4(1.034,1.034,.462,1.769);
}
vec4 actual_sea(vec2 p,float t,float lod){
 vec2 uv=p/26.25;
 float ph=mod(t*8.,84.);
 vec4 first=textureLod(spectrum,vec3(uv,floor(ph)),lod);
 vec4 next=textureLod(spectrum,vec3(uv,mod(floor(ph)+1.,84.)),lod);
 return moments(mix(first,next,fract(ph)));
}
vec4 waveslope(vec2 p,float t,vec2 dx,vec2 dy){
 vec2 uv=p/26.25;
 float ph=mod(t*8.,84.);
 vec4 first=textureGrad(spectrum,vec3(uv,floor(ph)),dx/26.25,dy/26.25);
 vec4 next=textureGrad(spectrum,vec3(uv,mod(floor(ph)+1.,84.)),dx/26.25,dy/26.25);
 return moments(mix(first,next,fract(ph)));
}
void vertex(){
 vec2 p=VERTEX.xz+CAMERA_POSITION_WORLD.xz;
 rest=p;
 float r=length(VERTEX.xz);
 vec3 shift;
 vec2 grad;
 gravity(p,TIME,r,shift,grad);
 vec2 froth=vec2(.0);
 float ocean=1.-smoothstep(400.,1910.,r);
 if(use_spectrum && r<98.){
  vec4 free_surface=actual_sea(p,TIME,clamp(log2(.867+r*.061),.0,3.6));
  float blend=1.-smoothstep(21.,98.,r);
  shift.y+=free_surface.z*blend*.733;
  shift.xz+=free_surface.xy*blend*.077;
 }
 if(ocean>0.){
  if(wake_power>.0 && distance(wake.xy,p)<142.)froth+=trail(ship_coords(p,wake),0.,TIME)*wake_power;
  for(int i=0;i<3;i++){
   vec4 ferry=launches[i];
   if(distance(p,ferry.xy)<164. && dot(ferry.zw,ferry.zw)>.5){
    float scale=i==0?1.401:.848;
    vec2 uv=ship_coords(p,ferry)*scale;
    froth+=trail(uv,.0,TIME)*(i==2?1.143:.833);
   }
  }
  for(int i=0;i<5;i++){
   vec4 ferry=boats[i];
   if(distance(p,ferry.xy)<142. && dot(ferry.zw,ferry.zw)>.5)froth+=trail(ship_coords(p,ferry),.0,TIME)*.89;
  }
 }
 breakers=froth.x;
 shift.y+=froth.y;
 shift*=ocean;
 VERTEX=vec3(p.x,.0,p.y)+shift;
 rise=shift.y;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 eye=CAMERA_POSITION_WORLD-world;
}
vec2 sphere_uv(vec3 d){
 return vec2((atan(d.x,d.z)-sky_yaw)/6.2831853+.5,acos(clamp(d.y,-1.,1.))/3.1415926);
}
void fragment(){
 float dist=length(eye);
 vec3 V=normalize(eye);
 vec2 p=rest;
 float t=TIME;
 float fine=1.-smoothstep(28.,178.,dist);
 float far_view=smoothstep(149.,1600.,dist);
 vec3 shift;
 vec2 grad;
 gravity(p,t,dist,shift,grad);
 vec3 large=texture(waves,p*vec2(.0059,.011)+vec2(-.003,-.005)*t).rgb;
 vec2 gust=(large.rg-.5);
 vec2 curl=vec2(sin(p.y*.091+t*.43),cos(p.x*.163-t*.39));
 vec3 a=texture(chop,p*.057+vec2(-.027,-.058)*t+gust*.066+curl*.012).rgb-.5;
 vec2 rot=mat2(vec2(.745,.667),vec2(-.667,.745))*p;
 vec3 b=texture(chop,rot*.102+vec2(.029,-.071)*t+a.rg*.018).rgb-.5;
 vec3 c=texture(chop,p*.39+vec2(-.041,-.139)*t+b.rg*.026).rgb-.5;
 vec2 crosswind=mat2(vec2(.745,-.667),vec2(.667,.745))*b.rg;
 float sea_state=(.811+.713*gust.x+.324*gust.y+.46*showers);
 vec2 rip=(a.rg*.414+crosswind*.219+c.rg*(.052+.137*fine))*sea_state;
 if(amber>.0){
  vec2 small=texture(chop,rot*.553+.016*curl-vec2(.162,.194)*t).rg-.5;
  rip+=small*(.228*fine+.036);
  rip*=1.725;
  grad*=.851;
 }
 float focused=.0;
 float spray=.0;
 if(use_spectrum){
  vec2 dx=dFdx(p);
  vec2 dy=dFdy(p);
  // The ray footprint grows dramatically along the depth axis. Maintain
  // the cross-wave component at a distance with bounded anisotropy.
  float stretch=clamp(length(dy)/(length(dx)+.0001),1.,42.);
  float oblique=smoothstep(4.,27.,stretch);
  float drift=1.-smoothstep(48.,933.,dist);
  mat2 heading=mat2(vec2(.826,.5637),vec2(-.5637,.826));
  vec4 nearband=waveslope(p,t,dx*.741,dy*mix(.821,.391,oblique));
  vec2 f=(heading*p)*3.827+vec2(5.763,7.916)+gust*1.087;
  vec4 small=waveslope(f,t*1.918+1.237,heading*dx*2.918,heading*dy*2.309);
  vec2 capillaries=transpose(heading)*small.xy;
  vec2 current=nearband.xy*(.837+.203*drift)+capillaries*(.227+.26*fine);
  spray=clamp(.419+nearband.w+.516*small.w+.19*large.r,.0,1.);
  focused=clamp(nearband.w*.931+small.w*.537+.586*b.z,-.683,.976);
  float shift_strength=(.768+.432*sea_state)*(.93+showers*.352);
  rip=rip*mix(.431,.341,drift)+current*(shift_strength*(.846+.217*drift));
  grad*=1.119;
 }
 grad=(grad+rip)*(1.-.65*far_view);
 grad+=gust*.044;
 float shore=61.;
 float lather=0.;
 if(dist<326.){
  shore=texture(coast,(world.xz+vec2(7201.,5401.))/vec2(16384.,9216.)).r*64.-4.;
  float impact=clamp((rise+.21)*2.6,0.,1.);
  lather=1.-smoothstep(-.7,2.69+impact*1.67,shore+a.z*1.91+large.g*.35);
  lather*=.38+impact*.81;
 }
 float wash=breakers;
 if(wake_power>.0 && distance(p,wake.xy)<140.){
  wash=max(wash*.57,trail(ship_coords(p,wake),b.z+a.x,t).x*wake_power);
 }
 float wakes=.0;
 float under=.0;
 float edge_foam=.0;
 for(int i=0;i<3;i++){
  vec4 ferry=launches[i];
  if(distance(p,ferry.xy)<185. && dot(ferry.zw,ferry.zw)>.5){
   float scale=i==0?1.389:.848;
   vec2 q=ship_coords(p,ferry)*scale;
   vec2 noise=gust*vec2(1.31,2.33)+a.rg*.86;
   float bow=trail(q+noise,b.z+a.g,t).x;
   float width=abs(q.x+b.z*.913);
   float flow=smoothstep(12.,24.,q.y)*(1.-smoothstep(29.,132.,q.y));
   float rollers=exp(-width/(1.31+.105*max(.0,q.y)+.0002))*flow;
   float swell=smoothstep(-16.8,-14.2,q.y)*(1.-smoothstep(10.,14.5,q.y));
   float down=(1.-smoothstep(2.53,5.42,width))*swell;
   under+=down;
   wakes+=rollers;
   float velocity=i==2?1.023:i==0?.43:.861;
   wash+=velocity*(bow*.789+rollers*.271);
   edge_foam+=velocity*(.79*bow+rollers*.774);
  }
 }
 if(splashes>0){
  for(int k=0;k<splashes;k++){
   vec4 impact=breaks[k];
   vec2 v=world.xz-impact.xy;
   float rr=dot(v,v);
   if(rr>244.)continue;
   float splash_d=sqrt(rr+.0001);
   float age=impact.z;
   float u=splash_d-(age*3.36+.17);
   float energy=impact.w*exp(-age*.883);
   float w=.187+.089*age;
   float pulse=exp(-abs(u)/w);
   float peak=pulse-.48*exp(-abs(u+.418)/(.93*w));
   float wakelet=sin(14.8*u)*exp(-u*u/1.2)*.296;
   grad+=v/splash_d*energy*(peak+wakelet)*.45;
   wash+=energy*(.966*pulse+.712*exp(-splash_d*splash_d/(.42+age)));
  }
 }
 float foam=0.;
 if(lather+wash>.003){
  vec3 bubble=texture(waves,world.xz*.339+vec2(.04,-.18)*t+grad*.26).rgb;
  vec3 swirl=texture(waves,world.xz*.137+vec2(-.42,.62)*t).rgb;
  float density=wash*(.33+swirl.b*1.37)+lather*(.14+.92*bubble.g);
  float strand=bubble.r*.76+bubble.g*.5+a.z*.28+b.z*.57+.46*c.z;
  foam=clamp(smoothstep(.31,1.44,strand+density*.42)*density,0.,1.);
  grad+=(bubble.rb-.5)*clamp(density,.0,1.)*.39;
 }
 if(showers>.001){
  vec2 wind=texture(waves,p*.628+vec2(t*.06,-t*.236)).gb-.5;
  grad+=wind*showers*(.086+.178*fine);
 }
 vec3 N=normalize(vec3(-grad.x,1.,-grad.y));
 vec3 ray=reflect(-V,N);
 float nv=clamp(dot(V,N),.0,1.);
 float grazing=pow(1.-nv,4.);
 float fresnel=.043+.94*grazing;
 vec2 side=normalize(INV_VIEW_MATRIX[0].xz+vec2(.0001));
 vec2 forward=vec2(-side.y,side.x);
 vec2 bend=vec2(-dot(grad,side),-dot(grad,forward));
 vec2 distortion=bend*vec2(.096,.533)*(.49+.56*fine+.17*grazing);
 distortion.y+=rise*min(.066,1.43/max(dist,1.));
 vec2 coord=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+distortion;
 if(use_spectrum){
  // Project a world-space reflected ray through the mirrored camera. The
  // old linear distortion has the wrong sign for waves on a receding face.
  vec3 proj=mat3(VIEW_MATRIX)*(ray*vec3(1.,-1.,1.));
  vec2 slope_uv=.5*vec2(PROJECTION_MATRIX[0][0],-PROJECTION_MATRIX[1][1]);
  vec2 projected=.5+slope_uv*proj.xy/max(-proj.z,.111);
  vec2 delta=projected-vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
  float shore_damp=smoothstep(4.,38.,shore)*smoothstep(-.02,.18,ray.y);
  vec2 gentle=delta/(1.+vec2(1.512,1.94)*abs(delta))*mix(.55,1.,shore_damp);
  coord=vec2(SCREEN_UV.x,1.-SCREEN_UV.y)+gentle*(.78+.14*fine);
  coord.y+=rise*min(.059,.89/max(dist,1.));
 }
 vec2 cu=clamp(coord,vec2(.003),vec2(.997));
 vec3 refl=texture(planar,cu).rgb;
 vec2 blur=vec2(.00039,.0016+.0033*abs(bend.y)+.0018*showers);
 vec3 light=texture(planar,cu+blur).rgb+texture(planar,cu-blur).rgb;
 refl=mix(refl,.5*light,.31+far_view*.37);
 // The reflection camera returns a display-referred, ACES tone-mapped view.
 refl=pow(max(refl,vec3(0.)),vec3(2.2));
 vec2 env_uv=sphere_uv(normalize(vec3(ray.x,abs(ray.y)*.71,ray.z)));
 vec3 upper=texture(sky_tex,env_uv).rgb;
 if(abs(night-.761)<.025)upper=blue_panorama(upper,abs(ray.y)*.71,pow(clamp(cos((env_uv.x-.6)*6.283185)*.5+.5,.0,1.),2.732));
 upper*=gain;
 if(abs(night-.761)>=.025)upper*=mix(vec3(.8,.91,1.),vec3(.43,.721,1.14),night);
 float valid=smoothstep(.0,.064,coord.y)*smoothstep(.0,.048,1.-coord.y)*smoothstep(.0,.034,min(coord.x,1.-coord.x));
 vec3 bounce=mix(upper*.61,refl,valid*reflect_scene);
 float scatter=clamp(.66+rise*.97+large.b*.32+a.z*.34,.3,1.4);
 vec3 deep=mix(vec3(.024,.058,.063),vec3(.006,.014,.018),night);
 vec3 jade=mix(vec3(.059,.128,.127),vec3(.018,.038,.04),night);
 vec3 body=mix(deep,jade,clamp(.235+rise*.85+.46*a.z-.21*grad.y,.0,1.))*scatter;
 body*=.82+.18*smoothstep(.0,6.,shore);
 vec3 water=mix(body,bounce,(.126+.719*fresnel)*(1.-.16*showers));
 float salinity=.63+.38*sea_state;
 water*=salinity*mix(vec3(.83,.94,.98),vec3(.761,.792,.829),night);
 float lum=dot(water,vec3(.246,.651,.103));
 water=mix(water,vec3(lum)*vec3(.878,1.,1.07),.213+.136*night);
 float spec=clamp(dot(ray,normalize(sun_dir)),0.,1.);
 float shine=pow(spec,682.)*3.371+.176*pow(spec,72.)+.072*pow(spec,24.);
 vec3 sun=mix(vec3(1.,.95,.85),vec3(1.,.47,.19),warmth);
 sun=mix(sun,vec3(.37,.63,1.),pow(night,4.));
 water+=sun*shine*(1.-night*.93)*(1.-showers*.949);
 water=mix(water,upper*.46,smoothstep(1950.,6250.,dist)*.82);
 vec3 foam_color=mix(vec3(.61,.81,.84),vec3(.121,.211,.283),night);
 water=mix(water,foam_color*(.91+.69*a.z+.5*grad.x),foam*.93);
 if(amber>.01){
  // Prefer the dark, broken reflected horizon to the unoccluded high sky.
  // The shallow slopes of the harbour chop catch light on separate ripples.
  vec3 r=normalize(vec3(ray.x,max(.0,ray.y),ray.z));
  vec3 back=golden_sky(r,showers);
  vec2 cross_swell=normalize(vec2(-V.z,V.x)+.0001);
  float crest=dot(cross_swell,grad);
  float glint=pow(max(.0,dot(normalize(-V.xz),normalize(solar.xz))),18.);
  float streak=pow(clamp(dot(normalize(-V.xz),normalize(solar.xz)),.0,1.),49.);
  float face_light=smoothstep(-.06,.37,ray.y+.867*crest+.139*(c.x+.487*a.z));
  float fine_edge=pow(max(.0,nv),.546);
  float ramp=smoothstep(.051,.537,abs(V.y));
  float sunlit=in_light(world+vec3(.0,1.821,.0));
  float filter_mist=1.-.877*showers;
  vec3 deep_harbour=mix(vec3(.008,.015,.023),vec3(.023,.042,.046),.479+.234*large.g+.262*a.z);
  deep_harbour*=.586+.82*scatter;
  vec3 broken=clamp(refl,vec3(.008,.018,.028),vec3(2.8,2.5,2.1));
  float mask=smoothstep(.031,.237,abs(crest)+.207*abs(a.z)+.067*large.g);
  vec3 blue=mix(vec3(.117,.164,.207),broken*.83,valid*reflect_scene*.756);
  float burn=.27+.64*min(1.,face_light+.198*mask);
  vec3 reflected_colour=mix(blue*burn,back*(.104+.131*glint),(.08+.593*face_light)*mask);
  float grazing_amount=fresnel*(.472+.0*glint)+.091*face_light;
  vec3 harbour=mix(deep_harbour,reflected_colour,grazing_amount);
  harbour*=vec3(.811,.842,.855)*(.684+.24*sea_state+.174*sunlit);
  float direct=pow(spec,3211.)*2.551+pow(spec,486.)*.578+pow(spec,64.)*.14;
  float scatter_lobe=pow(spec,21.)*.059+streak*(.028+.147*face_light);
  vec3 shimmer=vec3(1.,.819,.498)*(direct+.793*scatter_lobe+.032*glint*burn)*filter_mist;
  harbour+=shimmer*(.13+.87*sunlit)*1.124;
  harbour+=vec3(.068,.074,.079)*smoothstep(139.,1460.,dist);
  float declination=dot(normalize(-V.xz),normalize(solar.xz));
  if(use_spectrum){
   vec3 sky_light=min(back,vec3(1.93,1.87,1.69));
   float hit=clamp(face_light+.433*crest+.66*focused+.161*a.z,.0,1.);
   vec3 sky_foam=mix(vec3(.181,.241,.266),sky_light*.477,smoothstep(-.08,.452,ray.y));
   vec3 sparkle=mix(broken,sky_foam,mix(1.,.347,valid*reflect_scene));
   float vanish=smoothstep(.473,.93,abs(V.y));
   float catch_light=pow(max(.0,hit),1.47)*(.186+grazing*.249)*(1.-.82*vanish);
   harbour=mix(harbour,sparkle*(.413+.426*spray),catch_light);
   // Visible glitter from the narrow distribution of slopes that actually
   // reflect the low sun into this pixel. Spread increases into the distance.
   float widening=smoothstep(22.,570.,dist);
   float sun_dot=clamp(dot(ray,solar),.0,1.);
   vec3 sun_colour=vec3(1.,.842,.561);
   float powder=exp2((sun_dot-1.)*mix(12274.,491.,widening));
   float fierce=powder*(2.973-2.27*widening)*(.282+.718*spray);
   float glimmer=exp2((sun_dot-1.)*126.43)*(.22+.062*spray);
   harbour+=sun_colour*sunlit*filter_mist*(fierce+glimmer);
   float broken_rim=smoothstep(.083,.318,ray.y)*(.466+.558*spray);
   float short_crests=clamp(.281*focused+.265*(spray-.42),-.166,.249);
   harbour*=1.+short_crests*(1.-.851*widening);
   harbour+=sun_colour*(.055+.16*streak)*broken_rim*glint*sunlit*(1.-vanish);
   harbour+=vec3(.014,.024,.032)*(.128+.717*hit)*(1.-glint)*(.21+.847*fine);
  }
  float ripple_shade=.714+.479*smoothstep(-.135,.34,ray.y-.41*crest+.293*a.z);
  harbour*=ripple_shade*(1.-.225*ramp);
  harbour=mix(harbour,vec3(photopic(harbour))*vec3(.92,1.,1.08),.264*(1.-glint));
  harbour=mix(harbour,vec3(.613,.657,.636)*(.846+.733*a.z+.418*grad.x),foam*.91);
  float glancing=pow(max(.0,declination),16.);
  harbour*=mix(vec3(.721,.966,1.088),vec3(1.081,.974,.871),glancing);
  float specular_dot=clamp(dot(ray,solar),.0,1.);
  float points=exp2((specular_dot-1.)*1571.)*sunlit*(1.-.887*showers);
  harbour+=vec3(1.,.692,.334)*points*(.283+.627*spray);
  water=harbour;
 }
 water*=1.-clamp(under,.0,1.)*.71;
 vec3 brine=mix(vec3(.57,.76,.79),vec3(.051,.127,.18),night);
 if(amber>.01)brine=vec3(.797,.79,.664);
 float breakup=texture(waves,p*.067+grad*.184).b;
 float fizz=edge_foam*(.034+.894*large.b+.873*c.z+breakup*.79);
 water=mix(water,brine,smoothstep(.091,2.276,fizz)*.63);
 if(amber>.01){
  float field=max(.0,dot(normalize(-V.xz),normalize(solar.xz)));
  float reflected_haze=pow(field,9.81)*smoothstep(-.11,.365,ray.y+.116*b.z+.054*c.z);
  water+=vec3(.112,.093,.057)*reflected_haze*(1.-smoothstep(194.,470.,dist));
 }
 // With a high eye, distant ship wash is seen through an intervening
 // surface. Resolve broad tide fronts and light wind streaks in metres.
 float high=smoothstep(52.,286.,CAMERA_POSITION_WORLD.y);
 if(high>.001){
  vec2 direction=mat2(vec2(.86,.51),vec2(-.51,.86))*p;
  vec2 stream=texture(waves,direction*vec2(.00159,.00361)+vec2(.00076,-.000271)*t).rg;
  vec3 sweeps=texture(waves,direction*vec2(.00341,.021)+stream*.111-vec2(.00036,.00317)*t).rgb;
  float windrow=.67+.382*sweeps.b+.226*stream.g;
  float band=abs(sweeps.g-.518);
  float wave_cut=smoothstep(.08,.39,band);
  float converge=1.-smoothstep(.011,.056,abs(stream.x+.135*sweeps.b-.481));
  float sheen=1.-smoothstep(.39,.84,sweeps.r);
  float stirred=clamp(edge_foam*.893+.41*foam,.0,1.);
  vec3 ocean=water*vec3(.634,.878,1.042)*windrow;
  ocean+=vec3(.004,.016,.016)*(1.-night)*(.68+.218*sheen+.263*converge+.289*wave_cut);
  vec3 pale=mix(vec3(.127,.197,.214),vec3(.076,.099,.105),night);
  ocean=mix(ocean,pale*windrow,stirred*(.34+.174*stream.x));
  ocean*=1.-.287*stirred;
  // Planar radiance from the lit shore, spread along the chop at dusk.
  float nocturne=smoothstep(.589,.972,night);
  vec3 quiver=max(refl-vec3(.018,.023,.031),vec3(.0));
  vec3 coast_glow=quiver*valid*reflect_scene*(.648+.583*sweeps.b);
  ocean+=coast_glow*nocturne*vec3(.994,.873,.697);
  water=mix(water,ocean,high);
 }
 // The ocean uses its own fog pass. Rejoin the low sky beyond the shipping lanes.
 float offshore=smoothstep(1560.,11300.,dist);
 if(offshore>.0 && amber>.01){
  float west=pow(max(.0,dot(normalize(-V.xz+vec2(.00001)),normalize(solar.xz))),6.);
  vec3 marine=mix(vec3(.121,.187,.226),vec3(.678,.468,.269),west);
  water=mix(water,marine,offshore*.74*(1.-.58*showers));
 }
 ALBEDO=clamp(water,vec3(.0001),vec3(5.));
}
