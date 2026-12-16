shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D artwork:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D sky:source_color,filter_linear_mipmap,repeat_enable;
uniform vec4 region;
uniform bool vinyl=false;
uniform bool indoor=false;
uniform bool electronic=false;
uniform bool sheltered=false;
varying vec3 normal_world;
varying vec3 at;
void vertex(){
 normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 ink=texture(artwork,UV*region.zw+region.xy).rgb;
 vec3 v=normalize(CAMERA_POSITION_WORLD-at);
 float tilt=clamp(dot(v,normal_world),.0,1.);
 float edge=pow(1.-tilt,3.);
 vec3 ray=reflect(-v,normal_world);
 vec2 coord=vec2(atan(ray.x,ray.z)*.15915494+.5,acos(clamp(ray.y,-1.,1.))*.31830988);
 vec3 view=textureLod(sky,coord,2.4).rgb;
 vec2 bevel=min(UV,1.-UV);
 float x=min(bevel.x*3.1,bevel.y);
 float area=smoothstep(.014,.023,x);
 if(!vinyl){
  ink*=.81+.19*smoothstep(.02,.086,x);
  ink=mix(vec3(.019,.024,.026),ink,area);
 }
 float power=electronic?1.:sheltered?.119:.058;
 if(vinyl)power=.0;
 vec3 glazed=vec3(.0);
 if(electronic){
  // The LED pitch and cabinet seams are only resolved at short range.
  vec2 grid=UV*vec2(1248.,384.);
  vec2 dist=abs(fract(grid)-.5);
  float pixels=1.-smoothstep(.14,.79,length(fwidth(grid)));
  float shade=smoothstep(.31,.48,max(dist.x,dist.y))*.29*pixels;
  vec2 cell=fract(UV*vec2(13.,4.));
  vec2 seam=min(cell,1.-cell);
  vec2 fw=max(vec2(.0005),.56*fwidth(UV*vec2(13.,4.)));
  vec2 cut=(1.-smoothstep(vec2(.0),fw+vec2(.009),seam))*min(vec2(1.),.006/fw);
  ink*=1.-shade-.219*max(cut.x,cut.y);
  float light=exp(-abs(ray.y+.085*ray.x-.321)*124.);
  float mullion=smoothstep(.013,.031,abs(fract(ray.x*7.3)-.5));
  float scene=smoothstep(.01,.38,abs(ray.x))*(1.-smoothstep(.49,.719,abs(ray.x)));
  glazed=(view*.239+vec3(.718,.851,1.)*mullion*scene*.082+(indoor?vec3(.58,.51,.411)*light:vec3(.0)))*(.62+1.4*edge);
  power=indoor?1.45:1.17;
  power*=area;
 }else if(sheltered&&!vinyl){
  glazed=view*(.078+.17*edge);
 }
 ALBEDO=ink*(vinyl?.96:electronic?.087:.782);
 EMISSION=glazed*area+ink*power*(.77+.23*tilt)+view*((vinyl?.013:.027)+edge*(vinyl?.08:.28));
 METALLIC=vinyl?.21:.036;
 ROUGHNESS=vinyl?.34:electronic?.168:sheltered?.223:.372;
 SPECULAR=.396;
 CLEARCOAT=.34;
 CLEARCOAT_ROUGHNESS=.32;
}
