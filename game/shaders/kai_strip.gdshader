shader_type spatial;
uniform bool tarmac=false;
uniform bool apron=false;
uniform bool inside=false;
uniform sampler2D aggregate:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D noise_map:filter_linear_mipmap,repeat_enable;
uniform vec3 base:source_color;
varying vec2 slab;
varying vec2 ground;
void vertex(){slab=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;ground=VERTEX.xz*vec2(3390.,60.);}
void fragment(){
 float y=abs(ground.y);
 float rubber=exp(-.127*(y-5.)*(y-5.))*(.5+.5*cos(y*3.4));
 float zone=smoothstep(610.,1310.,abs(ground.x));
 float joint=1.-smoothstep(.0,.14,abs(mod(ground.x,7.8)-3.9));
 ALBEDO=vec3(.132,.137,.143)*(.95-.32*rubber*zone-.14*joint+.043*sin(ground.y*1.21));
 if(tarmac){
  vec2 p=slab-vec2(2260.,-3450.);
  vec2 m=vec2(dot(p,vec2(.720833,.693109)),dot(p,vec2(-.693109,.720833)));
  vec2 uv=m/(inside?1.51:5.6);
  float seed=fract(sin(dot(floor(uv),vec2(19.54,81.1)))*349.57);
  vec2 edge=min(fract(uv),1.-fract(uv));
  float aa=max(.0008,length(fwidth(uv)));
  float cut=(1.-smoothstep(.0,.004+aa,min(edge.x,edge.y)))*(.004/(.004+aa));
  float shade=.91+.107*seed-.53*cut;
  if(apron){
   bool remote=m.y>-219.;
   float track=remote?abs(mod(m.x+462.,84.)-42.):abs(mod(m.x+294.,70.)-35.);
   float pos=m.y+(remote?207.:358.);
   float zone0=smoothstep(-2.,13.,pos)*(1.-smoothstep(59.,88.,pos));
   float rubber0=exp(-.18*pow(abs(track-5.),2.))*(.78+.19*sin(track*7.3))+.36*exp(-1.9*track*track);
   shade-=.24*rubber0*zone0;
   float d=abs(m.y+219.);
   float lane=1.-smoothstep(4.85,5.,d);
   shade=mix(shade,.447+.035*seed-.085*cos(d*3.76),lane);
   float drift=abs(mod(m.x+42.,84.)-42.);
   shade-=.095*exp(-.21*pow(abs(drift-2.5),2.))*smoothstep(5.,18.,d)*(1.-smoothstep(50.,71.,d));
   if(m.y< -400.)shade=.91+.048*seed-.43*cut;
  }
  ALBEDO=base*shade;
 }
 vec2 turn=mat2(vec2(.674,.739),vec2(-.739,.674))*slab;
 vec3 cast=.47*texture(aggregate,slab*.313).rgb+.53*texture(aggregate,turn*.116).rgb;
 float grit=texture(noise_map,slab*.112).g;
 float weather=texture(noise_map,turn*.0041).r;
 float dust=clamp((cast.g-.34)*.424+(weather-.5)*.099+(grit-.5)*.091,-.25,.34);
 vec2 local=slab-vec2(2260.,-3450.);
 float w=dot(local,vec2(-.693109,.720833));
 float scale=inside?.29:1.;
 if(apron && w< -405. && w> -496.){
  vec2 t=vec2(dot(local,vec2(.720833,.693109)),w)/1.52;
  vec2 joint0=min(fract(t),1.-fract(t));
  float aa=max(.001,length(fwidth(t)));
  float cut=(1.-smoothstep(.0,.003+aa,min(joint0.x,joint0.y)))*.003/(.003+aa);
  ALBEDO=vec3(.365,.383,.398)*(.975-.42*cut+.029*cos(floor(t.y)*1.6));
  scale=.32;
 }
 ALBEDO*=1.+dust*scale;
 ROUGHNESS=clamp(.83+.13*grit,.74,.99);
 SPECULAR=.16;
}
