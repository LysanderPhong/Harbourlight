shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/mirrors.gdshaderinc"
instance uniform vec4 livery : instance_index(0)=vec4(.0);
uniform sampler2D caps : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D flecks : filter_linear_mipmap_anisotropic,repeat_enable;
instance uniform vec4 wheel_gauge : instance_index(8)=vec4(-1.434,1.345,.318,.51);
varying vec3 local_axis;
varying vec3 world;
varying vec3 local_point;
varying vec3 wnormal;
#include "res://shaders/panel_form.gdshaderinc"
vec2 weather_mark(vec3 place,vec4 pad,vec4 stroke,vec2 grain){
 vec3 q=place-pad.xyz;
 float t=length(q*vec3(1.,1.241,1.))/max(.01,pad.w);
 float exposed=1.-smoothstep(.315,.961,t);
 if(stroke.w<.01 || exposed<.001)return vec2(.0);
 vec3 across=vec3(stroke.z,0.,-stroke.x);
 float x=dot(q,across);
 // A scuff is a short irregular drag in a small contact zone. Scatter
 // length, thickness and direction separately for each raised speck.
 float fwd=dot(q,stroke.xyz);
 float h=q.y+.447*fwd;
 float drift=.106*x+.026*sin(x*7.13+pad.y*3.1);
 float cut=.0;
 float chips=.0;
 for(int i=0;i<3;i++){
  float k=float(i);
  vec2 coord=vec2(x*(2.94+1.563*k),(h+drift*(.651+.242*k))*(31.+k*23.));
  vec2 cell=floor(coord+vec2(7.39,11.159)*k);
  vec2 d=fract(coord+vec2(7.39,11.159)*k)-.5;
  float ran=hash12(cell+vec2(19.72,k*828.));
  float sec=hash12(cell+vec2(71.6,13.38));
  float off=(sec-.5)*.574+d.x*(ran-.5)*1.312;
  float norm=abs(d.y+off+grain.y*.121);
  float side=abs(d.x+grain.x*.233);
  float stretch=.049+.12*sec*sec;
  float dist=norm+side*side*stretch*6.51;
  float fade=1.-smoothstep(.257,.491,side);
  float strength=smoothstep(.23,.796,ran);
  cut=max(cut,(1.-smoothstep(stretch*.45,stretch*1.19,dist))*strength*fade);
  chips=max(chips,(1.-smoothstep(stretch*.254,stretch*2.12,dist))*(.33+ran*.601)*fade);
 }
 float target=1.-smoothstep(.142,.472,abs(h+drift));
 float energy=smoothstep(.01,.159,stroke.w);
 float layer=exposed*energy;
 float loss=layer*target*clamp(.094+cut*1.315+chips*.436+grain.x*.582-.213*t,.0,1.);
 return vec2(loss,layer*(.368+.603*target));
}

