shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/skyfield.gdshaderinc"

uniform sampler2D detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float night = 0.0;
uniform float warmth = 0.0;
uniform float rough = .72;
uniform float metal = .1;
uniform vec3 tint : source_color = vec3(1.);
varying vec3 world;
varying float upward;

void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 upward=(MODEL_NORMAL_MATRIX*NORMAL).y;
}

float sample_bay(vec2 p){
 vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}

// Anti-aliased expansion joints disappear before the grid becomes subpixel.
float joints(vec2 uv,vec2 pixel,float width){
 vec2 edge=abs(fract(uv-.5)-.5);
 vec2 mask=1.-smoothstep(vec2(width),vec2(width)+pixel,edge);
 return max(mask.x,mask.y)*(1.-smoothstep(.025,.17,max(pixel.x,pixel.y)));
}

void fragment(){
 vec3 base=pow(clamp(COLOR.rgb,vec3(.0001),vec3(1.)),vec3(2.2))*tint;
 vec4 light=skyfield(world,step(.9,warmth));
 vec3 color=base*(.34+1.9*texture(detail,UV).rgb);
 float finish=rough;
 if(upward>.98){
  // Adjacent podiums at different elevations have different survey axes.
  float level=floor(world.y*2.+.1);
  float bearing=sample_bay(vec2(level,17.))*1.57;
  // Match the main depot deck axis to the bays on its surveyed slab.
  bool depot=abs(world.y-26.509)<.01 && abs(world.x-10268.)<285. && abs(world.z)<345.;
  if(depot){ bearing=-.982; }
  vec2 axis=vec2(cos(bearing),sin(bearing));
  vec2 q=vec2(dot(axis,world.xz),dot(vec2(-axis.y,axis.x),world.xz));
  vec2 pixel=max(fwidth(q),vec2(.001));
  float broad=texture(detail,q*.0087).r;
  float fine=texture(detail,q*.045+vec2(.47,.83)).g;
  vec2 bay=q/vec2(34.,21.);
  float variation=sample_bay(floor(bay)+level);
  float drainage=joints(bay,pixel/vec2(34.,21.),.004);
  float panel=joints(q/5.6,pixel/5.6,.0037);
  // Faded waterproof coatings with a lighter inspection strip by the drain.
  float path=abs(fract(bay.y)-.5);
  float strip=(1.-smoothstep(.039,.044+pixel.y/21.,path))*(1.-smoothstep(.3,2.,pixel.y));
  vec3 aggregate=mix(vec3(.135,.163,.167),vec3(.253,.237,.195),variation);
  vec3 deck=mix(base,aggregate,.49+.31*light.w);
  deck*=clamp(.68+broad*.81+fine*.45,.6,1.23);
  deck=mix(deck,vec3(.32,.31,.27),.49*strip);
  deck*=1.-.16*drainage-.065*panel;
  color=mix(color,deck,depot ? .985 : .91);
  finish=clamp(rough+variation*.14-.04*strip,.55,.91);
 }
 color*=1.-(1.-light.x)*.51*(1.-night);
 ALBEDO=clamp(color,vec3(.0001),vec3(1.));
 ROUGHNESS=finish;
 METALLIC=metal;
}
