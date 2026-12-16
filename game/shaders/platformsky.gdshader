shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/gold.gdshaderinc"

uniform sampler2D flow : repeat_enable, filter_linear_mipmap;
uniform float night=0.;
uniform float warmth=1.;
uniform float showers=0.;
varying vec3 loc;
varying vec3 facing;
float entropy(vec2 st){
 vec3 p=fract(vec3(st.xyx)*vec3(.14371,.13869,.12791));
 p+=dot(p,p.yzx+24.75);
 return fract((p.x+p.y)*p.z);
}
void vertex(){
 loc=VERTEX;
 facing=NORMAL;
}
void fragment(){
 vec3 ray=normalize((INV_VIEW_MATRIX*vec4(-VIEW,0.)).xyz);
 float dist=length(VERTEX);
 float sun=pow(max(.001,dot(ray,solar)),4.);
 vec3 n=normalize(facing);
 float front=max(.0,dot(n,solar));
 float illum=(1.-night*.957);
 float shadowed=.348+.652*smoothstep(-11.,23.,loc.y);
 float direct=front*shadowed*(1.-.93*showers);
 vec3 indirect=vec3(.266,.362,.453)*(.56+.45*max(.0,n.y))+.061;
 vec3 sunlight=mix(vec3(1.,.946,.773),vec3(1.42,.862,.378),warmth);
 vec3 tint0=pow(COLOR.rgb,vec3(2.15));
 vec3 wall=(indirect+sunlight*direct)*illum*tint0;
 vec3 color0=wall;
 if(UV2.x< -1.5){
  vec3 pan=texture(flow,UV*.0087).rgb;
  vec3 patch=texture(flow,UV*.0727).rgb;
  float land=smoothstep(.18,.72,COLOR.g);
  vec3 trees=mix(vec3(.032,.089,.049),vec3(.109,.137,.057),pan.r*patch.b);
  vec3 terrain=mix(trees,vec3(.239,.234,.217)*(.657+.65*pan.b),smoothstep(.07,.71,COLOR.r)*(1.-COLOR.b));
  vec3 under=terrain*(.544+.644*pan.g+.443*patch.r)*(indirect+front*sunlight)*illum;
  vec3 sea=vec3(.085,.207,.266)*(.866+patch.g*.249)+vec3(.662,.429,.193)*pow(sun,3.);
  color0=mix(sea*illum,under,land);
 }else if(UV2.x>=0.){
  vec2 u=UV;
  float id=UV2.x;
  vec2 rect=fract(u);
  vec2 cell=floor(u);
  vec2 border=min(rect,1.-rect);
  float office=UV2.y;
  float noise=entropy(cell+vec2(id,31.));
  float variation=entropy(vec2(id,cell.y));
  float strip=entropy(vec2(id,cell.x));
  float scale=max(max(fwidth(u.x),fwidth(u.y)),.005);
  float depth=clamp(.89+.112*strip+.193*variation,.0,1.21);
  vec2 trim=border-vec2(mix(.123,.026,office),mix(.159,.089,office));
  float box=min(trim.x,trim.y);
  float pane=smoothstep(-scale*.53,scale*.53,box);
  float frame=1.-smoothstep(.003,.021+.43*scale,abs(trim.x-.218));
  float rail=1.-smoothstep(.0,.027+.27*scale,abs(trim.y-.185));
  float split=smoothstep(-scale*.5,.017,abs(rect.x-.5));
  float shade=smoothstep(.0,.05+scale,box);
  float mortar=1.-.583*(1.-smoothstep(.0,.074+scale,border.y));
  float reveal=smoothstep(.0,.155+scale,rect.y)*.31+.69;
  vec3 refl=reflect(ray,n);
  vec3 env=golden_sky(refl,showers);
  float fres=pow(1.-abs(dot(n,ray)),4.);
  vec3 blue=mix(vec3(.093,.137,.161),vec3(.019,.047,.062),shadowed*.634);
  vec3 window0=blue+env*vec3(.148,.217,.251)*(.52+1.07*office+fres)*(.573+.479*noise);
  float drawn=1.-smoothstep(.0,scale+.04,1.-rect.y-.853*noise*noise);
  window0=mix(window0,wall*.777+vec3(.063,.063,.054),.677*drawn);
  vec3 lamps=mix(vec3(1.72,.842,.313),vec3(.945,1.16,1.142),smoothstep(.6,.8,variation));
  float lit=step(noise,.093+night*.274+office*.15);
  float lights=lit*(.68+.52*strip)*(.54+night*.747)*(1.-drawn*.645);
  vec3 glass=(window0*illum+lamps*lights)*(.441+.559*split)*(.793+.207*shade);
  glass*=1.-.41*max(frame,rail);
  vec3 full=mix(wall*reveal*mortar,glass,pane)*depth;
  vec3 avg=mix(wall,window0*illum+lamps*(.047+.121*night),.38+.326*office);
  color0=mix(full,avg,smoothstep(.11,.62,scale))*(.616+.384*shadowed);
 }
 vec3 haze=mix(vec3(.337,.466,.555),vec3(.931,.694,.433),sun);
 float diffuse=1.-exp2(-dist*(.000854+.00234*showers));
 color0=mix(color0,haze*illum,diffuse);
 ALBEDO=color0*(.973+sun*.182);
}
