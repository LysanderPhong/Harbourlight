shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Shared by the costume and face. Slot 5 belongs to eye fixation.
instance uniform vec4 resident_detail : instance_index(6) = vec4(0.0);
uniform sampler2D pigment:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform vec3 maturity=vec3(.0);
uniform float stubble=.631;
uniform bool protagonist=false;
uniform sampler2D character : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D contour : filter_linear_mipmap_anisotropic,repeat_disable;
uniform float rain_amount=0.;
uniform float contour_gain=0.;
uniform float warmth=0.3;
uniform vec3 skin_tint:source_color=vec3(.941,.91,.902);
void fragment(){
 vec3 orig=texture(pigment,UV).rgb;
 vec2 u=UV*24.186;
 vec3 micro=texture(grain,u).rgb;
 vec3 fuzz=texture(grain,u*vec2(-.78,.725)+vec2(.61,.39)).rgb;
 float brush=clamp((micro.z+fuzz.z*.89)*1.71,.0,1.);
 float beard=COLOR.r*stubble;
 vec2 chart=(UV-vec2(.745,.394))/.244;
 vec3 face=vec3(.75,.0,.5);
 vec4 profile=texture(contour,chart);
 vec2 edge=min(chart,vec2(1.)-chart);
 float field=smoothstep(.0,.024,min(edge.x,edge.y))*contour_gain;
 float cavity=clamp(profile.r*field,.0,.98);
 float folds=profile.g*field;
 float red=(profile.b-.166)*field;
 float mouth=smoothstep(.15,.48,red)*field;
 // The lip already carries colour in the diffuse scan.
 float tone=red*(1.-.511*mouth);
 float oils=(profile.a-.598)*field;
 if(protagonist){
  face=texture(character,chart).rgb;
 }else{
  vec4 detail=texture(character,chart);
  face.r=.75+clamp((detail.r-.75)*maturity.x*.595,-.372,.129)-maturity.y*.687*detail.a;
  face.g=detail.g*maturity.z*.779;
  face.b=.5+.454*(detail.b-.5);
 }
 float brow=face.g;
 float blood=face.b-.50;
 float eye=COLOR.g;
 float flush=COLOR.b;
 vec3 skin=orig*skin_tint;
 if(!protagonist){
  skin*=vec3(.982,.984,.967)+resident_detail.y*vec3(.072,.089,.097);
  skin*=1.+resident_detail.z*.034;
  skin*=vec3(1.+blood*.041,1.-blood*.071,1.-blood*.059);
  skin*=.992+.061*micro.g;
 }
 skin*=1.-(protagonist?.131:.068)*eye;
 skin*=clamp(.04+1.28*face.r,.036,1.29);
 skin*=vec3(1.+.071*blood,1.-.429*blood,1.-.362*blood);
 skin*=vec3(.912,.94,.974);
 
 skin*=vec3(1.+.035*flush,1.-.108*flush,1.-.071*flush);
 skin*=.94+.135*micro.g+.161*(fuzz.g-.5);
 skin*=.982+.066*(micro.r+fuzz.r-.83);
 float coverage=clamp(beard*(.326+.29*micro.g+.196*fuzz.g+.62*brush),0.,.957);
 vec3 hair=vec3(.017,.011,.008)*(.81+.68*micro.g);
 skin=mix(skin,hair,coverage);
 skin=mix(skin,hair*1.227,1.-COLOR.a);
 skin=mix(skin,hair*1.215,clamp(brow*1.034,.0,.967));
 float z=length(VERTEX);
 float detail=1.-smoothstep(.38,2.48,z);
 vec2 dx=vec2(.001953,0.);
 float gx=texture(grain,u+dx).r;
 float gy=texture(grain,u+dx.yx).r;
 // Physically stationary fine normal response. Use the same chart in all
 // poses, so laughing, chewing or closing a lid does not slide the lines.
 vec2 texel=1./vec2(textureSize(contour,0));
 float side_tex=texture(contour,chart+vec2(texel.x,0.)).g;
 float vertically=texture(contour,chart+vec2(0.,texel.y)).g;
 vec2 tension=(vec2(side_tex,vertically)-profile.g)*field;
 vec2 pores=(vec2(gx,gy)-micro.r)*(.234+beard*.132+brow*.055);
 pores+=tension*vec2(.276,-.276)*smoothstep(.002,.013,texel.y*4.0);
 NORMAL_MAP=vec3(vec2(.5)+pores*detail,1.);
 NORMAL_MAP_DEPTH=.85;
 if(!protagonist)skin=mix(skin,vec3(.021,.014,.01),clamp((.26-face.r)*1.472,.0,.603));
 float relief=clamp((1.-.671*cavity)*(1.-.912*folds),.086,1.043);
 skin*=relief;
 skin*=mix(vec3(1.),vec3(.961,.948,.976),warmth);
 skin*=clamp(vec3(1.+.034*tone,1.-tone*.479,1.-tone*.29),vec3(.34),vec3(1.09));
 skin*=mix(vec3(1.),vec3(.864,.758,.822),mouth);
 // The lower face, ears, lip and cheek diffuse clusters receive slightly
 // different amounts of light transmitted through the skin.
 float backing=FRONT_FACING?1.:.104;
 ALBEDO=skin*(protagonist?.795:.828)*backing;
 // Broad diffuse fill on the unlit cheek, with a narrow translucent rim.
 float edginess=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
 float sky_fill=.54+.46*max(.0,(mat3(INV_VIEW_MATRIX)*NORMAL).y);
 EMISSION=ALBEDO*(vec3(.022,.028,.037)*sky_fill+edginess*vec3(.048,.026,.019))*warmth;
 AO=1.-.347*cavity;
 AO_LIGHT_AFFECT=.717;
 ROUGHNESS=clamp(.539+oils*.294-.088*max(rain_amount,resident_detail.x)+beard*.127+(.55-micro.g)*.149,.334,.824);
 SPECULAR=clamp((protagonist?.324:.311)-.082*beard-.194*brow+.026*mouth,.063,.369)*backing;
 SSS_STRENGTH=.32*(1.-max(beard,brow)*.894)*(1.-.62*folds);
 BACKLIGHT=skin*vec3(.19,.058,.026)*backing;
 float lip_row=abs(UV.y-.51684);
 float interior=smoothstep(.9025,.90586,UV.x)*(1.-smoothstep(.91263,.91466,UV.x));
 interior*=1.-smoothstep(.0116,.02236,lip_row);
 interior*=field;
 ALBEDO=mix(ALBEDO,vec3(.092,.023,.016),interior*.753);
 SSS_STRENGTH*=1.-interior;
 SPECULAR*=1.-.937*interior;
 AO*=1.-.5*interior;
 BACKLIGHT*=1.-interior;
 // Recessed oral lining has its own chart. Specular response from skin must
 // never appear as a bright pixel in the narrow gap between the lips.
 if(UV.y>.887 && UV.x>.757 && UV.x<.927){
  ALBEDO=vec3(.027,.004,.003);
  ROUGHNESS=.811;
  AO=.18;
  SPECULAR=.0;
  SSS_STRENGTH=.0;
  BACKLIGHT=vec3(.0);
 }
}
