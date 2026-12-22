// Local coordinates in metres. A suite can span multiple glazing bays.
// The incident ray hits the side walls, floor, ceiling or rear wall first.
// Trace nearby furniture volumes in the same coordinate frame as the room.
float room_rect(vec2 p,vec2 half_size,float blur){
 vec2 d=abs(p)-half_size;
 return 1.-smoothstep(-blur,blur,max(d.x,d.y));
}
// Slab intersection. Keep the closest face and light upward-facing tops
// separately so the desk still reads when looking down from the aircraft.
void furnishing(vec3 eye,vec3 inv,vec3 center,vec3 radius,vec3 color,inout float hit,inout vec3 light){
 vec3 a=(center-eye)*inv;
 vec3 b=abs(inv)*radius;
 vec3 lo=a-b;
 vec3 hi=a+b;
 float t=max(lo.x,max(lo.y,lo.z));
 if(t>.0 && t<hit && t<min(hi.x,min(hi.y,hi.z))){
  hit=t;
  light=color*(t==lo.y?(inv.y<.0?1.58:.24):t==lo.x?.53:.86);
 }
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
   val=.24+1.68*tube+.13*exp2(-12.*dot(tile,tile));
  }else{
   val=.108+.232*exp2(-6.*dot(tile,tile));
   val*=.4+.6*smoothstep(.0,1.12,hit.z);
  }
 }else{
  float door=room_rect(vec2(x-span*(.23+.52*tenant),hit.y-1.07),vec2(.52,1.07),blur);
  // Recessed, partly glazed door onto the lit circulation corridor.
  vec2 door_uv=vec2(x-span*(.23+.52*tenant),hit.y);
  float inset=room_rect(door_uv-vec2(.0,1.55),vec2(.374,.476),blur);
  float stripe=room_rect(door_uv-vec2(.0,2.034),vec2(.417,.043),blur);
  val=mix(val,.026+inset*(.14+.51*tenant)+stripe*.97,door);
  val+=.17*exp2(-5.*abs(hit.y-box.y+.28))*corner;
  val+=.24*(1.-smoothstep(.03,.08+blur,abs(hit.y-box.y+.25)));
 }
 // At oblique angles the return of the window reveal occludes the room.
 vec2 reveal=entry+slope*.115;
 vec2 jamb=min(reveal,extent-reveal);
 float aperture=smoothstep(-blur,.035+blur,min(jamb.x,jamb.y));
 vec3 light=tint*val;
 float nearest=d;
 if(pixel_m<.78 && d>.38){
  vec3 inv=mix(vec3(-1.),vec3(1.),step(vec3(.0),dir))/max(abs(dir),vec3(.0001));
  if(office){
   float pitch=extent.x/max(2.,round(extent.x/1.94));
   for(int j=0;j<2;j++){
    float z=1.18+float(j)*2.41+layout*.23;
    if(z-.6>d)break;
    float column=clamp(floor((entry.x+slope.x*z)/pitch),.0,round(extent.x/pitch)-1.);
    float x0=(column+.5)*pitch;
    float seed=fract(column*.618+tenant*13.2+float(j)*.72);
    float shift=(seed-.5)*.42;
    vec3 desk=tint*mix(vec3(.134,.117,.091),vec3(.31,.32,.29),layout);
    furnishing(src,inv,vec3(x0,.771,z),vec3(pitch*.475,.049,.401),desk,nearest,light);
    furnishing(src,inv,vec3(x0-.49,.38,z),vec3(.065,.38,.307),tint*.064,nearest,light);
    if(seed>.14){
     furnishing(src,inv,vec3(x0+.32,.926,z+.72),vec3(.239,.322,.092),tint*.032,nearest,light);
     furnishing(src,inv,vec3(x0+.32,.542,z+.54),vec3(.245,.047,.262),tint*.059,nearest,light);
    }
    if(layout>.21 && seed>.18){
     furnishing(src,inv,vec3(x0+shift,1.,z-.091),vec3(.041,.18,.046),tint*.06,nearest,light);
     furnishing(src,inv,vec3(x0+shift,1.217,z-.091),vec3(.357,.215,.041),tint*.018,nearest,light);
     if(seed>.54)furnishing(src,inv,vec3(x0+shift,1.217,z-.136),vec3(.327,.189,.008),vec3(.059,.166,.269)*seed,nearest,light);
    }
   }
   furnishing(src,inv,vec3(.14,extent.y*.5,2.55),vec3(.14,extent.y*.5,.22),tint*.15,nearest,light);
   if(layout>.35){
    furnishing(src,inv,vec3(extent.x*.36,.62,2.486),vec3(extent.x*.34,.62,.082),tint*.105,nearest,light);
    furnishing(src,inv,vec3(extent.x*.68,1.839,2.486),vec3(.034,1.839,.057),tint*.038,nearest,light);
   }
  }else{
   float x0=extent.x*(.33+.34*layout);
   furnishing(src,inv,vec3(x0,.453,1.85),vec3(.877,.211,.358),tint*vec3(.142,.094,.073),nearest,light);
   furnishing(src,inv,vec3(x0,.831,2.198),vec3(.895,.327,.112),tint*.141,nearest,light);
   furnishing(src,inv,vec3(extent.x-.38,.463,.851),vec3(.318,.463,.251),tint*.077,nearest,light);
   if(tenant>.42){
    furnishing(src,inv,vec3(extent.x-.38,1.135,.851),vec3(.029,.235,.029),tint*.05,nearest,light);
    furnishing(src,inv,vec3(extent.x-.38,1.431,.851),vec3(.188,.163,.165),vec3(1.69,1.02,.41),nearest,light);
   }else{
    furnishing(src,inv,vec3(.346,.98,2.83),vec3(.286,.98,.34),tint*.079,nearest,light);
    furnishing(src,inv,vec3(x0,1.63,depth-.125),vec3(.66,.349,.037),vec3(.071,.204,.31),nearest,light);
   }
  }
  light=mix(light,tint*val,smoothstep(.39,.78,pixel_m));
 }
 if(!office){
  float width=.067+.318*layout*layout;
  float fabric=1.-smoothstep(width,width+.075+blur,min(reveal.x,extent.x-reveal.x));
  light=mix(light,tint*(.096+.042*cos(reveal.x*22.)),fabric*.79);
 }
 return mix(tint*.022,light,aperture);
}
