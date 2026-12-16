shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/runoff.gdshaderinc"
uniform sampler2D symbols:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D pavement:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wear:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grit:filter_linear_mipmap,repeat_enable;
uniform float night=0.;
uniform float wet=.43;
varying vec3 point;
varying vec3 delta;
void vertex(){
 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 delta=CAMERA_POSITION_WORLD-point;
 from_main=(CAMERA_VISIBLE_LAYERS&8u)==0u?1.:0.;
}
void fragment(){
 vec3 pigment=texture(symbols,UV).rgb;
 vec2 pos=point.xz;
 float d=length(delta);
 vec3 pave=texture(pavement,pos*.211).rgb;
 vec3 sand=texture(wear,pos*.211).rgb;
 vec3 noise=texture(grit,pos*.639).rgb;
 float patch=texture(grit,pos*.139).b;
 float enamel=pigment.r;
 float erode=clamp((.822-sand.r)*.56+(.54-noise.r)*.43+(.46-patch)*.78,.0,.712);
 float minimum=.374-.27*smoothstep(14.,44.,d);
 if(enamel<minimum+erode*.576||erode>.544)discard;
 float stripe=clamp(pigment.b/max(.01,enamel),.0,1.);
 vec3 paint=mix(vec3(.908,.522,.047),vec3(.882,.868,.798),smoothstep(.12,.79,stripe));
 float solvent=clamp(1.-erode*.72,.21,1.)*(.745+.184*noise.g+.172*sand.r);
 float outline=smoothstep(minimum,.747,enamel);
 float water=wet*(.135+.823*smoothstep(.29,.746,patch+.14*noise.r));
 vec2 slope=(pave.xy*2.-1.)*(.342-.247*water)+.012*(noise.rg-.5);
 NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(vec3(slope.x,1.,slope.y)));
 ALBEDO=paint*solvent*mix(.717,1.,outline)*(.957-.261*water);
 ROUGHNESS=clamp(.464+.13*sand.g+.19*erode-water*.52,.201,.857);
 SPECULAR=.347+.21*water;
 METALLIC=.027;
 AO=clamp(sand.r+.065,.48,1.);
 if(has_road&&from_main>.5&&d<115.){
  EMISSION=runoff(point,delta,SCREEN_UV,slope*2.17,water,ROUGHNESS,.76);
 }
}
