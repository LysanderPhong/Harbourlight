// Coated architectural glass. Reflections of the near street are rendered from
// the reflected eye. Beyond that, trace against the city's actual roof heights.
#include "res://shaders/afterglow.gdshaderinc"
uniform sampler2D street0 : filter_linear, repeat_disable;
uniform sampler2D street1 : filter_linear, repeat_disable;
uniform sampler2D relief : filter_nearest, repeat_disable;
uniform sampler2D sky_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D weather : filter_linear_mipmap, repeat_enable;
uniform mat3 shift0=mat3(1.0);
uniform mat3 shift1=mat3(1.0);
vec2 mirror_pixel(vec2 screen,vec2 bend,bool first){
 vec3 ray=vec3(screen.x*2.-1.,1.-screen.y*2.,-1.);
 vec3 old_ray=first?shift0*ray:shift1*ray;
 return clamp(vec2(.5)+old_ray.xy*(.5/old_ray.z)+bend,vec2(.0007),vec2(.9993));
}
uniform vec4 side0=vec4(0.,1.,0.,-3000.);
uniform vec4 side1=vec4(0.,1.,0.,-3000.);
uniform int level=2;
uniform vec2 live_weight=vec2(1.);
uniform float night=0.;
uniform float warmth=.0;
uniform float gain=.7;
uniform float sky_yaw=.38;
uniform float showers=.0;

