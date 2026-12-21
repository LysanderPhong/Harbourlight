// China flag construction grid, with the small stars pointing at the large one.
float star5(vec2 p,vec2 tip,float radius){
 float a=atan(p.x*tip.y-p.y*tip.x,dot(p,tip)+.000001);
 a=abs(mod(a+.62831853,1.25663706)-.62831853);
 return length(p)*cos(1.25663706-a)-radius*.309017;
}
vec3 ca_flag(vec3 base,vec2 delta,float aa){
 if(abs(delta.x)>.71||abs(delta.y)>.53)return base;
 float unit=.0375;
 vec2 p=delta/unit+vec2(15.,10.);
 vec2 large=vec2(5.,5.);
 float dist=star5(p-large,vec2(.0,-1.),3.);
 for(int i=0;i<4;i++){
  vec2 c=i==0?vec2(10.,2.):i==1?vec2(12.,4.):i==2?vec2(12.,7.):vec2(10.,9.);
  dist=min(dist,star5(p-c,large-c,1.));
 }
 vec3 ink=mix(vec3(.821,.006,.012),vec3(1.,.81,.004),edge(dist*unit,aa));
 return mix(base,ink,edge(max(abs(delta.x)-15.*unit,abs(delta.y)-10.*unit),aa));
}
