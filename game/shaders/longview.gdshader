shader_type spatial;
render_mode unshaded, blend_mix, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
// Aerial perspective from the terraces. Intersect the actual DEM beyond
// the final set of streamed blocks. In camera space the near and far hills
// overlap correctly as the visitor moves or changes binocular magnification.
uniform sampler2D view_depth : hint_depth_texture,filter_nearest,repeat_disable;
uniform sampler2D coast_elevation : filter_linear,repeat_disable;
uniform sampler2D wind : filter_linear_mipmap,repeat_enable;
uniform vec3 solar=vec3(-.94,.228,.249);
uniform float sundown=1.;
uniform float night=.0;
uniform float dusk=.0;
uniform float rain=.0;
uniform float amount=1.;
uniform int steps=84;
global uniform vec4 marine_drift;
varying vec3 look;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
 vec4 p=INV_PROJECTION_MATRIX*vec4(VERTEX.xy,1.,1.);
 look=mat3(INV_VIEW_MATRIX)*p.xyz;
}
void fragment(){
 float z=textureLod(view_depth,SCREEN_UV,.0).x;
 vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 float range_m=length(view.xyz)/max(.00000001,view.w);
 vec3 eye=CAMERA_POSITION_WORLD;
 vec3 ray=normalize(look);
 float alt=clamp(eye.y,22.,812.);
 float high=smoothstep(38.,305.,alt);
 float sky=1.-step(.00000001,z);
 if(range_m<47.||ray.y>.291){discard;}
 float horizon=1.-smoothstep(.006,.265,ray.y);
 float star=clamp(dot(solar,ray),.0,1.);
 float western=pow(star,4.2)*sundown;
 float overcast=1.-.79*rain;
 vec3 blue=mix(vec3(.256,.338,.401),vec3(.187,.247,.266),sundown);
 blue=mix(blue,vec3(.151,.193,.279),dusk);
 vec3 clear=mix(blue,vec3(.684,.511,.303),western*overcast);
 clear=mix(clear,vec3(.291,.319,.348),rain*.71);
 clear=mix(clear,vec3(.024,.043,.071),night);
 vec3 lower=clear+vec3(.383,.28,.138)*western*pow(star,18.)*overcast;
 lower+=vec3(.022,.016,.009)*high*sundown*(1.-night);
 // Absent ground behind the final water mesh would show the lower sky
 // dome. Use a sea-level intercept corrected for Earth curvature instead.
 float height=alt+.9;
 float sea=height/max(.000002,-ray.y-.00052);
 float distance_m=min(range_m,21000.);
 float ridge=.0;
 vec3 side=vec3(.0,1.,.0);
 float hill=0.;
 if(distance_m>4110.&&ray.y<.17&&ray.y>-.247) {
  float limit=min(min(range_m+251.,sea+94.),20350.);
  // Let the unprojected sky see terrain beyond the depth plane.
  if(sky>.5)limit=min(20350.,sea+123.);
  float t=3870.;
  float old_gap=32.;
  float old_t=3770.;
  float stride=84./float(steps);
  for(int i=0;i<112;i++) {
   if(i>=steps || t>limit){break;}
   vec3 p=eye+t*ray;
   vec2 uv=.5+p.xz/vec2(32768.,26624.);
   if(any(greaterThan(abs(uv-.5),vec2(.494,.444)))){break;}
   float curve=t*t*.000000077;
   vec4 sample_h=textureLod(coast_elevation,uv,.0);
   float y=sample_h.r*1020.;
   float gap=p.y+curve-y;
   if(gap<.0 && y>16.){
    float edge=clamp(old_gap/max(.001,old_gap-gap),.0,1.);
    t=mix(old_t,t,edge);
    ridge=smoothstep(3900.,4910.,t)*smoothstep(18.,94.,y);
    hill=y;
    distance_m=mix(distance_m,t,ridge);
    side=normalize(vec3((.502-sample_h.g)*2.48,1.,(.502-sample_h.b)*2.48));
    break;
   }
   old_gap=max(.01,gap);
   old_t=t;
   t+=stride*clamp(gap*.37+t*.008,67.,361.);
  }
 }
 float coast=(1.-ridge)*smoothstep(4200.,7380.,distance_m)*(1.-smoothstep(-.015,.051,ray.y));
 if(sky>.5&&ridge<.99)distance_m=min(distance_m,mix(21000.,sea,coast));
 vec3 world=eye+ray*distance_m;
 vec2 uv0=world.xz*.000371+marine_drift.zw*.00033;
 float high_film=textureLod(wind,uv0*.39,2.64).g;
 float turbulence=textureLod(wind,uv0*.852+vec2(.214,.06),1.52).r;
 float veil=clamp(high_film*.682+.318*turbulence,.0,1.);
 float layer=1.-smoothstep(31.,564.,world.y);
 float haze=amount*(.668+.285*layer+.38*veil+.13*high);
 haze*=1.+rain*.84;
 float mass=max(.0,distance_m-108.)*.000246*haze;
 float fog=1.-exp2(-mass);
 float strand=1.-smoothstep(.016,.241,abs(ray.y));
 lower*=.938+.091*veil+.021*layer;
 float scattering=fog*(.762+.105*strand);
 scattering+=high*.158*smoothstep(1800.,7730.,distance_m);
 scattering*=mix(1.,horizon*.674,sky*(1.-max(ridge,coast)));
 // Reflected skylight gives the sheltered coves a cool edge. Distant
 // ridges face the same sun as the playable shoreline and car glass.
 float lit=max(.0,dot(side,solar));
 float height_mix=smoothstep(50.,439.,hill);
 float through=exp2(-max(0.,distance_m-3550.)*.000169);
 vec3 dark=vec3(.039,.069,.076);
 dark=mix(dark,vec3(.013,.02,.037),night);
 vec3 slope=dark+vec3(.062,.067,.035)*lit*(.79+.5*height_mix)*(1.-night);
 slope*=.695+.461*turbulence;
 slope=mix(slope,clear,.225+.379*(1.-height_mix));
 vec3 gullies=mix(lower,slope,through);
 vec3 open=mix(lower*.876,dark+.039*(1.-night),.58*through);
 open+=vec3(.013,.013,.01)*turbulence;
 vec3 air=mix(lower,open,coast);
 air=mix(air,gullies,ridge);
 scattering*=1.-.56*smoothstep(.573,.979,night);
 float alpha=mix(clamp(scattering,.0,.966),1.,max(ridge,coast));
 float dither=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5;
 ALBEDO=max(vec3(.0001),air+vec3(.004*dither*(1.-night*.8)));
 ALPHA=clamp(alpha,.0,1.);
}
