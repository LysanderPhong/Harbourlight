shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled;
// The world outside every window is 3D geometry. This material only represents
// the reflection and transmission of the train's laminated glass.
uniform sampler2D saloon:filter_linear_mipmap,repeat_enable;
uniform sampler2D mottling:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float progress=.0;
uniform float distance_metres=.0;
uniform float platform_light=1.;
uniform bool outward=false;
varying vec3 pt;
varying vec3 local;
vec3 probe_saloon(vec3 r){
 vec3 cap=vec3(1.477*sign(r.x),r.y>.0?2.416:.035,11.589*sign(r.z));
 vec3 d=(cap-pt)/(r+vec3(.000057));
 vec3 p=pt+max(.003,min(min(d.x,d.y),d.z))*r;
 vec3 direction=normalize(p-vec3(.0,1.469,clamp(pt.z*.789,-8.91,8.91)));
 vec2 uv=vec2(atan(direction.x,direction.z)*.15915494+.5,.5-asin(clamp(direction.y,-1.,1.))*.318309886);
 vec3 t=textureLod(saloon,uv,1.19).rgb;
 vec3 response=t*t*5.;
 // Long fluorescent channels reflect at the physical ceiling distance.
 float roof=step(.0,r.y)*step(d.y,min(d.x,d.z));
 float strip=(1.-smoothstep(.105,.149,abs(abs(p.x)-.587)));
 float gap=1.-smoothstep(.97,1.038,abs(p.z-round(p.z/2.122)*2.122));
 response+=roof*strip*gap*vec3(1.683,1.869,1.701);
 return response;
}
void vertex(){
 pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(.0,170.,.0);
 local=VERTEX;
}
void fragment(){
 vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec2 s=vec2(local.z,local.y);
 vec3 vein=texture(mottling,s*vec2(.731,.571)).rgb-.5;
 float spots=texture(mottling,s*vec2(4.31,2.53)).r;
 vec3 normal=normalize(n+vec3(.0,vein.g,vein.r)*.0034);
 float nd=max(.017,abs(dot(normal,v)));
 vec3 r=reflect(-v,normal);
 vec3 env=probe_saloon(r);
 if(outward){
  vec3 cap=vec3(18.2*sign(r.x),r.y>.0?3.419:.03,r.z>.0?6.28:-8.081);
  vec3 dist=(cap-pt)/(r+vec3(.00007));
  vec3 hit=pt+max(.01,min(dist.x,min(dist.y,dist.z)))*r;
  vec3 dir=normalize(hit-vec3(clamp(pt.x*.89,-16.,16.),1.558,1.164));
  vec2 chart=vec2(atan(dir.x,dir.z)*.15915494+.5,.5-asin(clamp(dir.y,-1.,1.))*.3183099);
  vec3 c=textureLod(saloon,chart,1.34).rgb;
  env=c*c*5.;
 }
 float smudge=smoothstep(.09,.268,vein.g-vein.b)*(.119+spots);
 vec2 edge=min(UV,vec2(1.)-UV);
 float border=1.-smoothstep(.018,.049,min(edge.x,edge.y));
 float fres=.064+.47*pow(1.-nd,4.);
 float occlusion=(.061+fres+.029*border+.029*smudge)*(1.-.13*platform_light);
 ALBEDO=vec3(.022,.053,.059);
 METALLIC=.347;
 SPECULAR=.124;
 ROUGHNESS=.159+.228*smudge;
 EMISSION=env*(.49+.183*(1.-platform_light))+.047*smudge+.018*vec3(.15,.4,.41);
 ALPHA=clamp(occlusion,.08,.55);
}
