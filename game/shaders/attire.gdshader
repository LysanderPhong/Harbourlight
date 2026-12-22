shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Shared by the costume and face. Slot 5 belongs to eye fixation.
instance uniform vec4 resident_detail : instance_index(6) = vec4(0.0);
// The colour, exposure relief and original pattern are independent. The
// source textures are authored for seven different garment layouts.
uniform sampler2D textile:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D weave:filter_linear_mipmap,repeat_enable;
uniform sampler2D twill:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D crumple:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D seams:hint_default_white,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 dye:source_color=vec3(.64,.72,.81);
uniform vec3 thread:source_color=vec3(.24,.31,.38);
uniform int article=0;
uniform float style=.0;
uniform float oxford=.0;
uniform float damp=.0;
uniform float ease=1.;
uniform float original=1.;
varying float height;
void vertex() {
 // Keep the textile relief in the garment's own normal frame. Tight fitted
 // mesh islands and small trim remain exactly on the original contours.
 float h=textureLod(twill,UV,.84).a-.5;
 height=h;
 float d=max(h,.19*h);
 VERTEX+=NORMAL*d*(.0056*ease);
}
float stripe(float p,float thickness){
 float span=fwidth(p);
 float core=abs(fract(p)-.5);
 return (1.-smoothstep(thickness*.51,thickness+span*.48,core))*(1.-smoothstep(.16,.74,span));
}
void fragment() {
 vec3 ink=texture(textile,UV).rgb;
 vec4 tailor=texture(twill,UV);
 float source_ao=texture(seams,UV).r;
 vec3 normal0=texture(crumple,UV).rgb;
 vec3 local=texture(weave,UV*6.007+vec2(.113,.531)).rgb-.5;
 float energy=dot(ink,vec3(.255,.658,.087));
 float sheen=.0;
 float rough=.793;
 float fleck=cos(UV.x*8631.9)*sin(UV.y*11014.3)*(1.-smoothstep(.000092,.00148,length(fwidth(UV))));
 vec3 cloth=ink;
 float ao=mix(1.,source_ao,original);
 float brightness=.998+.091*local.y+.043*local.x+.041*fleck;
 float strength=1.;
 if(article==0){
  // The cut of the jacket, shirt, cuffs, necktie and buttons share one atlas.
  float white=smoothstep(.068,.277,energy);
  float lapel=clamp(.566+energy*22.51,.49,1.35);
  float pin=stripe(UV.x*89.77+UV.y*3.176,.036)*smoothstep(.635,.927,style);
  vec3 wool=(vec3(.009,.012,.016)+thread*.813)*lapel;
  wool+=pin*vec3(.018,.021,.026);
  float blue=smoothstep(.008,.06,ink.b-ink.r);
  vec3 tie=mix(vec3(.039,.066,.112),vec3(.159,.031,.057),smoothstep(.43,.72,style));
  tie*=.72+stripe((UV.x+UV.y)*97.,.2)*1.1;
  vec3 poplin=mix(vec3(.76,.755,.697),dye,.424+.187*oxford)*clamp(.511+energy*.773,.45,1.07);
  cloth=mix(mix(wool,poplin,white),tie,blue*(1.-white*.851));
  float facing=1.-clamp(abs(dot(NORMAL,VIEW)),.0,1.);
  sheen=.058*pow(facing,3.07)+.116*blue;
  rough=.697-.118*blue;
  strength=.91;
 }else if(article==1){
  // Silk blouses and knee-length skirts. Narrow woven satin stripes
  // share the original cut. The closet chooses the colour of each piece.
  float blouse=(UV.y>.516 || UV.x>.761)?1.:.0;
  float red=clamp((ink.r-ink.g)*2.12,.0,1.);
  float line=red*(.31+.66*style);
  vec3 silk=mix(dye,thread,style>.804?.571:.164);
  vec3 border=mix(silk*vec3(.477,.572,.621),vec3(.59,.503,.31),style);
  silk=mix(silk,border,line);
  silk*=.786+.231*clamp(.142+energy*4.1,.0,1.);
  float facing=clamp(abs(dot(NORMAL,VIEW)),.0,1.);
  sheen=.137*pow(1.-facing,2.21);
  vec3 skirt=(vec3(.012,.017,.023)+thread*.65)*(.639+.521*smoothstep(.0,.094,energy));
  cloth=mix(skirt,silk,blouse);
  rough=.71-.12*blouse;
  strength=.669;
 }else if(article==2){
  // Lightweight jacket with contrasting shirt and denim.
  float jeans=smoothstep(.024,.103,ink.b-ink.r);
  float band=clamp((ink.r-ink.g)*2.58,.0,1.);
  vec3 grey=mix((.629+5.13*energy)*mix(thread,vec3(.139,.168,.163),.248),ink,jeans);
  cloth=mix(grey,dye*.426,band);
  sheen=.051;
  strength=.734;
 }else if(article==3){
  // Indigo work shirt and the light denim at a rolled cuff.
  float overshirt=UV.x<.356 || UV.x>.707?1.:.0;
  float wash=clamp(energy*13.02,.087,1.321);
  vec3 shirt=mix(thread,dye,.256+.15*oxford)*wash;
  shirt*=vec3(.88,.947,1.06);
  cloth=mix(ink*.77,shirt,overshirt);
  strength=.879;
  sheen=.043;
 }else{
  float aprons=smoothstep(.059,.248,ink.b-ink.r);
  vec3 bib=mix(thread,vec3(.031,.102,.183),.543);
  cloth=mix(min(ink,vec3(.89,.87,.797))*dye,bib*(.62+.754*energy),aprons);
  strength=.685;
  sheen=.014;
 }
 // Satin catches a narrower highlight on the ridge of each fold.
 float ridge=smoothstep(.51,.83,tailor.a);
 float wet=max(damp,resident_detail.x);
 rough+=.062*resident_detail.z-.109*ridge;
 cloth*=vec3(1.)+resident_detail.y*vec3(.105,.024,-.089);
 float shade=tailor.b;
 float valley=clamp((.48-tailor.a)*.647,.0,.171);
 vec2 perturb=(normal0.xy-.5)*original*.79+(tailor.rg-.5)*strength;
 vec2 warp=local.xy*.039+.006*fleck;
 NORMAL_MAP=vec3(clamp(.5+perturb+warp,vec2(.081),vec2(.919)),1.);
 NORMAL_MAP_DEPTH=.912;
 float threads=mix(.77,1.,ao)*mix(.69,1.,shade);
 ALBEDO=clamp(cloth*brightness*(1.-.162*wet)*threads*(1.+.051*height-valley),vec3(.0027),vec3(.971));
 SPECULAR=.233+.245*sheen+.064*ridge+.065*wet;
 ROUGHNESS=clamp(rough+local.r*.09-.26*wet,.396,.925);
 RIM=.153+sheen*.29;
 RIM_TINT=.824;
 AO=clamp(ao*shade,.214,1.);
 AO_LIGHT_AFFECT=.66;
}
