shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/runoff.gdshaderinc"
uniform sampler2D flecks:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D blocks:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cast_stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D top_normal:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D noise_tex:filter_linear_mipmap,repeat_enable;
uniform float night=.0;
uniform float showers=.0;
uniform float warmth=.0;
varying vec3 world;
void vertex(){from_main=(CAMERA_VISIBLE_LAYERS&8u)==0u?1.:0.;world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float square(vec2 p){
 vec3 k=fract(vec3(p.xyx)*vec3(.1073,.1099,.1011));k+=dot(k.zxy,k+13.53);return fract((k.x+k.z)*k.y);
}
void fragment(){
 bool vertical=UV.x>2.5;
 bool kerbstone=UV.x>1.5;
 vec3 n=normalize(cross(dFdy(world),dFdx(world)));
 if(UV.x>3.5)vertical=abs(n.y)<.64;
 vec3 eye=CAMERA_POSITION_WORLD-world;
 n=dot(n,eye)>.0?n:-n;
 vec2 xy=vec2(world.x*.805-world.z*.593,world.x*.593+world.z*.805);
 // Running-bond granite blocks and boundary strips on Nathan Road.
 bool nathan=abs(world.x-(239.+world.z*.089))<27. && world.z<5. && world.z> -2826.;
 if(nathan&&!kerbstone)xy=vec2(.9954*world.x-.0958*world.z,.0958*world.x+.9954*world.z);
 vec2 flow=texture(noise_tex,world.xz*.036).rg;
 vec3 wear=texture(noise_tex,xy*.361).rgb;
 vec2 grid=xy*vec2(1.733,2.87);
 if(nathan&&!kerbstone)grid=vec2(xy.y/.34,xy.x/.231);
 if(!kerbstone)grid.x+=.5*mod(floor(grid.y),2.);
 if(kerbstone)grid=(abs(world.x)+.326*world.z>1403.)?xy*vec2(.851,.36):world.xz*vec2(.716,.211);
 if(vertical)grid=vec2((world.x+world.z*.383)*.789,world.y*.576);
 vec2 uv0=vertical?grid*.81:xy*.316;
 vec3 stone=texture(cast_stone,uv0).rgb;
 vec3 paver=texture(blocks,xy*.212).rgb;
 float rnd=square(floor(grid));
 vec2 edge=abs(fract(grid)-.5);
 vec2 df=clamp(fwidth(grid)*.56,vec2(.0001),vec2(.47));
 float joint=kerbstone?.004:.011;
 vec2 seams=smoothstep(vec2(.5-joint)-df,vec2(.5-joint)+df,edge);
 float crease=max(seams.x,seams.y);
 vec2 erosion_coords=vertical?vec2(dot(vec2(n.z,-n.x),world.xz),-world.y):xy;
 vec3 abrasion=texture(flecks,erosion_coords*vec2(.763,.717)).rgb;
 float stain=clamp(.26+.361*wear.r+.292*flow.y-.176*abrasion.r,.0,1.);
 float missed=smoothstep(.122,.774,abrasion.b+.17*wear.b-.049);
 vec3 c=kerbstone?stone*.852+vec3(.069,.064,.053):paver*vec3(.796,.741,.719);
 c*=.826+.236*rnd+.108*flow.y;
 c*=.861+.286*wear.y;
 c*=1.-.626*crease;
 c*=.914+.137*abrasion.r;
 if(kerbstone){
  c*=.97+.149*rnd-.294*stain;
  c=mix(c,vec3(.071,.056,.041),missed*.295);
  float film=clamp(.19+.456*abrasion.g+.241*flow.x+.241*wear.y,.0,1.);
  if(vertical){
   float height=smoothstep(.261,.983,UV.y);
   c*=.389+.611*height;
   c=mix(c,vec3(.037,.038,.032),film*film*(1.-height)*.652);
   c*=1.-.172*(1.-smoothstep(.004,.03,abs(UV.y-.385-.047*abrasion.g)));
   c+=vec3(.009,.008,.007)*smoothstep(.84,.96,UV.y);
  }else{
   c=mix(c,vec3(.123,.11,.103),(.146+.196*wear.r)*stain);
  }
 }else{
  c*=1.-missed*.171;
  c=mix(c,c*vec3(.709,.78,.721),smoothstep(.35,.643,flow.y)*stain);
 }
 if(nathan&&!kerbstone){
  float t=pow(rnd,1.1);
  vec3 stones=mix(vec3(.137,.143,.144),vec3(.367,.381,.387),t);
  if(rnd>.944)stones=vec3(.118,.119,.12);
  float running=abs(fract((xy.y-2.7)/8.22)-.5);
  if(running<.016)stones=vec3(.394,.333,.274);
  c=(stones+min(.131,stone.r)*.38)*(.76+.33*flow.y+.16*wear.x+.27*paver.r);
  c*=1.-.311*crease;
  c*=.965+.111*abrasion.r-.258*missed;
 }
 float wet=clamp(.228+.564*night+.287*showers,.0,1.);
 float water=smoothstep(.59-.32*wet,.788-.25*wet,flow.r*.76+wear.g*.24);
 water*=vertical?.143:.771;
 c*=1.-wet*.371-.124*water;
 if(vertical)c*=.841+.159*UV.y;
 float d=length(eye);
 if(!vertical){
  vec2 bump=texture(top_normal,xy*.212).rg*2.-1.;
  vec2 slope=bump*(.317-.216*water)*(kerbstone?.43:1.);
  vec2 roll=sign(fract(grid)-.5)*smoothstep(vec2(.465)-df,vec2(.496)+df,edge);
  slope+=roll*.154*(1.-smoothstep(8.,31.,d));
  n=normalize(n+vec3(slope.x,.0,slope.y));
 }
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
 ALBEDO=clamp(c,vec3(.009),vec3(.86));
 float amber=smoothstep(.534,.987,warmth)*(1.-.728*showers);
 METALLIC=mix(.068,.017,amber);
 ROUGHNESS=clamp(.823-.24*wet-water*.509+.194*crease+.083*(wear.g-.5),.173+amber*.237,.887);
 SPECULAR=(.281+water*.168)*(1.-.273*amber);
 if(has_road&&from_main>.5&&!vertical){
  vec2 distort=n.xz*2.24+vec2(wear.x-.5,wear.g-.5)*.41;
  EMISSION=runoff(world,eye,SCREEN_UV,distort,(.16*wet+water*.649)*(1.-crease*.83),ROUGHNESS,.756);
 }
}
