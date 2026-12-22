// Kai Tak apron editions 21 CX, 22 CI, 23 KA. UVs are in aircraft metres.
uniform sampler2D kai_brush : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kai_heritage : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kai_sheet : filter_linear_mipmap_anisotropic, repeat_disable;
float kai_mark(vec2 q,vec4 tile){
 vec2 p=(tile.xy+clamp(q,.0,1.)*tile.zw)/vec2(1536.,1024.);
 return texture(kai_sheet,p).a*step(.0,min(q.x,q.y))*step(max(q.x,q.y),1.);
}
vec3 kai_body(float z,float b,float arc,float side,float len,bool small){
 vec3 red=vec3(.72,.008,.019),navy=vec3(.008,.018,.103),ivory=vec3(.88,.897,.91);
 float h=small?.81:1.;
 float sill=b/h;
 vec3 c=mix(vec3(.54,.582,.61),ivory,smoothstep(-1.44,-1.41,sill));
 float row=edition-21.;
 float window=small?.658:len>69.?.431:.713;
 float h0=b-window;
 float level=arc-window;
 if(row<.5){
  // 1994 scheme. Titles below the windows, entirely between L1/R1 and L2/R2.
  vec3 green=vec3(.003,.088,.102);
  float floor0=-2.24+.27*smoothstep(.66,.94,z/len);
  c=mix(ivory,vec3(.492,.626,.685),smoothstep(floor0-.05,floor0,h0)*(1.-smoothstep(-.43,-.37,h0)));
  float nose=len>69.?5.83:5.03;
  float lip=h0+.085*(1.-smoothstep(.0,3.8,z));
  if(z<nose){
   c=mix(c,green,smoothstep(-1.58,-1.54,lip)*(1.-smoothstep(-.48,-.43,lip)));
   c=mix(c,red,1.-smoothstep(.032,.059,abs(lip+1.58)));
   vec2 q=vec2(.5+(z-nose+.74)/1.39,.5-(lip+1.)/1.15);
   if(min(q.x,q.y)>.0&&max(q.x,q.y)<1.){
    float wing=abs(q.y-.66)-.56*(q.x-.09);
    c=mix(c,ivory,(1.-smoothstep(.01,.04,wing))*smoothstep(-.07,.01,wing+.36*(1.1-q.y)));
   }
  }
  vec2 title=vec2(.5+side*(12.04-z)/(len>69.?8.68:9.57),.5-(level+1.033)/.96);
  float upright=(title.x<.081||abs(title.x-.572)<.029)?1.:.842;
  title.y=(title.y-1.)/upright+1.;
  c=mix(c,green,kai_mark(title,vec4(9.,8.,1518.,144.)));
 }else if(row<1.5){
  float line=h0-.028*max(z-44.,.0);
  c=mix(c,navy,1.-smoothstep(.28,.315,abs(line-.055)));
  c=mix(c,red,1.-smoothstep(.179,.211,abs(line+.422)));
  vec2 q=vec2(.5+side*(18.86-z)/10.83,.5-(level-1.087)/.667);
  c=mix(c,navy,kai_mark(q,vec4(9.,168.,1518.,144.)));
  vec2 cn=vec2(.5+side*(9.74-z)/6.18,.5-(level-1.102)/.94);
  c=mix(c,navy,texture(kai_heritage,vec2(clamp(cn.x,.0,1.),(step(.0,side)+clamp(cn.y,.0,1.))/8.)).a*step(.0,min(cn.x,cn.y))*step(max(cn.x,cn.y),1.));
 }else{
  vec3 wine=vec3(.421,.002,.018);
  c=mix(ivory,vec3(.538,.652,.713),smoothstep(-2.32*h,-2.26*h,h0)*(1.-smoothstep(-.428*h,-.373*h,h0)));
  vec2 en=vec2(.5+side*((small?13.15:19.08)-z)/(small?8.23:10.44),.5-(level-(small?.726:.826))/(small?.586:.649));
  vec2 cn=vec2(.5+side*((small?7.39:11.13)-z)/(small?2.81:4.29),.5-(level-(small?.726:.826))/(small?.66:.716));
  c=mix(c,wine,max(kai_mark(en,vec4(9.,328.,1518.,144.)),kai_mark(cn,vec4(690.,554.,730.,183.))));
  vec2 crest=vec2(.5+side*((small?3.94:4.32)-z)/(small?.978:1.18),.5-(h0+.17)/(small?1.192:1.55));
  c=mix(c,wine,kai_mark(crest,vec4(1375.,851.,133.,151.)));
 }
 if(row<.5||row>1.5){
  float aft=len>69.?57.1:small?(len>40.?34.:27.62):49.04;
  vec2 offset=vec2(side*(aft-z),level-(row<.5?-.85:.9));
  vec2 swire=vec2(.5+offset.x/1.37,.5-offset.y/.344);
  c=mix(c,navy,kai_mark(swire,vec4(698.,799.,688.,174.)));
  vec2 flag=offset+vec2(1.17,.0);
  if(abs(flag.x)<.401&&abs(flag.y)<.25)c=abs(flag.y)>.56*abs(flag.x)?ivory:flag.x>.0?red:navy;
 }
 return c;
}
vec3 kai_fin(vec2 q){
 vec3 red=vec3(.76,.006,.014),navy=vec3(.007,.016,.144),ivory=vec3(.9,.91,.922);
 if(edition>22.5){
  vec4 brush=texture(kai_brush,(vec2(4.)+clamp(q,.0,1.)*vec2(1016.,907.))/vec2(4096.,2048.));
  return mix(vec3(.483,.004,.022),ivory,clamp(brush.r*brush.a,.0,1.));
 }
 vec2 f=(q-vec2(.724,.48))*vec2(3.79,6.67);
 float sweep=q.x-.096-.672*q.y;
 vec3 c=mix(ivory,navy,1.-smoothstep(.0,.019,abs(sweep-.089)-.083*q.y));
 c=mix(c,red,1.-smoothstep(.0,.019,abs(sweep+.061)-.047*q.y));
 if(max(abs(f.x),abs(f.y))>.5)return c;
 vec2 sun=(f-vec2(.25,-.25))*vec2(1.5,1.);
 float d=length(sun);
 vec3 flag=f.x>.0&&f.y<.0?navy:red;
 if(d<.113|| (d>.126&&d<.128+.058*pow(.5+.5*cos(12.*atan(sun.y,sun.x)),2.)))flag=ivory;
 return flag;
}
