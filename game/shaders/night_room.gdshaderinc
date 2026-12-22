// Local coordinates in metres. A suite can span multiple glazing bays.
// The incident ray hits the side walls, floor, ceiling or rear wall first.
// A second depth plane occludes the hit with furniture silhouettes.
float room_rect(vec2 p,vec2 half_size,float blur){
 vec2 d=abs(p)-half_size;
 return 1.-smoothstep(-blur,blur,max(d.x,d.y));
}
vec3 room_light(vec2 entry,vec2 extent,vec2 slope,float depth,float layout,float tenant,vec3 tint,bool office,float pixel_m){
 vec3 dir=vec3(slope,1.);
 vec3 box=vec3(extent,depth);
 vec3 src=vec3(entry,.0);
 vec3 end=mix(src,box-src,step(vec3(.0),dir))/max(abs(dir),vec3(.0001));
 float d=min(min(end.x,end.y),end.z);
 vec3 hit=clamp(src+dir*d,vec3(.0),box);
 float blur=clamp(pixel_m*.48,.016,.44);
 float h=hit.y/box.y;
 float side=step(end.x,min(end.y,end.z));
 float x=mix(hit.x,hit.z,side);
 float span=mix(box.x,depth,side);
 float corner=smoothstep(.0,.57,min(x,span-x));
 float bounce=.5+.5*cos(4.4*x+layout*6.28);
 float val=(.086+.26*h+.19*bounce*h)*(.39+.61*corner)*mix(1.,.58,side);
 if(end.y<min(end.x,end.z)){
  vec2 p=(hit.xz-vec2(layout,tenant))*vec2(.451,.403);
  vec2 tile=fract(p)-.5;
  if(slope.y>.0){
   float tube=room_rect(tile,office?vec2(.263,.053):vec2(.11,.088),blur*.46);
   val=.192+1.36*tube+.13*exp2(-12.*dot(tile,tile));
  }else{
   val=.043+.141*exp2(-8.*dot(tile,tile));
   val*=.4+.6*smoothstep(.0,1.12,hit.z);
  }
 }else{
  float door=room_rect(vec2(x-span*(.23+.52*tenant),hit.y-1.07),vec2(.52,1.07),blur);
  val*=1.-.87*door;
  val+=.24*(1.-smoothstep(.03,.08+blur,abs(hit.y-box.y+.25)));
 }
 float front=office?1.01+layout*.74:.82+.44*layout;
 vec2 mid=entry+slope*front;
 float bay=office?mix(1.48,2.12,layout):extent.x;
 float dx=mod(mid.x+.38*layout,bay)-bay*.5;
 float desk=room_rect(vec2(dx,mid.y-.81),vec2(.79,.068),blur);
 float screen=room_rect(vec2(dx+.17,mid.y-1.22),vec2(.31,.215),blur);
 float seat=room_rect(vec2(dx-.31,mid.y-.61),vec2(.247,.58),blur);
 float cupboard=room_rect(mid-vec2(extent.x*(.27+.49*layout),.61),vec2(.66,.61),blur);
 // Meeting rooms, filing walls and staggered workstation groups.
 float bank=fract(tenant*41.2+floor((mid.x+.38*layout)/bay)*.618);
 screen*=step(.28,bank)*step(.22,layout);
 seat*=step(.135,bank);
 float shelves=room_rect(mid-vec2(extent.x-.74,1.02),vec2(.64,1.02),blur);
 float filing=step(.719,layout)*shelves;
 float object_mask=office?max(filing,max(desk,max(screen,seat))):mix(cupboard,shelves,step(.72,layout));
 if(office && layout<.22){
  float board=room_rect(hit.xy-vec2(extent.x*.47,1.68),vec2(1.27,.67),blur);
  val*=1.-.87*board*step(depth-.01,d);
 }
 vec3 light=tint*val*(1.-.913*object_mask*step(front,d));
 if(office){
  light+=vec3(.056,.115,.179)*screen*step(front,d)*bank;
  vec2 post=entry+slope*.32;
  float jamb=room_rect(post-vec2(extent.x-.05,extent.y*.5),vec2(.106,extent.y*.5),blur);
  light*=1.-.86*jamb;
 }
 if(!office){
  vec2 shade=entry+slope*.14;
  float fabric=1.-smoothstep(.0,.08+blur,min(shade.x,extent.x-shade.x)-(.12+.78*layout*layout));
  light=mix(light,tint*(.042+.017*cos(shade.x*22.)),fabric*.92);
  vec2 bulb=mid-vec2(extent.x*(.27+.49*layout),1.55);
  light+=tint*step(.42,tenant)*step(front,d)*1.36*exp2(-16.*dot(bulb,bulb));
  if(layout<.31 && d>front){
   float tv=room_rect(mid-vec2(extent.x*.46,1.34),vec2(.61,.35),blur);
   light=mix(light,vec3(.048,.143,.279)*(.53+.47*tenant),tv);
  }
 }
 return light;
}