void vertex(){
 local_point=VERTEX;
 form_panels(VERTEX,NORMAL);
 local_axis=NORMAL;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wnormal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 c=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 c=mix(c,livery.rgb,livery.a);
 vec3 v=CAMERA_POSITION_WORLD-world;
 float d=length(v);
 v/=max(d,.0001);
 vec3 nn=normalize(wnormal);
 // Mid-grey paint stays coloured after the last glare comes off the clearcoat.
 float ambient_shade=clamp(COLOR.a,.12,1.);
 float upkeep=wheel_gauge.w;
 float flake=texture(weather,(local_point.xy+local_point.z*vec2(.713,.419))*2.84).r-.5;
 float fade=1.-smoothstep(11.,37.,d);
 // Clear lacquer softens the city at grazing angles. Fine orange-peel is
 // attached to the sheet rather than the camera or the world origin.
 vec2 orange=texture(weather,(local_point.xy+vec2(.65,.371)*local_point.z)*.79).rg-.5;
 vec3 dir=normalize(nn+(vec3(.009,.012,.006)*flake+vec3(orange,.0)*.017)*fade);
 // Broken droplets travel with the panel. Use a metric projection on
 // horizontal panels and an independent upright one along the flanks.
 float damp=.0;
 float dirt=.0;
 vec2 surface=vec2(local_point.z+.733*local_point.x,local_point.y+.183*local_point.x);
 vec2 variation=vec2(upkeep*.793,fract(upkeep*9.323));
 if(d<23.){
  vec3 spray=texture(flecks,surface*.813+variation).rgb;
  float z=local_point.z-wheel_gauge.x;
  float rear=local_point.z-wheel_gauge.y;
  z=abs(z)<abs(rear)?z:rear;
  float ht=local_point.y-wheel_gauge.z;
  float dist=length(vec2(z,ht));
  float arch=1.-smoothstep(.052,.311,abs(dist-wheel_gauge.z-.086));
  float base=1.-smoothstep(.133,.537+.146*spray.r+.106*spray.g,local_point.y);
  float trailing=smoothstep(.17,.488,z)*(1.-smoothstep(.528,1.526,z))*(1.-smoothstep(.284,.656,ht));
  float exposure=clamp(base*.781+arch*.69+trailing*.553,.0,1.)*smoothstep(.336,.711,abs(local_point.x));
  float rear_vortex=smoothstep(1.812,2.224,local_point.z)*(1.-smoothstep(.29,1.11,local_point.y));
  float deposition=clamp(.031+exposure+rear_vortex*.57,.0,1.);
  dirt=deposition*(.22+.78*smoothstep(.11,.869,upkeep))*(1.-smoothstep(10.,23.,d));
  dirt*=clamp(.161+spray.r*.319+(spray.g-.32)*.497+spray.b*1.17,.018,1.);
  dirt+=max(.0,.54-ambient_shade)*(.034+.183*spray.r);
  dirt*=1.-.225*showers;
  if(d<8.81 && showers>.1){
   vec2 coords=abs(local_axis.y)>.57?local_point.xz:surface*vec2(1.,-1.);
   vec3 drop=texture(caps,coords*2.53+variation).rgb;
   damp=showers*(1.-smoothstep(3.81,8.81,d))*drop.b;
   vec2 slope=drop.rg-.5;
   vec3 shift=normalize(abs(nn.y)>.89?vec3(1.,.0,.0):cross(vec3(.0,1.,.0),nn));
   dir=normalize(dir+damp*(slope.x*shift+slope.y*cross(nn,shift))*.874);
   NORMAL=normalize(mat3(VIEW_MATRIX)*dir);
  }
 }
 vec3 ref=reflect(-v,dir);
 vec3 city=skyline(world,nn,ref,d+4.,.31);
 float mu=clamp(dot(v,nn),.0,1.);
 float rim=1.-mu;
 float fresnel=.06+.861*pow(rim,4.);
 float pocket=smoothstep(.07,.68,local_point.y);
 float wet=showers*(.65+.31*dir.y);
 // A modest dye shift under room skylight for neutral, vinyl and red enamel.
 c*=.542+.221*mu+flake*.074*fade;
 c=mix(c,vec3(dot(c,vec3(.223,.712,.065))),.065+.048*upkeep);
 c*=.861+.139*ambient_shade;
 float skirt=(1.-smoothstep(.113,.43,local_point.y))*(.546+.447*orange.x);
 c=mix(c,vec3(.074,.065,.054),.151*skirt);
 c*=.84+.16*smoothstep(.182,.817,local_point.y);
 vec3 stain=vec3(.135,.116,.093)*(.48+.52*mu);
 c=mix(c,stain,clamp(dirt*.707,.0,.667));
 ALBEDO=c*mix(.537,1.,pocket)*(.77+.23*ambient_shade);
 METALLIC=(.367+.074*mu)*(1.-.641*dirt);
 ROUGHNESS=clamp(.303-.069*wet+.053*flake*fade+.081*skirt+.27*dirt+.027*(upkeep-.5)-.079*damp,.133,.727);
 CLEARCOAT=clamp(.87-.261*skirt-.396*dirt+.121*wet,.0,1.);
 CLEARCOAT_ROUGHNESS=clamp(.217-.062*wet+.057*skirt+.201*dirt+.07*orange.x,.089,.616);
 SPECULAR=.369;
 vec3 spec=city*(.121+.394*fresnel+wet*.073)*(.349+.651*pocket);
 spec*=clamp((.353+.647*ambient_shade)*(1.-.658*dirt)+.091*damp,.0,1.214);
 spec*=mix(vec3(.96,1.,1.04),c,.22);
 EMISSION=clamp(spec+c*vec3(.093,.074,.062)*(.17+.83*night)*pocket,vec3(.0),vec3(1.44));
 AO=(.522+.478*pocket)*(.239+.761*ambient_shade);
 AO_LIGHT_AFFECT=.231;
 if(impression_a.w>.02 || impression_b.w>.02){
  vec2 uv=local_point.xy+vec2(.915,-.071)*local_point.z;
  vec2 grain=texture(weather,uv*vec2(.481,2.241)).rg-.5;
  vec2 abrasion=max(weather_mark(local_point,impression_a,strike_a,grain),
                    weather_mark(local_point,impression_b,strike_b,grain));
  float bright=clamp(.549+grain.x*1.55,.12,.81);
  vec3 undercoat=mix(vec3(.041,.048,.046),vec3(.39,.374,.352),bright);
  ALBEDO=mix(ALBEDO,undercoat,abrasion.x);
  ALBEDO*=1.-.136*abrasion.y;
  CLEARCOAT*=1.-.942*abrasion.x;
  METALLIC=mix(METALLIC,.811,abrasion.x);
  ROUGHNESS=mix(ROUGHNESS,.69,.89*abrasion.x+.109*abrasion.y);
  EMISSION*=1.-.721*abrasion.x;
 }
}
