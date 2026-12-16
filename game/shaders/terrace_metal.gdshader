shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/mirrors.gdshaderinc"
varying vec3 at;
varying vec3 local;
void vertex(){
 local=VERTEX;
 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 base=pow(max(vec3(.002),COLOR.rgb),vec3(2.2));
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 v=normalize(CAMERA_POSITION_WORLD-at);
 vec3 norm_local=transpose(mat3(MODEL_MATRIX))*n;
 vec2 st=vec2(local.x+.724*local.z,local.y+.057*local.z);
 if(abs(norm_local.y)>.79)st=local.xz;
 float grain=texture(weather,st*vec2(.45,12.91)).g;
 vec3 small=texture(weather,st*vec2(1.017,1.411)).rgb;
 float broad=texture(weather,st*.407).g;
 float filaments=texture(weather,st*vec2(.541,75.4)).g;
 float seam=clamp(.72+.16*broad+.32*grain+.12*filaments-.113,.54,1.33);
 float type=floor(UV2.x+.5);
 float varnish=1.-step(.45,abs(type-2.));
 float brass=1.-step(.45,abs(type-1.));
 float lens=1.-step(.45,abs(type-3.));
 float ceramic=1.-step(.45,abs(type-4.));
 float steel=1.-varnish-brass-lens-ceramic;
 float sep=length(CAMERA_POSITION_WORLD-at);
 float inch=1.-smoothstep(1.07,15.,sep);
 float edge=pow(clamp(1.-abs(dot(n,v)),.0,1.),3.2);
 float droplet=smoothstep(.631,.8,small.g);
 vec3 r=reflect(-v,normalize(n+(small-.48)*(.021+.038*steel)*inch+vec3(.0,grain-.5,.0)*.053*steel));
 float light=(1.-night*.816)*(1.-showers*.396);
 vec3 tint=mix(vec3(.874,.917,.964),vec3(1.,.915,.731),warmth);
 vec3 smudge=skyline(at,n,r,20.+sep*8.,.428);
 vec3 env=mix(smudge,mirror_sky(r,4.13),.149+.518*smoothstep(-.14,.28,r.y));
 float day=smoothstep(.82,.985,warmth);
 // Softened lower reflection of the teak boards, rails and horizon.
 vec3 down=vec3(.121,.074,.046)*light;
 vec3 upper=mix(vec3(.214,.296,.341),vec3(.435,.389,.321),day*.71);
 float sky=smoothstep(-.26,.175,r.y);
 vec3 image=mix(down,upper,sky)*light;
 image=mix(image,env,.347+.081*steel);
 image+=tint*vec3(.131,.122,.102)*light*exp2(-abs(r.y-.013)*8.6);
 float gloss=mix(.14,.27,steel)+.089*brass+.663*lens;
 float colour_loss=.59*steel+.42*brass+.81*lens;
 vec3 specular=image*(.31+.64*edge+gloss)*(.36+.467*steel+.611*brass+.688*lens-.19*ceramic);
 vec3 metal_tint=mix(vec3(.971,.974,1.),vec3(1.,.74,.392),brass);
 vec3 patina=mix(base,base*vec3(.66,.78,.783),.53*smoothstep(.654,.87,broad+.081*grain));
 if(lens>.1){
  float sky_light=smoothstep(-.19,.09,r.y);
  vec3 glass_tint=mix(vec3(.039,.114,.182),vec3(.117,.215,.184),sky_light);
  float highlight=pow(max(.0,dot(r,normalize(vec3(-.512,.327,.715)))),17.);
  vec3 line=vec3(.201,.293,.296)*smoothstep(.45,.82,sky_light);
  specular=image*vec3(.33,.57,.717)*(.317+edge*1.152)+glass_tint*light*.311+line*light*.31+vec3(.334,.313,.27)*highlight*light;
 }
 ALBEDO=patina*seam*(1.-colour_loss)*(1.-.098*droplet*showers);
 METALLIC=.29*steel+.35*brass+.09*varnish;
 SPECULAR=.257+.101*brass+.152*lens;
 EMISSION=specular*metal_tint*seam*.69+patina*light*.043;
 ROUGHNESS=clamp(.451-.099*steel-.107*brass-.25*lens+.084*ceramic+(small.g-.5)*.12+(grain-.5)*.091-.104*showers,.132,.729);
}
