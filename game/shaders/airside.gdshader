shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/gold.gdshaderinc"
// The ramp uses the same survey coordinates from the apron and through T1 glass.
uniform sampler2D weathering:filter_linear_mipmap,repeat_enable;
uniform sampler2D satin:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D groundfield:filter_linear_mipmap,repeat_disable;
uniform sampler2D taxi_lane : filter_linear,repeat_disable,hint_default_black;
uniform sampler2D concrete:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D flow:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D aggregate:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform int style=0;
uniform float night=0.;
uniform float wet=.3;
uniform float warmth=.0;
uniform float showers=.0;
varying vec3 v;
varying vec3 p;
varying vec3 n;
varying vec3 local_n;
varying flat float through;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 v=VERTEX;
 local_n=NORMAL;
 through=step(p.y,-93.);
}
float h2(vec2 s){
 vec3 k=fract(s.xyx*vec3(.1031,.1030,.0973));
 k+=dot(k,k.yzx+33.33);
 return fract((k.x+k.y)*k.z);
}
float line(float x,float w,float aa){
 return (1.-smoothstep(max(.0,w-aa),w+aa,abs(x)))*min(1.,1.4*w/max(.001,aa));
}
vec3 sky(vec3 ray,float haze){
 vec3 a=vec3(.62,.71,.81)*(.327+.681*ray.y)*(1.-.71*night);
 if(amber>.5)a=golden_sky(ray,haze);
 return a;
}
void fragment(){
 vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
 vec3 normal=normalize(n);
 vec3 refl=reflect(-eye,normal);
 float d=length(CAMERA_POSITION_WORLD-p);
 float edge=pow(1.-clamp(dot(eye,normal),.0,1.),4.);
 vec3 paint=pow(max(vec3(.0001),COLOR.rgb),vec3(2.2));
 vec2 coords=abs(local_n.y)>.63?v.xz:(abs(local_n.z)>.7?v.xy:v.zy);
 float aa=clamp(length(fwidth(coords)),.001,6.);
 vec2 width=fwidth(coords);
 vec4 dust=texture(flow,coords*.056);
 vec4 grade=texture(flow,coords*.0107+vec2(.11,.662));
 float grit=texture(aggregate,coords*.264).g;
 float broad=texture(flow,mat2(vec2(.811,.585),vec2(-.585,.811))*coords*.00374+vec2(.472,.621)).g;
 float mineral=texture(flow,coords*.00173+vec2(.16,.67)).r;
 vec2 bump=texture(relief,coords*.38).xy-.5;
 vec3 base=paint;
 vec3 lum=vec3(.0);
 float rough=.52;
 float metal=.04;
 float occ=1.;
 float spec=.36;
 if(style<=1){
  vec2 pos=v.xz;
  // Four independent, tileable FastNoise2 octave bands. The large variation
  // covers most of the airport before a texture coordinate repeats.
  vec4 state0=texture(weathering,pos*.000321+vec2(.2241,.369));
  vec4 stain0=texture(weathering,mat2(vec2(.722,.692),vec2(-.692,.722))*pos*.0051+state0.gr*.041);
  vec3 worn=texture(satin,coords*.119).rgb;
  float away=smoothstep(64.,289.,d);
  float swirl=texture(flow,mat2(vec2(.645,.764),vec2(-.764,.645))*coords*.0187+grade.rb*.28).g;
  vec2 st=(pos+vec2(385.,459.))/vec2(1440.,960.);
  vec4 seg=texture(groundfield,st);
  vec2 limit0=min(st,1.-st);
  seg=mix(vec4(1.),seg,smoothstep(.0,.009,min(limit0.x,limit0.y)));
  float direct=mix(seg.r,seg.g,through);
  float relief0=mix(1.,direct,amber*(1.-.726*showers));
  occ=clamp(.24+.76*seg.b,.0,1.)*(.15+.85*seg.a);
  float cast=1.-relief0;
  float transfer=clamp(.22+.76*smoothstep(116.,318.,d-51.*through),.0,1.);
  float mask=1.-.86*cast*transfer;
  if(style==0 && UV2.x<1.5){
   vec2 grid=vec2(6.045,5.986);
   vec2 tile=pos/grid;
   float a=h2(floor(tile));
   vec2 fine=abs(fract(tile+.5)-.5)*grid;
   vec2 l=fwidth(tile)*grid;
   float joint=max(line(fine.x,.020,.56*l.x),line(fine.y,.021,.56*l.y));
   float bands=exp(-min(fine.x,fine.y)*4.7)*(.47+.62*dust.g);
   float eroded=smoothstep(.27,.712,dust.r*.62+grade.r*.38);
   float tire=0.;
   if(pos.x> -185. && pos.x<799.){
    float offset=abs(abs(pos.y-35.)-53.);
    float pad=abs(fract((pos.x+7.41)*.01344)-.5)*74.4;
    float drive=abs(abs(offset-29.)*.19+pad-6.491);
    tire+=.441*exp(-drive*1.632)*smoothstep(9.,24.,offset)*(1.-smoothstep(53.,75.,offset));
    tire+=.322*exp(-.39*abs(abs(offset-4.)-1.19))*smoothstep(.01,.73,dust.r);
   }
   vec3 concrete0=texture(concrete,coords*.0844+vec2(.38,.05)).rgb;
   float tint=dot(concrete0,vec3(.21,.72,.07));
   float stone=.227+.254*tint+.18*grit;
   stone*=.862+.086*a+.092*swirl+.087*(broad-.38)+.094*(mineral-.43)+.071*(dust.r-.4);
   float repair=.54*state0.g+.28*state0.b+.18*stain0.r;
   float age=smoothstep(.27,.69,repair);
   stone*=.831+.241*age+.089*state0.a+.207*(worn.g-.45)+.079*stain0.b;
   stone*=1.-.118*clamp(worn.b*.52+stain0.a*.48,.0,1.);
   stone*=mix(.97,1.157,away);
   base=mix(vec3(.789,.827,.853),vec3(1.121,1.025,.873),a*.331+swirl*.191)*stone;
   base*=1.-.096*eroded-.176*bands;
   base*=1.-(.478+.184*(1.-away))*joint;
   base=mix(base,base*vec3(.777,.812,.824),smoothstep(.697,.76,repair+.027*dust.g));
   base*=clamp(1.-tire,.38,1.);
   base*=.889+.119*pow(max(.013,dust.b),.731);
   float seam=grit*1.62+.10;
   rough=.688+a*.097+.131*seam;
   if(UV2.x>.5){
    base=mix(vec3(.042,.048,.057),vec3(.172,.175,.176),.35*dust.b+2.21*grit);
    rough=.738+.246*grit;
   }
   float pool=smoothstep(.385,.687,dust.r*.453+grade.g*.29+grade.r*.24+wet*.25-.091*a);
   float buried=clamp(.167+.191*broad-.174*mineral+.137*swirl,.091,.332);
   pool=mix(pool,buried,away);
   base*=1.-.143*wet-.191*pool;
   rough-=wet*.23+pool*.349;
   // Use the integrated BRDF beyond the apron instead of allowing each
   // distant six-metre slab to resolve the sun disc independently.
   rough=mix(rough,(.694-.143*wet+.035*swirl+.092*(state0.g-.5)+.027*(stain0.g-.5))+.053*step(.5,UV2.x),away);
   rough+=.059*(worn.g-.472)+.042*worn.b;
   base*=1.-.087*away*(1.-broad);
   vec2 perturb=bump*(.161+.083*grit-.046*pool);
   normal=normalize(normal+vec3(perturb.x,.0,perturb.y)*(1.-smoothstep(37.,161.,d)));
   refl=reflect(-eye,normal);
   if(amber>.0){
    float sheen=.19*pool+.127*edge;
    vec3 sample0=sky(refl,showers);
    lum+=min(vec3(2.24),sample0)*(.016+.426*edge)*sheen*seg.b*(.275+.725*relief0);
   }
  }else{
   rough=.596+grit*.163;
   base*=.74+dust.r*.364;
   base*=1.-.482*smoothstep(.112,.351,grit);
  }
  if(style==0 && UV2.x>2.5){
   vec3 grassA=vec3(.069,.132,.031);
   vec3 grassB=vec3(.207,.239,.071);
   float mow=.5+.5*sin(pos.y*.4188+.034*grade.b);
   float bed=smoothstep(.127,.883,state0.r*.47+.157*state0.g+.223*state0.b+.15*stain0.r);
   float patch=texture(flow,mat2(vec2(.89,.456),vec2(-.456,.89))*pos*.095+.533*grade.rb).r;
   base=mix(grassA,grassB,bed)*(.893+.215*patch+.166*(mow-.5)+.166*(state0.a-.5)+.221*(dust.r-.53));
   base*=mix(1.,.721,wet);
   if(UV2.x>3.5)base=paint*(.439+.429*swirl+.118*dust.r);
   rough=.897;
   mask*=.956;
  }
  base*=mix(vec3(.554,.683,.844),vec3(1.),mask)*(.37+.63*mask)*occ;
  spec=(UV2.x>2.5 ? .057 : mix(.261,.148,away))*mask;
  AO=occ;
  AO_LIGHT_AFFECT=.63;
 }else if(style==2){
  // Aluminium skins use folded sheet seams and subtle longitudinal weathering.
  vec2 sz=abs(local_n.y)>.81?vec2(4.2,1.67):vec2(2.16,1.87);
  vec2 p0=coords/sz;
  vec2 gap=abs(fract(p0+.5)-.5)*sz;
  float seam=max(line(gap.x,.009,width.x*.57),line(gap.y,.009,width.y*.657));
  vec3 brush=texture(satin,coords*vec2(.292,.711)).rgb;
  float stain=texture(flow,coords*vec2(.59,.049)).r;
  float stain2=texture(flow,coords*.192).r;
  float factor=h2(floor(p0));
  base*=.865+.066*factor+.174*stain-.292*seam-.131*stain2;
  metal=.255;
  base*=.853+.158*brush.g+.146*brush.r-.059*brush.b;
  rough=mix(clamp(.29+.164*dust.b+.162*stain+.091*seam,.17,.822),.503+.081*broad,smoothstep(129.,484.,d));
  rough+=.064*(brush.r-.5)+.053*brush.b;
  if(amber>.0){
   vec3 ray=normalize(refl+vec3(bump.x,.0,bump.y)*.02);
   lum+=base*min(vec3(1.7),sky(ray,showers))*(.026+.137*edge)*smoothstep(-.05,.18,ray.y);
  }
  base*=.68+.32*smoothstep(.0,3.,v.y);
 }else if(style==3){
  // A double glazed wall reflecting the cloud bank, with a second lit layer behind it.
  float high=smoothstep(6.25,8.26,v.y);
  vec2 st=coords/vec2(1.986,3.557);
  float id=h2(floor(st));
  vec2 rim=abs(fract(st+.5)-.5);
  float seam=max(line(rim.x,.009,width.x*.32),line(rim.y,.007,width.y*.19));
  vec3 ray=normalize(refl+vec3(.008*(id-.5),.004*(.5-grade.g),.003*(dust.r-.5))*high);
  vec3 source=sky(ray,showers);
  vec3 horizon=mix(vec3(.085,.108,.126),vec3(.277,.31,.337),smoothstep(-.51,.01,ray.y));
  source=mix(horizon*(1.-.67*night),source,smoothstep(-.04,.085,ray.y));
  float depth0=1.522/max(.233,dot(normal,eye));
  vec3 inside=v-eye*depth0;
  float layer=abs(fract((v.y-eye.y*depth0-.32)*.2811)-.5);
  float panel=line(layer-.349,.019,.192*aa)*(.39+.61*step(.151,id));
  float curtain=smoothstep(.461,.57,id);
  vec3 light0=mix(vec3(.469,.663,.893),vec3(1.,.739,.445),curtain);
  vec3 tint=mix(vec3(.416,.625,.739),vec3(.564,.726,.777),grade.r);
  base=paint*.12;
  lum=min(vec3(4.),source)*tint*(.333+.41*edge+.167*id)*(.612+.388*high);
  lum+=light0*high*(panel*(.357+night*1.391)+curtain*(.044+.138*night))*(1.-edge);
  lum*=1.-seam*.463*high;
  rough=.115+.063*dust.g;metal=.573;spec=.419;
 }else{
  lum=paint*(1.252+night*3.66);
  rough=.347;
 }
 if(style==0){
  vec2 apron=v.xz;
  float lane=texture(taxi_lane,(apron+vec2(768.,900.))/vec2(textureSize(taxi_lane,0))).r;
  bool remote=(apron.x>66. && apron.x<3400. && abs(abs(apron.y)-635.)<48. && (apron.x<1925. || apron.x>2130.));
  remote=remote || (apron.x>409. && apron.x<543. && apron.y< -498. && apron.y> -598.);
  remote=remote || (apron.x>819. && apron.x<1702. && abs(abs(apron.y)-455.)<48.);
  vec3 chip=texture(aggregate,apron*.089).rgb;
  vec2 slab=abs(fract(apron/6.)-.5);
  float seam=1.-.27*smoothstep(.482,.5,max(slab.x,slab.y));
  vec3 asphalt=vec3(.091,.101,.116)+chip*.32;
  vec3 apron_base=(vec3(.21,.219,.239)+chip*.38)*seam;
  if(remote || lane>.05){
   base=mix(remote?apron_base:base,asphalt,smoothstep(.05,.35,lane));
   base=mix(base,vec3(.94,.58,.045),smoothstep(.964,.998,lane));
   rough=.77;
   // The underlying terrain mixes wet apron, concrete and grass lighting.
   // Use one matte asphalt response across the whole temporary taxi ribbon.
   metal=.0;
   spec=.16;
   lum=vec3(.0);
   normal=normalize(n);
   AO=1.;
   AO_LIGHT_AFFECT=1.;
  }
 }
 ALBEDO=base;
 NORMAL=normalize((VIEW_MATRIX*vec4(normal,0.)).xyz);
 METALLIC=metal;
 float flight_height=smoothstep(22.,195.,CAMERA_POSITION_WORLD.y);
 SPECULAR=spec*(1.-.67*flight_height);
 ROUGHNESS=mix(clamp(rough,.218,.938),clamp(rough,.71,.938),flight_height);
 EMISSION=lum;
}
