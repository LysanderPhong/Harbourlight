shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D plates : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D ink : filter_linear_mipmap_anisotropic,repeat_disable;
uniform float night=.0;
instance uniform float registration : instance_index(1)=.0;
instance uniform float motor : instance_index(2)=1.;
instance uniform float braking : instance_index(3)=.0;
#include "res://shaders/panel_form.gdshaderinc"
void vertex(){form_panels(VERTEX,NORMAL);}
void fragment(){
 // Derivatives must be taken before branching on the material. Taking
 // implicit anisotropic derivatives of clamped coordinates at plate corners
 // can yield an invalid footprint on some Vulkan drivers.
 vec2 dx=dFdx(UV);
 vec2 dy=dFdy(UV);
 int kind=int(UV2.y+.01);
 vec3 col=pow(clamp(COLOR.rgb,vec3(.001),vec3(1.)),vec3(2.2));
 float energy=.0;
 float r=.269;
 float metal=.219;
 if(kind==1||kind==2){
  float k=clamp(floor(registration+.1),.0,255.);
  vec2 bucket=vec2(mod(k,8.),floor(k/8.));
  vec2 uv=(bucket+clamp(UV,vec2(.019,.054),vec2(.981,.946)))/vec2(8.,32.);
  vec2 grid=vec2(8.,32.);
  float mask=textureGrad(plates,uv,dx/grid,dy/grid).r;
  if(isnan(mask)||isinf(mask)){mask=1.;}
  mask=clamp(mask,.0,1.);
  vec3 paint=kind==1?vec3(.582,.605,.554):vec3(.819,.436,.034);
  col=mix(vec3(.007,.009,.011),paint,mask);
  energy=.037+.083*night+(kind==2?.327:.152)*night*motor;
  r=.409;
  metal=.021;
 }else if(kind==3){
  float opacity=textureGrad(ink,UV,dx,dy).r;
  if(isnan(opacity)||isinf(opacity))opacity=.0;
  if(opacity<.348)discard;
  col=vec3(.841,.887,.833)*(.694+.306*opacity);
  energy=.058;
  r=.343;
  metal=.103;
 }else{
  float e=max(.001,UV2.x);
  float tail=step(.57,col.r)*step(col.g,.068);
  float v=fract(UV2.y);
  float power=clamp(motor+.21*step(.88,v),0.,1.);
  float lamp=smoothstep(.46,.744,dot(col,vec3(.255,.644,.101)));
  energy=e*(v+(1.-v)*night)*(.018+.982*power);
  energy*=mix(1.,.674+.326*night,lamp);
  energy*=mix(1.,1.68+.38*night,tail*braking);
  col*=mix(.48+.47*power,.076+.296*power+.114*night,lamp);
  r=mix(.327,.224,lamp);
  metal=mix(.22,.37,lamp);
  energy*=mix(1.,1.18+night*.993,lamp);
 }
 if(any(isnan(col))||any(isinf(col)))col=vec3(.09);
 if(isnan(energy)||isinf(energy))energy=.0;
 ALBEDO=clamp(col,.0,1.);
 SPECULAR=.369;
 ROUGHNESS=r;
 METALLIC=metal;
 EMISSION=col*min(energy,4.13);
}
