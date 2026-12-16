shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
instance uniform float pheasant=0.;
uniform sampler2D emblems : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D pacific : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D marques : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tails : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wordmarks : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D sunset : source_color, filter_linear_mipmap, repeat_enable;
uniform float night=0.;
uniform float warmth=0.;
instance uniform float carrier=0.;
instance uniform float registration=0.;
instance uniform float gear=1.;
instance uniform float power=0.;
instance uniform float aloft=0.;
instance uniform float presence=1.;
varying vec3 body;
varying vec3 whole;
varying vec3 wn;
varying vec3 local_n;
varying flat int feature;
varying flat int model;
float sat(float f){return clamp(f,.0,1.);}
float edge(float r,float a){return 1.-smoothstep(-a,a,r);}
float band(float d,float c,float w){return edge(abs(d)-c,w);}
float rectangle(vec2 p,vec2 r,float k){
 vec2 d=abs(p)-r+k;
 return min(.0,max(d.x,d.y))+length(max(d,vec2(.0)))-k;
}
float tile(float x,float s){return mod(x+s*.5,s)-s*.5;}
float hash(float x){return fract(sin(mod(x*12.9841,6.283))*1195.91);}
vec4 icon(vec2 p,vec4 bounds){
 vec2 c=(bounds.xy+clamp(p,vec2(.0),vec2(1.))*bounds.zw+vec2(.0,512.*floor(carrier+.5)))/vec2(2048.,4096.);
 vec4 decal=texture(marques,c);
 return decal*step(.0,min(p.x,p.y))*step(max(p.x,p.y),1.);
}
vec4 printmark(vec2 p,vec4 region){
 vec2 q=(region.xy+clamp(p,.0,1.)*region.zw)/2048.;
 vec4 ink=texture(wordmarks,q);
 ink.a*=step(.0,min(p.x,p.y))*step(max(p.x,p.y),1.);
 return ink;
}
vec3 paint_on(vec3 color,vec4 paint){return mix(color,paint.rgb,paint.a);}
vec3 detail_mark(vec3 col,vec2 point,vec4 tile){
 vec4 data=texture(emblems,(tile.xy+clamp(point,0.,1.)*tile.zw)/vec2(2048.,1024.));
 float in_mark=step(0.,min(point.x,point.y))*step(max(point.x,point.y),1.);
 return mix(col,data.rgb,data.a*in_mark);
}
void vertex(){
 body=VERTEX;
 feature=int(UV2.x+.5);model=int(UV2.y+.5);
 if(feature>=12){
  float side=sign(VERTEX.x);
  float retract=1.-gear;
  VERTEX.y=mix(VERTEX.y,4.413,retract);
  if(abs(VERTEX.x)>3.)VERTEX.x*=1.-.66*retract;
  else VERTEX.z+=retract*1.3;
 }
 float raise=smoothstep(4.6,31.1,abs(VERTEX.x));
 if(feature==3 || feature==8 || (feature==2&&abs(VERTEX.x)>5.))VERTEX.y+=aloft*raise*raise*2.967;
 if(feature==11||feature==10){
  float off_x=(model==0 ? 10.50:model==1?9.61:model==2?9.37:9.91)*sign(VERTEX.x);
  float off_y=model==0?3.009:model==1?2.932:model==2?2.383:2.683;
  float a=TIME*30.*power;
  vec2 ctr=vec2(off_x,off_y);
  VERTEX.xy=ctr+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xy-ctr);
 }
 local_n=NORMAL;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 whole=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 if(presence<.9999){
  float sample_id=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
  if(sample_id>presence)discard;
 }
 int line=int(carrier+.5);
 int part=feature;
 bool cx=line==0||line==7;
 vec3 n=normalize(wn);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-whole);
 if(dot(n,eye)<0.)n*=-1.;
 vec3 ray=reflect(-eye,n);
 vec2 uv=vec2(atan(ray.x,ray.z)*.15915494+.5,acos(clamp(ray.y,-1.,1.))*.31830988);
 vec3 landscape=textureLod(sunset,uv,2.3).rgb;
 float fres=pow(1.-sat(dot(eye,n)),3.);
 float d=length(CAMERA_POSITION_WORLD-whole);
 float aa=clamp(.298*length(fwidth(whole)),.002,.103);
 vec3 ink=vec3(.005,.011,.026);
 vec3 teal=vec3(.0013,.106,.132);
 vec3 red=vec3(.678,.006,.024);
 vec3 blue=vec3(.009,.046,.146);
 vec3 white=vec3(.845,.871,.903);
 float spec=.27;
 float metal=.131;
 float cc=.14;
 float z=body.z;
 float x=abs(body.x);
 float y=body.y;
 float deck=model==0?5.865:model==1?5.708:model==2?5.076:5.081;
 float full=model==0?66.80:model==1?73.86:model==2?63.70:62.81;
 vec4 doors=model==0?vec4(6.874,18.849,37.91,52.55):model==1?vec4(6.683,17.09,46.16,59.65):model==2?vec4(5.87,17.71,36.13,51.31):vec4(6.311,18.314,37.17,49.58);
 vec3 rgb=pow(COLOR.rgb,vec3(2.2));
 vec3 lamps=vec3(.0);
 float window=.0;
 float glint=.0;
 float darken=0.;
 float grain=texture(noise_map,vec2(z*.19,(y+x)*.31)).y;
 if(part==1){
  float side=sign(body.x);
  float a=abs(UV.x);
  float b=y-deck-(model==2?.0054*z-.047:.0);
  float shade=1.-smoothstep(-1.374,.146,b);
  float waterline=1.-smoothstep(.75,.793,b+.985);
  rgb=white;
  if(cx){
   rgb=mix(rgb,vec3(.534,.718,.78),shade*.77);
   rgb=mix(rgb,vec3(.868,.864,.845),edge(b+1.915,aa));
  }
  if(line==2)rgb=mix(rgb,vec3(.009,.033,.115),edge(b+1.228+.471*(1.-smoothstep(5.,21.,z))-.531*smoothstep(full-17.,full-6.,z),aa));
  if(line==3){
   float height=b+.505-.211*pow(max(.0,6.371-z),1.318);
   float stripe=max(band(height,.167,aa),band(abs(height)-.292,.048,aa));
   rgb=mix(rgb,vec3(.006,.075,.229),stripe);
  }
  if(line==5 || line==6){
   float c=z-full+13.844-2.*(2.356-b);
   if(line==5)rgb=mix(rgb,vec3(.773,.004,.018),smoothstep(-.31,.01,c));
  }
  // Four and five door families. Passenger window spacing follows the frame pitch.
  if(line==8){
   // Curve both blue ribbons into the underside. The pale fuselage shows through at the nose.
   float p1=smoothstep(40.,65.,z);
   float bottom=-.632-.082*z-.264*smoothstep(.3,24.5,z)+3.768*p1;
   float top_blue=.408-.102*z-.951*smoothstep(.3,24.5,z)+3.639*p1;
   float base_width=.518*(1.-smoothstep(2.,16.9,z));
   float lip=top_blue-.12*sin(z*.28);
   vec3 wash=mix(vec3(.307,.359,.797),vec3(.524,.509,.814),smoothstep(.0,13.,z));
   rgb=mix(rgb,wash,edge(b-lip,aa)*smoothstep(bottom-.021,bottom+.071,b)*(1.-smoothstep(11.,27.,z)));
   rgb=mix(rgb,vec3(.009,.014,.217),band(b-bottom,base_width*.52,aa)*(1.-smoothstep(12.,17.,z)));
   float pale=b+1.688+.024*z-3.248*p1;
   rgb=mix(rgb,vec3(.355,.417,.577),edge(pale,aa)*smoothstep(2.,17.,z)*.83);
   if(pheasant>.5){
    float contour=abs(sin(.54*z)+.517*sin(1.623*z)+.265*sin(2.21*z)+.124*sin(5.3*z)+.061*sin(13.97*z));
    float mountain=-1.135+.253*contour+.27*sin(.726*z)+.031*(z-30.);
    float altitude=b-mountain;
    float strength=smoothstep(6.,15.,z)*(1.-smoothstep(44.,52.,z));
    rgb=mix(rgb,vec3(.397,.612,.839),edge(altitude-.202,aa)*strength*.65);
    rgb=mix(rgb,vec3(.142,.337,.626),edge(altitude+.194+.221*sin(.954*z),aa)*strength*.74);
    rgb=mix(rgb,vec3(.072,.152,.366),edge(altitude+.715+.29*sin(z*.44),aa)*strength*.85);
    rgb=detail_mark(rgb,vec2((z-38.35)/13.47,.5-(b-.586)/3.12),vec4(12.,530.,2020.,460.));
   }
  }

  if(line==9){
   float taper=smoothstep(2.,17.,z);
   float belly=b+1.23+.089*taper-.82*smoothstep(40.,63.,z);
   rgb=mix(rgb,vec3(.119,.094,.074),edge(belly,aa));
   rgb=mix(rgb,vec3(.51,.302,.122),band(belly-.094,.062,aa));
   rgb=mix(rgb,vec3(.85,.678,.372),band(belly+.13,.034,aa));
  }
  if(line==10){
   float centre_y=model==0?.646:.431;
   float belt=b-centre_y;
   float trim=smoothstep(-aa,aa,z-doors.x-1.091-.627*b);
   float tail_up=smoothstep(full-15.,full-4.,z);
   float chin=belt-.366*tail_up;
   rgb=mix(rgb,vec3(.604,.635,.627),edge(chin+.854,aa)*.52);
   rgb=mix(rgb,vec3(.624,.413,.114),trim*band(chin+.682,.226,aa));
   rgb=mix(rgb,vec3(.007,.022,.054),trim*band(chin-.004,.408,aa));
   rgb=mix(rgb,vec3(.972,.382,.043),trim*band(chin+.355,.048,aa));
   rgb=mix(rgb,vec3(.014,.028,.048),trim*band(chin+.469,.071,aa));
   rgb=mix(rgb,vec3(.989,.748,.379),trim*band(chin+.886,.037,aa));
  }

  if(line==11){
   float sideband=b+.15+.318*(1.-smoothstep(.0,9.,z))-.062*max(z-41.,0.);
   rgb=mix(rgb,vec3(.002,.065,.31),band(sideband,.414,aa));
   rgb=mix(rgb,vec3(.012,.33,.708),band(sideband+.48,.091,aa));
  }

  float u=z-doors.x;
  float pitch=model==0?.635:model==1?.6096:model==2?.5334:.629;
  float join=abs(tile(u,pitch));
  float seam=band(join,.006,aa)*sat(.013/aa);
  float long_join=band(tile(a,.524),.0013,aa*.36);
  darken+=(seam+long_join*.68)*.15;
  float swage=band(z-(model==0?1.318:model==1?1.414:1.298)-.046*(y-4.11),.009,aa);
  darken+=.49*swage;
  float margin=min(min(abs(z-doors.x),abs(z-doors.y)),min(abs(z-doors.z),abs(z-doors.w)));
  if(model==1)margin=min(margin,abs(z-32.944));
  float door=rectangle(vec2(margin,b-(model==1?.385:.571)),vec2(.536,1.064),.171);
  float centre=floor(u/pitch+.5)*pitch+doors.x;
  float gap=min(min(abs(centre-doors.x),abs(centre-doors.y)),min(abs(centre-doors.z),abs(centre-doors.w)));
  if(model==1)gap=min(gap,abs(centre-32.944));
  float row=step(1.05,gap)*step(doors.x+.841,z)*step(z,doors.w-.792);
  float ty=b-(model==0?.646:model==1?.431:model==2?.713:.729);
  float radius=model==3?.161:model==1?.133:.122;
  float wr=rectangle(vec2(join,ty),vec2(radius,model==3?.238:.193),radius*.913);
  float win=edge(wr,aa)*row;
  float seat=hash(centre+registration*13.363);
  float blind=step(.766,seat)*smoothstep(-.083,.017,ty-.13+.24*seat);
  win*=1.-.79*blind;
  float seal=band(door,.014,aa);
  darken+=.671*seal+.285*band(door-.023,.006,aa);
  darken+=.389*edge(wr-.024,aa)*row;
  float inspect=rectangle(vec2(margin,b-.622),vec2(.086,.105),.081);
  darken+=.594*edge(inspect,aa);
  darken+=.367*edge(rectangle(vec2(margin,b-.42),vec2(.143,.023),.01),aa);
  rgb=mix(rgb,vec3(.179,.214,.22),edge(rectangle(vec2(margin,b+.369),vec2(.418,.038),.009),aa));
  if(body.x>.0){
   float cargo=rectangle(vec2(min(abs(z-13.095),abs(z-full+17.8)),b+1.63),vec2(1.456,.83),.117);
   darken+=.427*band(cargo,.011,aa);
  }
  darken+=.664*band(tile(z-5.73,.39),.094,aa)*band(b+1.374,.053,aa)*band(z-7.3,.512,aa);
  window=win;
  lamps+=vec3(1.,.727,.414)*night*win*(.169+seat*.783);
  // Pilot panes wrap onto the forehead. The A350 has a continuous black mask.
  float ac=model==0?1.166:model==1?1.056:model==2?1.112:1.146;
  float at=model==0?.412:model==1?.412:model==2?.63:.519;
  float base=deck+at+.083*cos(a*3.19)+.104*smoothstep(.77,.991,a);
  float top=base+(model==0?.811:model==1?.661:model==2?.729:.78)+.073*sin(a*3.38)-.047*a;
  float rear=model==0?3.949:model==1?3.125:model==2?3.308:3.477;
  rear+=.124*(top-y-.215);
  float hf=(top-base)*.5;
  vec2 k=vec2(z-rear+1.34,y-(base+top)*.5);
  float mask=rectangle(k,vec2(1.34,hf),model==0?.321:model==3?.174:.042);
  mask=max(mask,(a-ac)*1.57);
  if(z<5.574){
   float frame=edge(mask-(model==0?.064:.047),aa);
   float panel=1.-band(x,.043,aa);
   float mullion=model==3?.606:model==0?.704:.574;
   panel*=1.-band((a-mullion)*1.878-.071*(y-base),model==0?.038:.044,aa);
   if(model!=3)panel*=1.-band(z-(model==0?3.247:model==1?2.418:2.589)+.186*(y-base),.036,aa);
   rgb=mix(rgb,model==0?vec3(.002,.004,.006):vec3(.347,.353,.384),frame);
   float glass=edge(mask+.042,aa)*panel;
   if(z<5.54 && mask<-.041 && panel>.5)discard;
   darken+=.42*edge(rectangle(vec2(z-1.444,b+.884),vec2(.051,.031),.023),aa);
   darken+=.783*band(tile(y,.196),.024,aa)*band(z-1.621+.37*(deck-1.12-y),.023,aa)*band(y-deck+.973,.378,aa);
   float escape=rectangle(vec2(z-4.618,a-.276),vec2(.26,.101),.059);
   darken+=.362*band(escape,.008,aa);
  }
  // Apply fleet wordmarks on the cylindrical sections using measured baseline lengths.
  float len=line==7?14.32:line==4||line==3?14.671:line==6?15.148:line==1?13.92:line==2?13.919:line==5?10.434:model==2?12.116:12.813;
  float ht=line==7?2.22:line==6?1.686:line==1?.949:line==5?1.36:1.171;
  float cy=(line==7?.668:model==1?1.463:model==0?1.719:1.668);
  float dx=doors.x+(line==7?1.101:1.05);
  // Surface distance around the pressure shell keeps letter weight constant at the shoulder.
  float rad=model==0?3.043:model==1?3.1:model==2?2.82:2.97;
  float arc=rad*atan(b,max(x,.006));
  float centre_arc=rad*asin(clamp(cy/rad,-.979,.979));
  float title_h=ht*inversesqrt(1.-pow(cy/rad,2.))*(cx&&line==0?.907:1.);
  vec2 id=vec2(.5+side*(dx+len*.5-z)/len,.5-(arc-centre_arc)/title_h);
  if(line>=8){
   float strip=float(line-8)*512.;
   float len0=line==8?11.146:line==9?13.31:line==10?19.18:6.38;
   float pixels=line==8?137.:line==9?201.:line==10?96.:385.;
   float rise0=line==8?1.611:line==9?1.987:line==10?(model==0?1.978:1.736):1.721;
   float along0=line==8?25.59:line==9?18.653:line==10?18.48:11.36;
   float titleHeight=len0*pixels/1506.*(line==8?.982:line==9?.953:1.154);
   vec2 title=vec2(.5+side*(along0-z)/len0,.5-(arc-rise0)/titleHeight);
   vec4 m=texture(pacific,(vec2(525.,strip+12.)+clamp(title,.0,1.)*vec2(1506.,pixels))/2048.);

   rgb=mix(rgb,m.rgb,m.a*step(.0,min(title.x,title.y))*step(max(title.x,title.y),1.));
  }else if(cx){
   if(line==7){
    rgb=paint_on(rgb,printmark(vec2(.5+side*(dx+1.542-z)/3.13,.5-(b-1.694)/.366),vec4(1141.,1960.,474.,65.)));
    vec4 mark=printmark(id,vec4(43.,1388.,1011.,184.));
    rgb=mix(rgb,vec3(.006,.021,.19),mark.r*mark.a);
    rgb=paint_on(rgb,printmark(vec2(.5+side*(dx-.35-z)/.335,.5-(b-.443)/.335),vec4(6.,934.,1105.,1105.)));
    rgb=paint_on(rgb,printmark(vec2(.5+side*(doors.x+4.769-z)/7.358,.5-(b+.856)/.676),vec4(319.,136.,1724.,161.)));
   }else{
    rgb=paint_on(rgb,printmark(id,vec4(319.,136.,1724.,161.)));
   }
   float brush_w=model==0?1.526:model==2?1.38:1.448;
   float brush_y=model==0?.081:model==1?.112:.257;
   vec2 wing=vec2(.5-(z-doors.x+1.939)/brush_w,.5-(b+brush_y)/(brush_w*1.059));
   rgb=paint_on(rgb,printmark(wing,vec4(6.,6.,241.,287.)));
   rgb=paint_on(rgb,icon(vec2(.5+side*(doors.w-1.873-z)/1.796,.5-(b-1.251)/.416),vec4(919.,335.,472.,114.)));
  }else if(line==1){
   rgb=paint_on(rgb,printmark(id,vec4(5.,298.,2039.,127.)));
  }else if(line==2){
   rgb=paint_on(rgb,printmark(id,vec4(1375.,734.,532.,61.)));
   rgb=paint_on(rgb,printmark(vec2(.5+(z-doors.x+1.744)/2.487,.5-(b-.082)/.891),vec4(1767.,684.,279.,76.)));
  }else if(line==3){
   rgb=paint_on(rgb,icon(vec2((id.x-.023)*1.982,id.y),vec4(536.,.0,697.,185.)));
   rgb=paint_on(rgb,printmark(vec2((id.x-.56)*2.338,id.y),vec4(6.,674.,1355.,205.)));
  }else if(line==5)rgb=paint_on(rgb,printmark(id,vec4(1129.,970.,910.,118.)));
  else if(line==6)rgb=paint_on(rgb,printmark(id,vec4(4.,438.,2041.,232.)));
  else rgb=paint_on(rgb,icon(id,vec4(523.,.0,1510.,185.)));
  if(line==8){
   float seal_s=side<0.?31.613:19.603;
   rgb=detail_mark(rgb,vec2(.5+side*(seal_s-z)/.464,.5-(arc-1.611)/.941),vec4(7.,7.,98.,192.));
   float id0=pheasant>.5?508.:877.;
   for(int k=0;k<2;k++){
    float mark_z=k==0?8.745:50.566;
    rgb=detail_mark(rgb,vec2(.5+side*(mark_z-z)/1.713,.5-(arc-1.312)/.299),vec4(id0,8.,342.,65.));
   }
   rgb=detail_mark(rgb,vec2(.5+side*(50.561-z)/1.86,.5-(b-.079)/.187),vec4(508.,101.,683.,59.));
  }
  if(line==10){
   float mark_z=model==0?29.441:29.125;
   rgb=detail_mark(rgb,vec2(.5+side*(mark_z-z)/1.598,.5-(arc-(model==0?1.902:1.67))/.977),vec4(128.,8.,353.,236.));
   rgb=detail_mark(rgb,vec2(.5+side*(9.307-z)/2.47,.5-(b+.6)/.198),vec4(model==0?508.:1242.,101.,683.,59.));
   rgb=detail_mark(rgb,vec2(.5+side*(doors.w-3.2-z)/1.674,.5-(b+.576)/.273),vec4(model==0?1246.:1615.,8.,342.,65.));
  }
  int reg=line==7?3:line==0?model:line+3;
  vec2 index=vec2(float(reg%2)*447.,float(reg/2)*144.);
  if(line>=8&&line!=8&&line!=10){
   vec2 reg0=vec2(.5+side*(doors.w-2.087-z)/1.712,.5-(b+.376)/.261);
   vec4 col=texture(pacific,(vec2(525.,float(line-8)*512.+420.)+clamp(reg0,.0,1.)*vec2(543.,72.))/2048.);
   rgb=mix(rgb,col.rgb,col.a*step(.0,min(reg0.x,reg0.y))*step(max(reg0.x,reg0.y),1.));
  }else if(line<8)rgb=paint_on(rgb,printmark(vec2(.5+side*(doors.w-2.087-z)/1.553,.5-(b+.107)/.274),vec4(index+vec2(1143.,1121.),373.,76.)));

  float facing=sat(.5+.5*local_n.y);
  darken+=.105*(1.-facing)*sat(1.-abs(z/full-.46)*8.);
  darken+=.126*sat(-local_n.y)+.082*sat(-local_n.y)*band(z-32.,9.,10.);
  rgb*=1.-min(.861,darken);
  float cockpit=step(z,5.54)*window;
  vec3 glaze=vec3(.012,.018,.026)+landscape*(.157+.474*cockpit);
  float highlight=.23*band(n.y-.423,.06,.133)+.745*pow(max(.0,dot(normalize(vec3(-.088,.447,-.88)),ray)),46.);
  glaze+=cockpit*(.024+highlight)*vec3(.357,.529,.637);
  if(line==10)glaze+=vec3(.201,.214,.254)*(1.-cockpit);
  rgb=mix(rgb,glaze,window);
  spec=mix(.223,.088,window);
  metal=mix(.108,.62,window);
  glint=.046+.55*window;
  cc=.25+.71*window;
 }else if(part==6){
  // Project in metres in the spar plane. The rudder chord tapers independently of the artwork.
  float rise=UV.y;
  float rear=model==0?66.61:model==1?73.41:model==2?62.39:61.939;
  float extent=model==0?11.89:model==1?11.83:model==2?10.407:10.955;
  float along=(rear-z)/extent;
  float u=mix(.041+.192*rise,.177+.754*rise,1.-UV.x);
  if(cx)u=(along-(model==0?.085:model==1?.11:.126))*(model==0?1.237:1.354);
  else if(line==1||line==3||line==4)u=.388+(along-(line==1?.454:.445))*1.126;
  float fy=cx?.007+rise*1.018:line==1||line==3||line==4?rise*1.169-.088:rise;
  vec2 st=vec2(u,fy);
  vec2 p=(vec2(4.)+clamp(st,.0,1.)*vec2(1016.,cx||line==5?907.:914.)+vec2(float(line%4),float(line/4))*1024.)/vec2(4096.,2048.);
  vec4 art=texture(tails,p);
  art.a*=step(.0,min(st.x,st.y))*step(max(st.x,st.y),1.);
  vec3 flag=cx?vec3(.001,.109,.129):line==5?red:white;
  rgb=mix(flag,art.rgb,art.a);
  if(line>=8){
   vec2 uv0=vec2(.5+(along-(.146+.507*rise))/(.272+.364*rise),rise);
   if(line==8)uv0=vec2(.5+(along-.479)/.468,(rise-.415)/.533);
   if(line==9)uv0=vec2(.5-(along-.332)/.391,(rise-.128)/.654);
   if(line==10)uv0=vec2(.5+(along-(model==0?.492:.481)-(model==0?.092:.116)*(rise-.223))/(model==0?.411:.381),(rise-(model==0?.211:.236))/(model==0?.708:.693));
   if(line==11)uv0=vec2(.5+sign(body.x)*(along-.392)/.315,(rise-.098)/.817);
   vec4 decal=texture(pacific,(vec2(2.,float(line-8)*512.+2.)+clamp(uv0,.0,1.)*vec2(504.))/2048.);
   rgb=decal.rgb;
   if(line==8||line==10){
    float masked=step(.0,min(uv0.x,uv0.y))*step(max(uv0.x,uv0.y),1.);
    if(line==8){
     rgb=mix(white,vec3(.396,.395,.754),pow(smoothstep(.369,1.064,rise),1.648));
    }else{
     float endline=(1.-UV.x)*mix(2.98,8.55,rise);
     rgb=mix(vec3(.019,.043,.089),vec3(.886,.394,.073),edge(endline-.178,aa));
    }
    rgb=mix(rgb,decal.rgb,decal.a*masked);
    rgb=mix(rgb,vec3(.571,.62,.672),edge(UV.x-.017,aa*.15));
   }
  }
  if(cx){
   vec3 lacquer=vec3(.0008,.134,.155)*(.886+.17*rise+.034*grain);
   rgb=mix(lacquer,white,sat(art.r*art.a));
   float trim=band(UV.x,.053,aa*.162)*smoothstep(.036,.077,rise)*(1.-smoothstep(.547,.57,rise));
   rgb=mix(rgb,vec3(.728,.768,.771),trim);
   metal+=trim*.51;
  }
  vec2 pos=UV;

  float sep=band(UV.x-(.834-.145*(1.-pos.y)),.0021,aa*.213);
  rgb*=1.-.36*sep-.171*band(UV.x-.042,.005,aa*.181);
  spec=.251;cc=.492;
 }else if(part==3||part==4){
  float t=UV.x;
  float a=UV.y;
  float slat=1.-smoothstep(.077,.102,t);
  float edge0=max(band(t-.19,.0025,aa*.14),band(t-.682,.0031,aa*.14));
  float flap=max(smoothstep(.672,.709,t),1.-smoothstep(.14,.21,t));
  float strips=flap*band(tile(a,.147),.0011,aa*.044);
  rgb=mix(vec3(.552,.596,.645),vec3(.712,.744,.777),flap);
  rgb*=1.-.66*edge0-.44*strips;
  rgb=mix(rgb,vec3(.41,.453,.489),slat);
  metal=mix(.322,.879,slat);
  spec=mix(.327,.203,slat);
  if(part==3&&(model==0||model==2)){
   // Port and starboard. The brushwing is on the inboard face of the curved tip only.
   float mark=model==0?7.612:6.457;
   float area=smoothstep(mark-.027,mark+.013,body.y)*smoothstep(.87,.912,a);
   vec3 ground=cx?vec3(.0013,.118,.138):line==5?red:white;
   if(line==8){
    ground=mix(vec3(.014,.033,.134),vec3(.377,.398,.716),smoothstep(8.467,8.612,body.y));
    ground=mix(ground,white,smoothstep(9.121,9.346,body.y));
   }
   if(line==9)ground=vec3(.087,.052,.028);
   if(line==10||line==11)ground=vec3(.006,.037,.154);
   float leading=1.-smoothstep(.031,.067,t);
   vec3 colour=mix(ground,vec3(.597,.645,.66),leading);
   if(cx&&model==0){
    float side=sign(body.x);
    float inward=step(.0,local_n.y-.51*side*local_n.x);
    vec2 q=vec2(.5+(44.544-z)/1.841,.5-(body.y-8.618)/1.649);
    vec4 stamp=printmark(q,vec4(6.,6.,241.,287.));
    colour=mix(colour,white,stamp.a*inward);
   }
   rgb=mix(rgb,colour,area);
  }

 }else if(part==5){metal=.874;spec=.246;glint=.286;
 }else if(part==7){
  rgb=cx?vec3(.647,.798,.829):line==2?vec3(.009,.027,.127):white;
  float cut=max(band(UV.y-1.893,.012,aa),band(UV.y-3.226,.021,aa));
  cut=max(cut,band(UV.x-1.607,.007,aa*.515));
  rgb*=1.-.463*cut;
  float badge=rectangle(vec2(UV.y-1.343,local_n.y-.045),vec2(.131,.102),.025);
  rgb=mix(rgb,blue,edge(badge,aa)*.771);
  spec=.275;cc=.29;
 }else if(part==8){
  lamps=rgb*2.73;rgb*=.483;
 }else if(part==10){
  float spiral=band(sin(UV.x*.5+UV.y*4.336),.091,aa*1.91);
  rgb=mix(rgb,white,spiral);
 }else if(part==9||part==11){
  rgb*=.647;metal=.49;spec=.314;
 }else if(part==12){metal=.612;spec=.347;
 }else if(part==13){
  spec=.722;metal=.0;cc=.0;
  rgb*=.81+.23*grain;
  rgb*=1.-.533*band(tile(UV.y,.059),.006,aa);
 }
 ALBEDO=rgb*(.972+.067*grain);
 ROUGHNESS=spec+.041*(grain-.49);
 METALLIC=metal;
 CLEARCOAT=cc;
 CLEARCOAT_ROUGHNESS=.267;
 SPECULAR=.41;
 EMISSION=lamps+landscape*glint*(.817*fres+.044)*(.813+.19*warmth)*(1.-.887*night);
}
