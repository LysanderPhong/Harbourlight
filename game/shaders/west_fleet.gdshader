shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D ca_titles:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D airchina:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D tails:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D pacific:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D sky_tex:source_color,filter_linear_mipmap,repeat_enable;
uniform float sky_yaw=.26;
uniform float gain=.83;
uniform float night=.22;
uniform float warmth=1.;
uniform float showers=0.;
#include "res://shaders/gold.gdshaderinc"
uniform sampler2D operating_logos:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D fleet_fins:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D EK_arabic:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D EK_calligraphy:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D emblems:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D alliance:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D mahan:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D ocean:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D heritage:filter_linear_mipmap_anisotropic,repeat_disable;
instance uniform float gear=1.;
instance uniform float docking=0.;
instance uniform float aloft=0.;
instance uniform float high_lift=0.;
instance uniform float power=0.;
varying flat float inside_eye;
instance uniform float scheme_id=0.;
instance uniform float open_glass=0.;
instance uniform float presence=1.;
instance uniform float carrier=0.;
instance uniform float registration=0.;
uniform sampler2D kai_jumbo:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D kai_sheet:filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 body;
varying vec3 wn;
varying flat vec3 axis;
varying flat int tag;
#include "res://shaders/gear_linkage.gdshaderinc"
void vertex(){
 body=VERTEX;
 tag=int(UV2.x+.5);
 inside_eye=0.;
 if(docking>.5){
  vec3 eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
  float liner=scheme_id<3.5?2.89:scheme_id<7.5?2.47:scheme_id<10.5?3.02:2.57;
  inside_eye=float(abs(eye.x)<liner && eye.y>3.8 && eye.y<10.85 && eye.z>4.);
 }
 if(tag==12 || tag==13 || (scheme_id>10.5 && tag>=14)){
  int family=scheme_id<3.5?6:scheme_id<7.5?7:scheme_id<10.5?8:3;
  fold_gear(VERTEX,NORMAL,family,gear);
 }
 // Apply the same wing displacement to the flap fairing and its metal spine.
 // Engine, pylon and fan share a single rigid mount at each span station.
 float span=abs(body.x);
 int livery=int(scheme_id+.5);
 bool b744=livery<=3;
 bool a343=livery>=4 && livery<=7;
 bool a388=livery>=8 && livery<=10;
 surfaces(VERTEX,NORMAL,UV,tag,b744?6:a343?7:a388?8:3);
 bool outer=span>(b744?16.2:a343?14.2:20.3);
 float mount=b744?(outer?21.:11.68):a343?(outer?19.27:9.37):a388?(outer?25.7:14.8):9.91;
 float axis_y=b744?(outer?3.47:2.84):a343?(outer?3.61:2.47):a388?(outer?4.13:3.06):2.683;
 float split=b744?28.+.59*span:a343?26.+.47*span:a388?29.+.40*span:30.8;
 bool track=(tag==2 || tag==5) && span>5.6 && body.z>split;
 bool engine=!track && span>5.6 && (tag==2 || tag==5 || tag==7 || (tag>=9 && tag<=11));
 if(tag==10 || tag==11){
  vec2 origin=vec2(sign(body.x)*mount,axis_y);
  float a=drive.x>.0?drive.x:TIME*36.*power;
  VERTEX.xy=origin+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xy-origin);
 }
 if(tag==3 || tag==8 || track || engine){
  float weight=smoothstep(6.,a388?40.:33.,engine?mount:span);
  VERTEX.y+=(aloft+drive.z+sign(body.x)*drive.w*.034)*weight*weight*1.81+(engine?drive.y:0.);
  float flap=high_lift*(1.-smoothstep(19.,29.,span));
  float arm=tag==3?max(.0,UV.x-.73)*5.2:track?.89:.0;
  VERTEX.y-=arm*sin(.416*flap);
  VERTEX.z+=arm*.193*flap;
 }
 axis=MODEL_NORMAL_MATRIX[0];
 wn=MODEL_NORMAL_MATRIX*NORMAL;
}
float edge(float n,float aa){return 1.-smoothstep(-aa,aa,n);}
float band(float n,float w,float aa){return edge(abs(n)-w,aa);}
#include "res://shaders/ca_flag.gdshaderinc"
float box_d(vec2 p,vec2 size,float r){
 vec2 q=abs(p)-size+r;
 return length(max(q,vec2(0)))+min(.0,max(q.x,q.y))-r;
}
float inside(vec2 q){return step(0.,min(q.x,q.y))*step(max(q.x,q.y),1.);}
vec2 label(vec2 pt,vec2 span){return .5+vec2(1.,-1.)*pt/span;}
float ink(int k,vec2 q){
 return inside(q)*texture(heritage,vec2(clamp(q.x,.002,.998),(float(k)+clamp(q.y,.004,.996))/8.)).a;
}
float logo(int k,vec2 q){
 vec2 cell=vec2(ivec2(k%8,k/8));
 return inside(q)*texture(operating_logos,(cell+clamp(q,.009,.991))/8.).a;
}
float stamp(vec2 q,vec4 bounds){
 return inside(q)*texture(pacific,(bounds.xy+clamp(q,.0,1.)*bounds.zw)/2048.).a;
}
float persian(vec2 q,int part){
 vec4 bounds=part==0?vec4(188.,125.,1647.,1000.):part==1?vec4(1194.,862.,2453.,287.):vec4(1550.,145.,2110.,655.);
 vec2 a=bounds.xy+clamp(q,0.,1.)*bounds.zw;
 bool script=a.x>1540. && a.y>380. || a.x>1860.;
 float show=part==0?float(!script && (a.x<1195. || a.y<862.)):part==1?1.:float(script);
 return inside(q)*show*texture(mahan,a/vec2(3858.,1314.)).a;
}
vec3 oasis(vec2 p,bool race){
 // Two triangular facets per cell, with alternating diagonals.
 p.x+=.18*p.y;
 vec2 cell=floor(p);
 vec2 uv=fract(p);
 float triangle=step(uv.y,mod(cell.y+cell.x,2.)>.5?uv.x:1.-uv.x);
 float s=fract(52.982*fract(dot(cell,vec2(.06711,.00584))+.271*triangle));
 if(race)return s<.16?vec3(.061,.068,.104):s<.36?vec3(.99,.957,.871):s<.50?vec3(.404,.457,.509):s<.74?vec3(.957,.169,.044):vec3(.883,.353,.156);
 return s<.16?vec3(.253,.132,.069):s<.30?vec3(.928,.479,.089):s<.47?vec3(.721,.483,.257):s<.66?vec3(.935,.805,.567):vec3(.967,.898,.759);
}
void fragment(){
 if(presence<.001)discard;
 int id=int(scheme_id+.5);
 bool jumbo=id<=3;
 bool classic=id>=4 && id<=7;
 bool superjet=id>=8 && id<=10;
 float full=jumbo?70.67:classic?63.66:superjet?72.73:62.81;
 float x=abs(body.x);float z=body.z;float y=body.y;
 if(open_glass>.5 && id!=11 && tag==15)discard;
 if(gear<.015 && (tag==12 || tag==13 || (id==11 && tag>=14)))discard;
 if(tag==1 && docking>.5){
  float entry=jumbo?9.47:classic?5.87:superjet?6.4:6.311;
  // L1 sill = Cabin.LEVEL - .31. Keep the opening inside the jambs
  // and header so that a low eye on the upper steps cannot see the void.
  float sill=jumbo?4.68:classic?4.85:superjet?5.03:4.771;
  if(docking>1.5 || inside_eye>.5 || (body.x<0. && abs(z-entry)<.739 && y>sill-.03 && y<sill+2.043))discard;
 }
 float side=-sign(body.x);
 float t=z/full;
 float aa=clamp(.34*length(fwidth(body)),.002,.15);
 float center=jumbo?5.55:classic?5.042+z*.0054:superjet?6.505:5.081;
 float h=y-center;
 float rad=jumbo?3.25:classic?2.82:superjet?3.57:2.97;
 float arc=rad*atan(h,max(x,.001));
 vec3 white=vec3(.872,.892,.909);
 vec3 navy=vec3(.004,.018,.081);
 vec3 black=vec3(.012,.017,.025);
 vec3 red=vec3(.77,.007,.012);
 vec3 papaya=vec3(1.,.188,.008);
 vec3 col=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 float glass=.0;
 float metal=.10;
 float rough=.29;
 if(tag==1){
  col=white;
  float base=jumbo?.13:classic?.815:superjet?-.406:.72;
  float b=h-base;
  float dw=jumbo?min(min(abs(z-9.47),abs(z-18.87)),min(abs(z-30.7),min(abs(z-41.06),abs(z-55.27)))):classic?min(min(abs(z-5.87),abs(z-17.71)),min(abs(z-36.13),abs(z-51.31))):superjet?min(min(abs(z-6.4),abs(z-16.71)),min(abs(z-30.72),min(abs(z-45.34),abs(z-53.94)))):min(min(abs(z-6.31),abs(z-18.31)),min(abs(z-37.17),abs(z-49.58)));
  float doors=box_d(vec2(dw,b+.084),vec2(.57,1.014),.113);
  float pitch=jumbo?.516:classic?.533:superjet?.634:.629;
  float win=box_d(vec2(mod(z,pitch)-pitch*.5,b),vec2(.139,.207),.132);
  win=max(win,max(dw<.84?1.:-1.,max((jumbo?1.45:6.88)-z,z-(jumbo?54.44:classic?50.4:superjet?52.88:48.78))));
  if(jumbo||superjet){
   float top=h-(jumbo?2.78:2.38);
   float margin=jumbo?abs(z-15.28):min(abs(z-21.37),min(abs(z-40.82),abs(z-49.64)));
   float port=box_d(vec2(mod(z,jumbo?.58:.628)-(jumbo?.29:.314),top),vec2(.137,.204),.128);
   win=min(win,max(port,max(margin<.82?1.:-1.,max((jumbo?9.45:12.74)-z,z-(jumbo?23.84:49.01)))));
   doors=min(doors,box_d(vec2(margin,top+.04),vec2(.446,.919),.094));
  }
  float hood=jumbo?8.54:classic?5.87:superjet?7.11:5.93;
  float rear=jumbo?6.31:classic?3.32:superjet?3.79:3.58;
  float dy=y-hood;
  float dz=z-rear;
  float bezel=jumbo?.277:classic?.294:superjet?.355:.364;
  float edge_y=dy-.057*clamp(-dz-.29,.0,1.);
  float edge_z=dz+.155*dy;
  float wind=box_d(vec2(edge_z+1.327,edge_y),vec2(1.335,bezel),.083);
  float post1=jumbo?.473:classic?.599:.61;
  float post2=jumbo?1.14:classic?1.247:1.297;
  float frame=min(x,min(abs(dz+post1-.027*dy),abs(dz+post2-.79*dy)));
  if(id==11 && open_glass>.5){
   float a=abs(UV.x);
   float sill=5.6+.083*cos(a*3.19)+.104*smoothstep(.77,.991,a);
   float top=sill+.78+.073*sin(a*3.38)-.047*a;
   float limit=3.477+.124*(top-y-.215);
   wind=max(box_d(vec2(z-limit+1.34,y-(sill+top)*.5),vec2(1.34,(top-sill)*.5),.174),(a-1.146)*1.57);
   frame=min(x,abs((a-.606)*1.878-.071*(y-sill)));
  }
  float split=max(wind,.044-frame);
  if(open_glass>.5 && split<-.007)discard;
  if(jumbo && carrier>89.){
   bool landor=carrier<91.5;
   // Keep the baseline between both decks. Mirror station offsets,
   // never the lettering, on the opposite side of the aircraft.
   if(landor){
    col=mix(navy,vec3(.813,.818,.76),smoothstep(-.40,-.36,h));
    float speedwing=band(max(h+.75,-2.57),.108,aa)*smoothstep(10.9,17.,z)*(1.-smoothstep(48.,59.,z));
    float cut=z-12.4+1.22*(h+.64);
    float slash=band(cut,.74,aa)*step(-2.72,h)*step(h,-.62);
    col=mix(col,red,max(speedwing,slash));
   }else{
    col=mix(vec3(.50,.53,.55),white,smoothstep(-.96,-.88,h));
    col=mix(col,navy,band(h+.54,.31,aa));
    col=mix(col,vec3(.67,.026,.016),band(h-.015,.249,aa));
    col=mix(col,vec3(.982,.25,.013),band(h-.46,.20,aa));
   }
   vec2 pt=vec2(side*(z-(landor?18.3:21.65)),h-(landor?1.69:1.58));
   vec2 q=label(pt,landor?vec2(13.45,1.39):vec2(10.06,1.37));
   vec2 source=landor?vec2(7.,3.)+clamp(q,.0,1.)*vec2(1414.,108.):vec2(3.,146.)+clamp(q,.0,1.)*vec2(1370.,127.);
   col=mix(col,navy,inside(q)*texture(kai_jumbo,source/vec2(1536.,768.)).a);
  }else if(id==1){
   float l=h-.09-.68*smoothstep(.73,.96,t);
   col=mix(col,navy,max(band(l,.253,aa),band(abs(l)-.481,.072,aa)));
   col=ca_flag(col,vec2(side*(z-13.54),1.48-h),aa);
   vec2 cn=label(vec2(side*(z-30.14),h-1.537),vec2(10.94,1.224));
   vec2 en=label(vec2(side*(z-19.09),h-1.461),vec2(5.05,.871));
   float symbol=texture(ca_titles,(vec2(193.,181.)+clamp(cn,0.,1.)*vec2(400.,73.))/vec2(600.,338.)).a*inside(cn);
   col=mix(col,black,ink(5,label(vec2(side*(z-51.87),h-1.11),vec2(3.51,.58))));
   col=mix(col,black,max(min(1.,symbol*1.36),inside(en)*texture(airchina,clamp(en,.0,1.)).a));
  }else if(id==2||id==3){
   if(id==2){
    float wash=1.-smoothstep(11.,27.,z);
    float line=h-.878+1.32*smoothstep(.0,18.,z);
    col=mix(col,mix(vec3(.141,.197,.465),vec3(.451,.506,.808),smoothstep(-1.3,.45,h)),edge(line,aa)*wash);
    col=mix(col,vec3(.009,.025,.151),edge(line+1.635,aa)*wash);
    col=mix(col,vec3(.339,.366,.572),edge(h+1.97-1.518*smoothstep(.68,.96,t),aa)*(1.-wash));
    vec2 q=label(vec2(side*(z-18.96)-side*7.19,h-1.46),vec2(.609,1.16));
    vec4 seal=texture(emblems,(vec2(7.)+clamp(q,0.,1.)*vec2(98.,192.))/vec2(2048.,1024.));
    col=mix(col,seal.rgb,inside(q)*seal.a);
   }else{
    float l=h-.54*smoothstep(.71,.94,t);
    col=mix(col,navy,band(l-.247,.217,aa));
    col=mix(col,red,band(l+.244,.219,aa));
    vec2 stencil=label(vec2(side*(z-57.65),l-.241),vec2(3.12,.244));
    col=mix(col,white,inside(stencil)*texture(kai_sheet,(vec2(1008.,481.)+clamp(stencil,.0,1.)*vec2(408.,72.))/vec2(1536.,1024.)).a);
    col=mix(col,navy,ink(side>.0?0:1,label(vec2(side*(z-11.93),h-1.553),vec2(8.28,1.24))));
   }
   // Both titles read left-to-right. The newer cut has raised C/A capitals.
   vec2 mark=label(vec2(side*(z-(id==3?23.47:18.96)),h-(id==3?1.492:1.48)),vec2(id==3?12.04:13.13,id==3?.711:1.2));
   if(id==2){
    mark.x-=.004*(mark.y-.5);
    if((mark.x>.084 && mark.x<.429)||mark.x>.541)mark.y=(mark.y-.192)/.808;
    col=mix(col,black,ink(7,label(vec2(side*(z-51.72),h-1.06),vec2(3.06,.501))));
   }
   col=mix(col,vec3(.007,.011,.123),id==3?inside(mark)*texture(kai_sheet,(vec2(9.,168.)+clamp(mark,.0,1.)*vec2(1518.,144.))/vec2(1536.,1024.)).a:inside(mark)*texture(kai_sheet,(vec2(7.,863.)+clamp(mark,.0,1.)*vec2(646.,132.))/vec2(1536.,1024.)).a);
  }else if(id==4){
   col=mix(col,navy,logo(33,label(vec2(side*(z-12.12)-.15*(h-1.66),h-1.66),vec2(9.11,1.43))));
  }else if(id==5){
   vec2 word=label(vec2(side*(z-22.98),h-1.26),vec2(31.56,2.39));
   col=mix(col,black,inside(word)*texture(alliance,vec2(.814*clamp(word.x,0.,1.),.35+.401*clamp(word.y,0.,1.))).a);
   col=mix(col,navy,logo(33,label(vec2(side*(z-41.17),h-.62),vec2(3.24,.55))));
  }else if(id==6){
   // Original alpine scheme. Keep the window belt and the Swiss cross clear.
   float crest=-1.32+.031*(z-20.)+1.67*max(0.,1.-abs(z-44.2)*.177)+.85*max(0.,1.-abs(z-37.)*.35);
   crest+=.15*abs(mod(z*1.3,2.)-1.)+.31*abs(mod(z*.55,2.)-1.);
   float reveal=smoothstep(18.,41.,z)*(1.-smoothstep(51.,59.,z));
   col=mix(col,vec3(.566,.661,.745),edge(h-crest,aa)*reveal);
   col=mix(col,vec3(.257,.343,.422),edge(h-crest+.21+abs(fract(z*.19)-.43),aa)*reveal);
   col=mix(col,vec3(.36,.003,.013),edge(h+1.63-.044*(z-28.)-2.31*smoothstep(45.,58.,z),aa));
   float curve=h+2.16-.046*(z-28.)-2.29*smoothstep(42.,57.,z);
   col=mix(col,red,edge(curve,aa));
   col=mix(col,vec3(.83,.55,.26),band(curve-.57,.04,aa));
   // Only the shared cap-height of the older check-in mark belongs on this airframe.
   vec2 swiss=label(vec2(side*(z-11.796),h-.801),vec2(10.34,2.163));
   col=mix(col,red,inside(swiss)*logo(35,vec2(swiss.x,.246+.754*swiss.y)));

  }else if(id==7){
   col=mix(col,black,persian(label(vec2(side*(z-12.25),h-1.583),vec2(9.16,1.21)),1));
   col=mix(col,black,persian(label(vec2(side*(z-45.18),h-1.56),vec2(4.98,1.08)),2));
   if(abs(z-4.5)<.48 && abs(h-1.1)<.31)col=h>1.2?vec3(.003,.39,.16):h<1.?red:white;
  }else if(id==8){
   // Continue the leading red stripe down over the rear pressure bulkhead.
   float high=clamp((h+1.64)/5.76,.0,1.);
   float lead=46.06+7.12*high;
   float rear0=lead+4.84*high*(2.-high);
   col=mix(col,vec3(.589,.006,.014),edge(max(lead-z,z-rear0),aa)*step(-1.64,h));
   vec3 gold=mix(vec3(.258,.105,.021),vec3(.767,.468,.169),smoothstep(-1.5,2.6,h));
   col=mix(col,gold,logo(18,label(vec2(side*(z-20.654),h-.311),vec2(19.326,3.856))));
   vec2 ar=label(vec2(side*(z-34.02),h-.814),vec2(6.27,1.502));
   col=mix(col,gold,inside(ar)*texture(EK_arabic,clamp(ar,.0,1.)).a);
   col=mix(col,red,edge(h+2.94,aa));
  }else if(id==9){
   vec2 skin=vec2(z/64.,(10.91-y)/9.);
   col=texture(ocean,clamp(skin,.0,1.)).rgb;
   col=mix(col,navy,stamp(label(vec2(side*(z-52.37),h-3.94),vec2(2.79,.89)),vec4(525.,1597.,959.,302.)));
   col=mix(col,navy,ink(6,label(vec2(side*(z-10.41),h+1.61),vec2(3.17,.29))));
  }else{
   bool race=id==11;
   vec3 gold=vec3(.549,.295,.073);
   if(race)col=mix(papaya,black,smoothstep(.739,.742,t-.021*h+.013*h*h));
   else col=mix(col,oasis(vec2((z-65.05)*.392-.18*(y-16.68),(y-16.68)*.391),false),smoothstep(.766,.783,t-.016*h));
   float anchor=race?1.79:1.04;
   col=mix(col,race?black:gold,logo(20,label(vec2(side*(z-(race?16.78:20.94)),arc-anchor),vec2(race?10.91:12.52,1.61))));
   if(!race)col=mix(col,gold,ink(6,label(vec2(side*(z-49.1),h-1.02),vec2(5.1,.42))));
   if(race)col=mix(col,black,ink(4,label(vec2(side*(z-27.73),arc-1.71),vec2(5.32,.841))));
  }
  float dome=jumbo?1.17:classic?1.307:1.55;
  col*=1.-.32*band(z-dome+.197*(h+.73),.013,aa);
  if(abs(y-hood)<1.5 && z<rear+.52){
   float seam=box_d(vec2(dz+.47,dy+.055),vec2(.886,bezel+.209),.177);
   col*=1.-.17*band(seam,.012,aa);
   col*=1.-.44*band(dz+1.16+.57*dy,.021,aa)*band(dy+.52,.109,aa);
   float probe=box_d(vec2(dz+.67,dy+.891),vec2(.133,.047),.036);
   col*=1.-.56*edge(probe,aa);
  }
  col*=1.-.031*band(mod(z+.08,pitch)-pitch*.5,.008,aa);
  col*=1.-.55*band(doors,.021,aa)-.16*band(doors+.045,.012,aa);
  col=mix(col,vec3(.19,.21,.22),edge(box_d(vec2(dw,b+.19),vec2(.12,.034),.03),aa));
  col=mix(col,vec3(.34,.37,.41),edge(min(win-.038,wind-.044),aa));
  col=mix(col,black,edge(wind-.045,aa));
  float windshield=edge(wind,aa)*smoothstep(.042,.082,frame);
  glass=max(edge(win,aa),windshield);
  float shade=.74+.23*cos(floor(z/pitch)*4.713+floor(y*.5));
  EMISSION=vec3(1.,.754,.485)*edge(win,aa)*shade*((.36+.64*night)*1.19)+windshield*vec3(.058,.086,.104);
  col=mix(col,mix(vec3(.005,.009,.016),vec3(.041,.087,.134),smoothstep(-.38,.36,dy)),glass);
  if(abs(b)<.31 && fract(sin(floor(z/pitch)*24.67)*354.4)>.69)col=mix(col,vec3(.15,.176,.205),glass*smoothstep(.015,.074,b));
  if(wind<.0){
   float gleam=smoothstep(-.15,.42,dy);
   col=mix(col,vec3(.108,.211,.263),glass*gleam*.53);

  }
 }else if(tag==6){
  vec3 fin_axis=normalize(mat3(VIEW_MATRIX)*axis);
  NORMAL=normalize(mix(NORMAL,fin_axis*(body.x<0.?-1.:1.),.75));
  float v=UV.y;
  col=white;
  float z0=jumbo?64.47:classic?58.77:superjet?65.05:55.72;
  float y0=jumbo?13.73:classic?12.03:superjet?16.68:11.6;
  vec2 p=vec2(z-z0,y-y0);
  if(jumbo && carrier>89.){
   if(carrier<91.5){
    col=vec3(.818,.813,.742);
    float slash=p.y+.604*(p.x-1.02);
    if(p.y>.05 || (p.y<-.54 && slash>-.23))col=navy;
    if(p.y<-.54)col=mix(col,red,band(slash+1.19,.51,aa));
    vec2 q=label(vec2(side*(p.x-2.06),p.y-2.76),vec2(2.99,3.06));
    col=mix(col,white,inside(q)*texture(kai_jumbo,(vec2(41.,310.)+clamp(q,.0,1.)*vec2(398.,405.))/vec2(1536.,768.)).a);
   }else{
    col=white;
    // Split tulip, leaning into the leading edge of the swept fin.
    vec2 u=vec2((p.x-.57*p.y-.31)*1.06,p.y-1.15);
    float d=length(vec2(abs(u.x)-.04,min(.0,u.y+.23)));
    float edge0=abs(u.x);
    vec3 ink=u.x>.0?vec3(.018,.061,.19):vec3(.703,.022,.019);
    if(u.y<2.45 && edge0>.068 && d<2.0 && (d>1.13 || d<.984))col=ink;
   }
  }else if(id==1){
   vec2 q=label(vec2(-p.x,p.y),vec2(13.88,12.23));
   q+=vec2(-.11,.125);
   vec4 badge=texture(tails,(vec2(3076.,4.)+clamp(q,.0,1.)*vec2(1016.,914.))/vec2(4096.,2048.));
   col=mix(col,badge.rgb,inside(q)*badge.a*step(.15,badge.r-badge.g));
  }else if(id==2){
   vec2 q=label(p+vec2(.34,.58),vec2(6.91,6.78));
   col=mix(white,vec3(.474,.435,.699),smoothstep(.06,.898,v));
   vec4 plum=texture(pacific,(vec2(2.)+clamp(q,.0,1.)*504.)/2048.);
   col=mix(col,plum.rgb,inside(q)*plum.a);
  }else if(id==3){
   float rise=max(y-9.11,0.);
   float taper=clamp(1.-rise/10.44,.0,1.);
   float centerline=69.71-.634*(19.41-y);
   float sweep=z-centerline;
   float horizontal=y-9.39-.035*(z-53.);
   float d=max(sweep,-horizontal);
   float k=3.05;
   d+=pow(max(k-abs(sweep+horizontal),.0),2.)/(4.*k);
   col=mix(col,navy,band(d,.058+taper*(.149+.666*smoothstep(53.,62.71,z)),aa));
   col=mix(col,red,band(z-(69.81-.451*(19.41-y)),.067+.52*taper,aa));
   col=mix(col,black,ink(3,label(vec2(side*(z-62.66),y-12.48),vec2(1.28,.388))));
   vec2 flag=vec2(side*(z-62.66)/1.63,(y-13.37)/1.087);
   if(max(abs(flag.x),abs(flag.y))<.5){
    col=red;
    if(flag.x<0. && flag.y>0.){
     col=vec3(.006,.012,.197);
     vec2 r=(flag-vec2(-.25,.25))*vec2(1.5,1.);
     float star=.143+.071*cos(12.*atan(r.y,r.x));
     float disc=length(r);
     if(disc<.101||(disc>.125 && disc<star))col=white;
    }
   }
  }else if(id==4){
   col=vec3(.004,.019,.118);
   p-=vec2(.04,.59);
   vec2 q=label(p,vec2(4.2,4.2));
   col=mix(col,vec3(1.,.522,.0),edge(length(p)-1.899,aa));
   col=mix(col,navy,inside(q)*texture(fleet_fins,(vec2(1.,4.)+clamp(q,.025,.975))/8.).a);
   col=mix(col,navy,band(length(p)-1.68,.066,aa));
  }else if(id==5){
   col=black;
   vec2 q=label(p+vec2(.12,.33),vec2(4.43,4.24));
   vec4 star=texture(alliance,vec2(.828+.172*clamp(q.x,.0,1.),clamp(q.y,.0,1.)));
   col=mix(col,min(star.rgb*1.67,vec3(1.)),star.a*inside(q));
  }else if(id==6){
   col=mix(vec3(.36,.003,.009),red,smoothstep(-2.64,2.43,p.y-p.x*.53));
   if(y>15.89||y<8.39)col=white;
   if(y>8.39 && y<10.94)col=mix(col,vec3(.82,.474,.152),band(y-.48*(z-55.)-9.41,.052,aa));
   p.y-=.33;
   col=mix(col,white,edge(min(box_d(p,vec2(.612,1.93),.0),box_d(p,vec2(1.93,.612),.0)),aa));
  }else if(id==7){
   vec3 jade=vec3(.001,.247,.123);
   float offset=z-56.69-.965*(y-12.);
   float curve=offset+1.04*exp(-(y-11.44)*(y-11.44)*.2247)-1.43*smoothstep(14.,15.63,y);
   col=mix(white,mix(vec3(.007,.284,.19),vec3(.027,.661,.384),smoothstep(.0,2.6,offset)),edge(curve,aa));
   if(y>14.)col=mix(col,jade,smoothstep(14.41,15.69,y));
   col=mix(col,jade,persian(label(vec2(z-59.02,y-11.91),vec2(4.74,2.99)),0));
  }else if(id==8){
   vec2 q=vec2((z-51.81)/21.27,clamp((24.09-y)/13.51,.0,1.));
   vec4 flag=texture(fleet_fins,(vec2(2.,2.)+.038+.924*clamp(q,.0,1.))/8.);
   col=mix(col,flag.rgb,flag.a);
   col=mix(col,vec3(.589,.006,.014),smoothstep(12.,14.,24.09-y)*edge(z-57.94,aa));
  }else if(id==9){
   vec2 q=vec2(.647*p.x+.762*p.y,.647*p.y-.762*p.x);
   q.x*=side;
   col=mix(col,vec3(.004,.027,.186),stamp(label(q,vec2(11.45,3.57)),vec4(528.,1592.,956.,315.)));
  }else col=oasis(vec2(p.x*(id==11?.56:.392)-.18*p.y,p.y*(id==11?.527:.391)),id==11);

  if(id!=11){
   // Hinge stations from the side elevations, in metres from the nose.
   float seam=jumbo?63.59+.632*(y-10.):classic?57.81+.562*(y-8.43):62.51+.627*(y-9.95);
   float top=jumbo?18.26:classic?16.91:24.09;
   float base0=jumbo?10.:classic?8.45:9.95;
   float split_y=jumbo?12.31:classic?12.74:14.45;
   float hinge=band(z-seam,.022,aa)*step(base0,y)*step(y,top);
   float joint=band(y-split_y,.014,aa)*step(seam,z);
   if(jumbo)joint=max(joint,band(y-top,.021,aa)*step(seam,z));
   col*=1.-.35*hinge-.27*joint-.042*step(seam,z)*step(y,top);
  }
 }else if(tag==7){
  col=jumbo&&carrier>89.?(carrier<91.5?navy:vec3(.49,.53,.57)):id==11?papaya:white;
  float l=UV.y;
  float line=min(abs(l-.84),min(abs(l-1.613),abs(l-2.61)));
  col*=1.-.41*band(line,.014,aa);
  col*=1.-.254*band(sin(UV.x*2.7),.012,aa);
  col=mix(col,vec3(.23,.277,.332),smoothstep(2.91,2.94,l));
  if(id==4)col=mix(col,navy,band(l-1.3,.018,aa));
  if(id==6){
   float crest=max(abs(l-2.)-.641,abs(y-(x>14.?3.61:2.47))-.408);
   col=mix(col,red,edge(crest,aa));
   if(crest<-.12)col=mix(col,white,edge(min(abs(l-2.),abs(y-(x>14.?3.61:2.47)))-.083,aa));
  }
  if(id==8){
   vec2 logo_uv=label(vec2(side*(l-2.06),y-(x>21.?4.13:3.06)),vec2(1.62,1.66));
   col=mix(col,vec3(.611,.34,.06),inside(logo_uv)*texture(EK_calligraphy,clamp(logo_uv,.0,1.)).a);
  }
 }else if(tag==3||tag==4){
  // Keep the wing box, slats and trailing surfaces distinct in direct sun.
  float chord=UV.x;
  float span=UV.y;
  float dc=max(.0006,fwidth(chord)*.57);
  float ds=max(.0004,fwidth(span)*.57);
  float hinge=tag==3?.73:.675;
  float box=smoothstep(.135,.15,chord)*(1.-smoothstep(hinge-.015,hinge,chord));
  col=mix(vec3(.54,.588,.628),vec3(.314,.359,.397),box*.81);
  float cut=max(band(chord-hinge,.0031,dc),band(chord-.143,.0019,dc));
  float bay=abs(fract(span*(tag==3?10.:5.)+.14)-.5);
  float slots=band(bay,.008,ds*(tag==3?10.:5.))*(1.-box);
  col*=1.-.47*cut-.27*slots-.085*band(chord-.59,.0016,dc);
  if(tag==3 && x>(jumbo?31.48:classic?29.:superjet?39.65:29.))col=id==6?red:id==4||(id==1&&carrier<91.5)?navy:white;
 }else if(tag==13){rough=.87;metal=.0;}
 else if(tag==11){metal=.61;rough=.315;}
 else if(tag==8){EMISSION=col*2.2;}
 // View-dependent top coat. Use the sky rotation shared by the harbour
 // and glazing. Keep the lower hemisphere darker than the open sky.
 bool skin=tag==1 || tag==6 || tag==7;
 bool foil=tag==3 || tag==4;
 float coat=.0;
 float coat_blur=.22;
 if(skin || foil || tag==5 || tag==12){
  vec3 n=tag==6?normalize(mat3(INV_VIEW_MATRIX)*NORMAL):normalize(wn);
  vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
  if(dot(eye,n)<.0)n=-n;
  float facing=clamp(dot(eye,n),.0,1.);
  vec3 ray=reflect(-eye,n);
  float rim=pow(1.-facing,3.);
  float up=clamp(ray.y,.0,.99999);
  vec2 env=vec2(.5+(atan(ray.x,ray.z)-sky_yaw)*.15915494,acos(up)*.31830989);
  // The lip is polished alloy. Only the very front of the wing is bare.
  float alloy=tag==5?1.:tag==12?.62:.0;
  if(foil)alloy=1.-smoothstep(.014,.034,UV.x);
  float diffuse_sky=smoothstep(-.21,.16,ray.y);
  float aa_ray=clamp(fwidth(ray.y),.002,.42);
  float horizon=exp2(-abs(ray.y-.056)*18.);
  float altitude=clamp(ray.y*.5+.5,.0,1.);
  float visibility=gain*(1.-.59*showers);
  float lod=mix(foil?3.35:2.45,1.55,max(alloy,glass));
  // At sunset the visible sky uses the HDR mountain dome. Sample its
  // broad radiance only, without repeating the cloud scattering pass.
  vec3 sky;
  if(amber>.5){
   vec3 dome=normalize(vec3(ray.x,max(.001,ray.y),ray.z));
   sky=min(textureLod(mountain_sky,skydome(dome),lod).rgb,vec3(2.4));
   sky*=mix(vec3(.59,.76,.92),vec3(1.,.89,.72),smoothstep(.5,1.,dot(ray,solar)));
  }else sky=textureLod(sky_tex,env,lod).rgb;
  vec3 haze=mix(vec3(.69,.81,1.),vec3(1.,.815,.601),warmth);
  vec3 ground=mix(vec3(.24,.23,.218),vec3(.095,.166,.226),aloft);
  vec3 field=mix(ground,sky*1.16+vec3(.062,.089,.13),diffuse_sky);
  field+=haze*horizon*(.63+.44*warmth);
  // A thin, filtered highlight from the luminous upper edge of the sky.
  // It travels with the reflected direction rather than a painted stripe.
  float cloud=ray.y-.62-.093*ray.x+.054*ray.z;
  float spread=.065+.64*aa_ray;
  float edge_light=exp2(-cloud*cloud/(spread*spread))*.065/spread;
  field+=mix(vec3(.64,.83,1.),haze,.33)*edge_light*(1.16+.38*min(1.,photopic(sky)));
  float sun=clamp(dot(ray,solar),.0,1.);
  vec3 light=mix(vec3(.96,.976,1.),vec3(1.,.71,.39),warmth);
  field+=light*(1.-night)*(1.-showers)*(1.15*pow(sun,22.)+3.6*pow(sun,170.));
  field*=visibility*(1.-.73*night*night);
  float lacquer=skin?1.-glass:.0;
  float finish=foil?.52:tag==6?.38:1.;
  float gleam=(.136+.255*rim)*finish;
  // Retain dark lettering under the clearcoat; windows and alloy are separate.
  float luma=dot(col,vec3(.21,.72,.07));
  float chroma=max(col.r,max(col.g,col.b))-min(col.r,min(col.g,col.b));
  gleam*=(.33+.67*smoothstep(.015,.51,luma))*(1.-.33*chroma);
  gleam=mix(gleam,.096+.24*rim,glass);
  gleam=mix(gleam,.53+.31*rim,alloy);
  // Curved pale fuselages lose their form under uniform ambient light.
  // Reduce diffuse bounce on surfaces facing the apron or the water.
  float wrap=smoothstep(-.86,.68,n.y);
  float form=.38+.47*wrap+.032*altitude;
  float pigment=smoothstep(.06,.68,luma);
  col*=mix(1.,form,lacquer*(.53+.47*pigment));
  if(tag==1 || tag==7){
   // Aircraft skin panels and cowl joints are flush. Fade under one pixel.
   float station=tag==1?1.065:1.32;
   float line=(fract((z+.115)/station+.5)-.5)*station;
   float resolve=1.-smoothstep(.018,.105,aa);
   float joint=band(line,.004,aa)*resolve;
   col*=1.-.165*joint*lacquer;
   gleam*=1.+.058*resolve*cos(z*6.283185/station)-.31*joint;
  }
  if(foil)col*=.93;
  col=mix(col,vec3(.56,.598,.63),alloy);
  metal=mix(foil?.17:.025,.88,alloy);
  rough=mix(foil?.32:tag==6?.247:.188,.116,glass);
  rough=mix(rough,.177,alloy);
  coat=mix((tag==6?.32:.69)*lacquer,.29,alloy);
  coat_blur=tag==6?.265:.204;
  EMISSION+=field*gleam;
 }
 if(tag==13)col=tyre_finish(UV,body.z);
 ALBEDO=col;
 ROUGHNESS=rough;
 METALLIC=metal;
 SPECULAR=.43;
 CLEARCOAT=coat;
 CLEARCOAT_ROUGHNESS=coat_blur;
}
