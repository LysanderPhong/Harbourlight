shader_type spatial;
render_mode unshaded,fog_disabled,blend_add,cull_disabled,depth_draw_never,depth_test_disabled,shadows_disabled;
#include "res://shaders/sunline.gdshaderinc"
global uniform vec4 marine_drift;
uniform sampler2D scene:hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D patch:filter_linear_mipmap,repeat_enable;
uniform vec3 source=vec3(-.941,.228,.249);
uniform float power=1.;
uniform int count=52;
uniform float density=.83;
uniform float silver=.82;
uniform float feature=.74;
uniform float scattering=.872;
varying vec3 direction;
varying flat vec3 towards;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
 vec4 pos=INV_PROJECTION_MATRIX*vec4(VERTEX.xy,1.,1.);
 direction=mat3(INV_VIEW_MATRIX)*pos.xyz;
 vec3 s=mat3(VIEW_MATRIX)*source;
 vec4 star=PROJECTION_MATRIX*vec4(s,0.);
 towards=vec3(star.xy/max(.027,star.w)*.5+.5,star.w);
}
float dither(vec2 f){return fract(52.982*.1*10.*fract(dot(f,vec2(.06711056,.00583715))));}
float phasefn(float mu,float g){
 float z=1.+g*g-2.*g*mu;
 return (1.-g*g)*inversesqrt(z*z*z);
}
void fragment(){
 float z=textureLod(scene,SCREEN_UV,.0).x;
 vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 float meters=min(7320.,length(v.xyz)/max(v.w,.0000001));
 vec3 ray=normalize(direction);
 vec3 org=CAMERA_POSITION_WORLD;
 float g=clamp(dot(ray,source),-1.,1.);
 float mu=max(g,.0);
 float rand=fract(dither(FRAGCOORD.xy)+fract(TIME*60.)*.6180339887);
 vec2 lens=towards.xy-SCREEN_UV;
 float direct=.0;
 float observed=.0;
 float sky=.0;
 float length_ray=min(5210.,meters);
 float valley=1.-smoothstep(60.,1731.,abs(org.y-134.));
 float base_open=1.;
 vec2 downwind=normalize(vec2(-source.z,source.x));
 vec2 scud=downwind*(marine_drift.x*4540.)+marine_drift.zw*.171;
 if(towards.z>.03&&mu>.227&&meters>.53){
  // A short screen-space occlusion integral adds the shadow of leaves,
  // poles, street canopies, trains and the moving foreground silhouette.
  float open=.0;
  float weight=.0;
  float stride=1./24.;
  for(int i=0;i<24;i++){
   float t=(float(i)+rand)*stride;
   vec2 uv=SCREEN_UV+lens*(t*.947);
   if(max(uv.x,uv.y)>1.||min(uv.x,uv.y)<.0)break;
   float d=textureLod(scene,uv,.0).r;
   float mask=1.-smoothstep(.000006,.000021,d);
   float k=1.38-t*.79;
   open+=mask*k;
   weight+=k;
  }
  base_open=mix(.25,clamp(open/max(weight,.00001),.0,1.),smoothstep(.0,6.,weight));
 }
 // Integrate through sunlit vapour, in metres. No layer is pasted over the
 // silhouette, and a point on land changes lighting when it crosses a shadow.
 if(meters>.61&&g>-.16){
  // The foreground crosses only a few metres of mist. Reserve the longest
  // integration for open water and the gaps between the towers.
  int passes=count;
  if(length_ray<96.)passes=min(count,length_ray<25.?6:12);
  else if(length_ray<367.)passes=min(count,18);
  else if(length_ray<972.)passes=min(count,32);
  float n=float(passes);
  float stepm=length_ray/n;
  float samples=.0;
  for(int i=0;i<64;i++){
   if(i>=passes)break;
   float t=(float(i)+rand)*stepm;
   vec3 point=org+ray*t;
   float altitude=max(-.0,point.y);
   if(altitude>1810.)break;
   float volume=exp2(-.000364*t-.00228*altitude);
   float radius=textureLod(patch,(point.xz-marine_drift.zw)*vec2(.000377,.000506),1.63).r;
   float lit=in_light(point);
   float strength=mix(.64,1.26,radius);
   // The sun crosses a broken bank of low cloud above The Peak. Project
   // its openings down the light ray, so that they remain fixed in space.
   vec2 pin=point.xz+source.xz*max(.0,1078.-point.y)/source.y;
   vec2 deck=(pin-scud)*vec2(.000373,.000618)+vec2(.329,.736);
   float opening=textureLod(patch,deck,1.79).g*.61+textureLod(patch,deck*.368,.942).r*.39;
   float shaft=.323+.767*smoothstep(.357,.631,opening);
   float ad=lit*strength*mix(1.,shaft,feature);
   direct+=volume*ad;
   observed+=volume;
   samples+=strength*volume;
  }
  direct*=stepm*.001;
  observed*=stepm*.001;
  sky=samples*stepm*.001;
 }
 
 float urban=1.-exp2(-meters*.044);
 float disk=exp2(-max(.0,1.-g)*8.836);
 float mist=phasefn(g,.692)*.0327+phasefn(g,.886)*.0077;
 float full=mix(1.,base_open,.421*smoothstep(.064,.951,towards.z));
 float exposure=mist*direct*full*valley;
 float shafts=pow(base_open,1.52)*(.0311+.159*disk)*silver;
 shafts*=smoothstep(.0,.679,mu)*urban*valley*smoothstep(.027,.286,towards.z);
 // Long shadows from the edge of the bank. Resolve the openings in a
 // plane perpendicular to the solar vector, using world directions so that
 // turning the camera changes which rays enter the frame.
 vec3 right=normalize(vec3(-source.z,.0,source.x));
 vec3 up=cross(source,right);
 vec2 axis=vec2(dot(ray,right),dot(ray,up));
 vec2 polar=axis/max(.000001,length(axis));
 vec2 gap=polar*.523-vec2(marine_drift.x*.239,marine_drift.y*1.09)+vec2(.64,.215)+org.xz*vec2(.000107,.000088);
 float sheet=textureLod(patch,gap,2.411).g;
 float hard=textureLod(patch,gap*2.123,1.681).b;
 float slant=textureLod(patch,gap*1.333,2.48).r;
 float cloud_hole=smoothstep(.404,.718,sheet*.62+hard*.154+slant*.226);
 // The higher spray layer scatters less in shadow, and falls away beneath
 // the marine layer or when the observer turns away from the solar azimuth.
 float softened=smoothstep(-.011,.292,polar.y);
 float into_cloud=smoothstep(-.21,.612,polar.x*-1.);
 float angle_gate=smoothstep(.429,.936,mu)*(1.-smoothstep(.996,.99998,mu));
 float scatter_band=cloud_hole*softened*angle_gate*(.341+.889*into_cloud);
 float lit_air=smoothstep(.139,1.928,direct)*(.32+.68*base_open);
 float cone=scattering*scatter_band*(.174+.19*mu)*lit_air;
 float airglow=(.0042+.0134*disk)*min(1.52,sky+.06*observed);
 vec3 sunlit=mix(vec3(1.,.692,.372),vec3(1.,.878,.637),pow(mu,24.));
 vec3 light=sunlit*(exposure*density+shafts)+vec3(.79,.835,.84)*airglow;
 light*=mix(.87,1.146,cloud_hole*.782);
 light+=vec3(1.,.764,.436)*cone;
 ALBEDO=clamp(light*power,.0,2.37);
 ALPHA=1.;
}