float hash12(vec2 p){
 vec3 s=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 s+=dot(s,s.yzx+33.33);
 return fract((s.x+s.y)*s.z);
}
float band(float x,float w,float df){return 1.-smoothstep(w-df,w+df,abs(x));}
float cross_section(float t){return abs(fract(t+.5)-.5);}
vec3 mirror_sky(vec3 d,float blur){
 float up=clamp(d.y,.0,.99999);
 vec2 uv=vec2((atan(d.x,d.z)-sky_yaw)/6.2831853+.5,acos(up)/3.1415926);
 vec3 c=textureLod(sky_tex,uv,blur).rgb;
 float haze=exp2(-up*8.);
 float twilight=1.-smoothstep(.03,.29,abs(night-.761));
 vec3 dusk=mix(c*vec3(.36,.71,1.26)+vec3(.008,.013,.028),c*vec3(.84,.83,.94),haze*.83);
 if(abs(night-.761)<.025)dusk=blue_panorama(c,up,pow(clamp(cos((uv.x-.6)*6.283185)*.5+.5,.0,1.),2.732));
 c=mix(c,dusk,twilight);
 c=mix(c,vec3(.53,.69,.87)*dot(c,vec3(.23,.68,.09)),showers*.71);
 return c*gain*(1.-.28*showers);
}
vec3 skyline(vec3 p,vec3 n,vec3 ray,float distance_from_eye,float seed){
 float blur=clamp(log2(1.+distance_from_eye*.022),.44,5.);
 vec3 sky=mirror_sky(ray,blur);
 vec3 terra=mix(vec3(.148,.149,.136),vec3(.014,.022,.036),night);
 float y=ray.y;
 vec3 distant=vec3(0.);
 float far_blend=smoothstep(1180.,1630.,distance_from_eye);
 if(far_blend>.0||level==0){
  float strip=textureLod(weather,vec2(atan(ray.x,ray.z)*.17,p.y*.001),2.).r;
  distant=mix(terra,sky,smoothstep(-.18,.23,y+.00172*p.y+(strip-.49)*.345));
  if(far_blend>=1.||level==0)return distant;
 }
 float range=3.8;
 vec3 start=p+n*3.75;
 vec4 span=vec4(0.);
 vec3 at=start;
 float hit=.0;
 for(int i=0;i<23;i++){
  at=start+ray*range;
  ivec2 tile=ivec2(floor((at.xz+vec2(6912.,4864.))/3.75));
  if(tile.x<0||tile.y<0||tile.x>=4096||tile.y>=2304||at.y>565.||range>720.){break;}
  span=texelFetch(relief,tile,0);
  float top=span.r*span.r*560.;
  if(at.y<span.a*span.a*600.+.02){hit=2.;break;}
  if(span.r>.0&&at.y<top){hit=1.;break;}
  range+=max(max(3.4,range*.082),span.g*184.);
 }
 vec3 col=mix(terra,sky,smoothstep(-.073,.01,y+.00048*p.y));
 if(hit==1.){
  float k=span.b;
  float x=(at.x*.77+at.z*(k>.56?.78:-.72))*.477;
  float v=at.y*.277+k;
  vec2 pane=fract(vec2(x,v));
  float light=hash12(vec2(floor(x*.32),floor(v))+floor(k*51.));
  float tint=hash12(vec2(floor(x),floor(v))+vec2(21.));
  vec3 opposite=(sky*.27*mix(.67,1.26,k)+terra*.62)*(.8+tint*.26);
  float beam=step(.749,light)*(.12+.43*tint);
  vec3 warm=mix(vec3(1.,.51,.23),vec3(.63,.84,1.),smoothstep(.4,.91,light*k));
  float lattice=smoothstep(.018,.13,pane.x)*smoothstep(.092,.32,pane.y);
  vec3 pane_light=warm*beam*lattice*(.06+.94*night);
  col=opposite+pane_light;
  col*=mix(.926,1.072,lattice);
  if(at.y<6.1)col+=vec3(1.,.66,.36)*(.09+.17*k)*lattice*(.21+.79*night);
  col=mix(col,sky*.58,smoothstep(132.,745.,range)*.68);
 }else if(hit>1.5){
  vec2 tile=textureLod(weather,at.xz*.094,blur).rg;
  col=terra*(.68+tile.x*.53)+sky*(.026+.09*tile.y);
 }
 return mix(col,distant,far_blend);
}
bool on_plane(vec4 plane,vec3 p,vec3 n){
 return abs(dot(n,plane.xyz))>.99933&&abs(dot(p,plane.xyz)-plane.w)<.363;
}
float plate_fade(vec2 pixel,float dist){
 vec2 guard=min(pixel,1.-pixel);
 return smoothstep(.0006,.011,min(guard.x,guard.y))*(1.-smoothstep(78.,121.,dist));
}
float local_share(vec3 world,vec3 norm){
 if(level<=0)return .0;
 if(on_plane(side0,world,norm))return live_weight.x;
 if(on_plane(side1,world,norm))return live_weight.y;
 return .0;
}
// A single optical footprint on the reflected framebuffer. Four bilinear
// taps at native quality tame contrast from subpixel floors and metal fins.
vec3 cover_plate(sampler2D roll,vec2 q){
 vec3 image=textureLod(roll,q,0.).rgb;
 if(level>=2){
  vec2 off=.479/vec2(textureSize(roll,0));
  vec3 ring=textureLod(roll,q+off,0.).rgb+textureLod(roll,q-off,0.).rgb+
   textureLod(roll,q+off*vec2(-1.,1.),0.).rgb+textureLod(roll,q-off*vec2(-1.,1.),0.).rgb;
  image=.42*image+.145*ring;
 }
 // Decode sRGB display-referred reflection consistently across all planar mirrors.
 image=pow(max(image,vec3(0.)),vec3(2.2));
 return image;
}
vec3 reflected_street(vec3 world,vec3 norm,vec3 view,float dist,vec2 screen,vec2 bend,float rn){
 bool first=level>=1&&on_plane(side0,world,norm);
 bool second=level>=1&&on_plane(side1,world,norm);
 vec3 local=vec3(.0);
 float weight=.0;
 if(first||second){
  vec2 s=mirror_pixel(screen,bend,first);
  local=first?cover_plate(street0,s):cover_plate(street1,s);
  weight=(first?live_weight.x:live_weight.y)*plate_fade(s,dist);
  if(weight>.99991)return local;
 }
 vec3 tangent=vec3(norm.z,0.,-norm.x);
 vec3 ray=reflect(-view,normalize(norm+bend.x*tangent+vec3(.0,bend.y,.0)));
 return mix(skyline(world,norm,ray,dist,rn),local,weight);
}
vec2 pane_warp(vec2 uv,vec2 tile,float spread,float m,float g){
 vec2 t=tile-.5;
 vec2 pressure=1.-smoothstep(vec2(.0),vec2(.19),.5-abs(t));
 // Differential bowing is extremely slight at the centre, strongest by the gasket.
 vec2 slope=t*(.00227+pressure*.0051)*(m-.395);
 vec2 ripple=textureLod(weather,uv*vec2(.087,.031),1.57).rg-.5;
 return (slope+vec2(m-.5,g-.5)*.00134+ripple*.00234)*spread;
}
