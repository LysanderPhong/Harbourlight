// Sheet coordinates follow distance along the fuselage and circumferential arc.
instance uniform float high_lift = 0.;
instance uniform float edition = 0.;
uniform sampler2D festival_ink : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
vec4 ink_at(vec2 q,float row){
 vec2 tc=vec2(clamp(q.x,.001,.999),(row+clamp(q.y,.016,.984))/14.);
 vec4 c=texture(festival_ink,tc,-.56);
 float edge=min(min(q.x,1.-q.x),min(q.y,1.-q.y));
 return vec4(c.rgb,c.a*smoothstep(.0,.012,edge));
}
vec3 stencil(vec3 base,vec2 q,float row){
 vec4 c=ink_at(q,row);
 return mix(base,c.rgb,c.a);
}
float chrome_title(float side,float z,float arc){
 bool front=z<18.849;
 float u=front?(14.24-z)/6.42:(25.86-z)/10.93;
 vec2 q=vec2(.5+side*u,.5-(arc-1.59)/1.17);
 if(min(q.x,q.y)<.0||max(q.x,q.y)>1.)return 0.;
 q.x=front?q.x*.37:.38+.62*q.x;
 return smoothstep(.015,.66,ink_at(q,0.).a);
}
// A view-dependent horizon and environment reflection, with a darker upper clear coat.
vec3 nickel(vec3 sky,float h,float up){
 vec3 tint=edition<1.5?vec3(.61,.76,.98):vec3(1.,.56,.17);
 float horizon=exp(-abs(h-.035)*8.);
 float clouds=exp(-abs(h-.21)*3.6);
 float v=.043+.155*smoothstep(-.12,.18,h)+.12*clouds+.48*horizon;
 v+=.13*smoothstep(.56,.96,up)+.086*smoothstep(.26,.95,-h);
 return tint*(v+sky*.33)+horizon*vec3(.16,.108,.06);
}
vec3 festival(vec3 base, float z,float len,float arc,float rad,float side){
 if(edition<2.5)return base;
 if(edition<3.5){
  bool front=z<18.849;
  float u=front?(12.84-z)/10.22:(23.65-z)/8.;
  vec2 q=vec2(.5+side*u,.5-(arc-(front?-.137:1.529))/(front?1.33:1.54));
  if(!front&&min(q.x,q.y)>.0&&max(q.x,q.y)<1.){
   q.x=front?q.x*.552:.57+.43*q.x;
   base=stencil(base,q,9.);
  }
 }
 if(edition>=10.){
  float first=edition==10.?.488:.402;
  vec2 q=vec2((z/len-first)/(.89-first),.5-arc/(rad*2.43));
  return stencil(base,q,edition);
 }
 float start=edition==3.?.48:.385;
 return stencil(base,vec2((z/len-start)/.485,.5-(arc-.08)/(rad*2.12)),edition-2.);
}
