shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
instance uniform float pheasant=0.;
uniform sampler2D emblems : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D word_ci : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D word_br : filter_linear_mipmap_anisotropic,repeat_disable;
float title_ink(sampler2D sheet,vec4 crop,vec2 q){
 vec2 t=(crop.xy+clamp(q,0.,1.)*crop.zw)/vec2(500.,160.);
 float a=texture(sheet,t,-.38).a;
 return a*step(0.,min(q.x,q.y))*step(max(q.x,q.y),1.);
}
uniform sampler2D pacific : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D marques : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tails : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D ca_titles : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wordmarks : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D sunset : source_color, filter_linear_mipmap, repeat_enable;
uniform float night=0.;
uniform float warmth=0.;
uniform sampler2D airchina : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform float docking=0.;
uniform sampler2D EK_calligraphy : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D EK_arabic : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D fleet_fins : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D operating_logos : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
instance uniform float carrier=0.;
instance uniform float registration=0.;
instance uniform float gear=1.;
instance uniform float power=0.;
instance uniform float aloft=0.;
instance uniform float presence=1.;
#include "festival.gdshaderinc"
#include "res://shaders/kai_paint.gdshaderinc"
varying vec3 body;
varying vec3 whole;
varying vec3 wn;
varying vec3 local_n;
varying flat float cabin_eye;
varying flat int feature;
varying flat int model;
float sat(float f){return clamp(f,.0,1.);}
float edge(float r,float a){return 1.-smoothstep(-a,a,r);}
float band(float d,float c,float w){return edge(abs(d)-c,w);}
#include "res://shaders/ca_flag.gdshaderinc"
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
#include "res://shaders/gear_linkage.gdshaderinc"
void vertex(){
 body=VERTEX;
 cabin_eye=0.;
 if(docking>.5){
  vec3 cam=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
  if(abs(cam.x)<3.12 && cam.y>4.48 && cam.y<8.21 && cam.z>4.31)cabin_eye=1.;
 }
 feature=int(UV2.x+.5);model=int(UV2.y+.5);
 // Preserve overall aircraft height. Broaden the leading edge of the
 // undersized A330 fin at the shoulder and tip, across every mesh LOD.
 if(feature==6 && (model==2 || model==1)){
  float rise=clamp((VERTEX.y-7.55)/(model==2?9.28:11.10),0.,1.);
  float gain=(model==2?1.28:.32)*smoothstep(.0,.24,rise);
  VERTEX.z-=gain*(1.-UV.x);
  body.z=VERTEX.z;
 }
 surfaces(VERTEX,NORMAL,UV,feature,model);
 if(feature==12 || feature==13)fold_gear(VERTEX,NORMAL,model,gear);
 float span=abs(body.x);
 // Feature 5 includes both engine metal and the metal inside the flap track
 // fairings. Classify by model-space station, before bending the wing.
 float aft=model==1?35.0:30.8;
 bool track=(feature==2 || feature==5) && span>5.8 && body.z>aft;
 bool engine_part=!track && (feature==5 || feature==7 || (feature>=9 && feature<=11) || (feature==2 && span>7.0 && span<13. && body.z>18. && body.z<35.));
 float raise=smoothstep(4.6,31.1,span);
 if(feature==3 || feature==8 || track)VERTEX.y+=(aloft+drive.z+sign(body.x)*drive.w*.034)*raise*raise*2.967;
 if(track && span<6.8)VERTEX.y+=.124;
 if(track)follow_track(VERTEX,model,high_lift);
 if(feature==3)high_lift_panel(VERTEX,NORMAL,UV,model,high_lift);
 if(feature==11||feature==10){
  float off_x=(model==0 ? 10.50:model==1?9.61:model==2?9.37:9.91)*sign(VERTEX.x);
  float off_y=model==0?3.009:model==1?2.932:model==2?2.383:2.683;
  float a=power>.0 && drive.x>.0?drive.x:TIME*30.*power;
  vec2 ctr=vec2(off_x,off_y);
  VERTEX.xy=ctr+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xy-ctr);
 }
 if(engine_part){
  float mount=model==0 ? 10.50:model==1?9.61:model==2?9.37:9.91;
  float root=smoothstep(4.6,31.1,mount);
  VERTEX.y+=drive.y+(aloft+drive.z+sign(body.x)*drive.w*.034)*root*root*2.967;
 }
 local_n=NORMAL;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 whole=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
vec3 to_srgb(vec3 c){return mix(c*12.92,1.055*pow(max(c,vec3(0.)),vec3(1./2.4))-.055,step(vec3(.0031308),c));}
vec3 fleet_color(vec3 rgb,int op,int part,int variant_id,float full,float y,float z,float deck,float aa,vec3 white,vec2 texcoord,vec3 pos){
 if(op>=0 && (part==1||part==6||part==7)){
  ivec2 slot=ivec2(op%8,op/8);
  ivec2 origin=slot*256+ivec2(3);
  vec3 paint=texelFetch(fleet_fins,origin,0).rgb;
  vec3 stripe=texelFetch(fleet_fins,origin+ivec2(8,0),0).rgb;
  int scheme=int(255.*texelFetch(fleet_fins,origin+ivec2(16,0),0).a+.5);
  bool fin=texelFetch(fleet_fins,origin+ivec2(24,0),0).a>.5;
  vec4 eng_meta=texelFetch(fleet_fins,origin+ivec2(40,0),0);
  vec4 tail_meta=texelFetch(fleet_fins,origin+ivec2(48,0),0);
  tail_meta.rgb=to_srgb(tail_meta.rgb);
  vec4 title_meta=texelFetch(fleet_fins,origin+ivec2(56,0),0);
  title_meta.rgb=to_srgb(title_meta.rgb);
  vec2 tile0=vec2(slot);
  float t=z/full;
  float h=y-deck;
  float sweep=t-.025*h;
  float wave=h+.73-.37*cos(t*6.28)-4.*smoothstep(.64,1.,t);
  if(part==1){
   if(scheme==1||scheme==11||scheme==13||scheme==23){
    float ribbon=scheme==11?h+.52-.11*sin(t*6.):wave;
    vec3 base=scheme==11?stripe:paint;
    rgb=mix(rgb,base,band(ribbon,.24,aa));
    rgb=mix(rgb,scheme==11?paint:stripe,band(ribbon+.41,.078,aa));
    if(scheme==23)rgb=mix(rgb,paint,smoothstep(.62,.82,sweep));
    if(scheme==13)rgb=mix(rgb,vec3(.78,.012,.025),band(ribbon-.36,.063,aa));
   }
   if(scheme==2||scheme==16||scheme==20){
    float a0=t-.027*h+.033*sin(h*1.18);
    rgb=mix(rgb,stripe,smoothstep(.61,.74,a0));
    rgb=mix(rgb,paint,smoothstep(.71,.82,a0));
    if(scheme==20)rgb=mix(rgb,paint,.64*(1.-smoothstep(-1.4,-.9,h)));
   }
   if(scheme==3||scheme==5||scheme==25){
    float border=wave+(scheme==5?.48:.0);
    rgb=mix(rgb,scheme==25?vec3(.55,.57,.6):paint,1.-smoothstep(-aa,aa,border));
    if(scheme!=5)rgb=mix(rgb,stripe,band(border-.14,.084,aa));
   }
   if(scheme==4||scheme==19||scheme==7)rgb=mix(rgb,paint,smoothstep(.788,.797,sweep));
   if(scheme==8||scheme==26||scheme==24){
    rgb=mix(white,paint,smoothstep(-1.8,-1.5,wave));
    if(scheme==26){
     float jet=t-.04*h;
     rgb=mix(paint,white,smoothstep(.47,.55,jet));
     rgb=mix(rgb,stripe,band(jet-.54,.017,.008));
     rgb=mix(rgb,paint,smoothstep(.66,.83,jet));
    }
    if(scheme==24)rgb=mix(white,paint,smoothstep(.34,.35,t+.04*h));
   }
   if(scheme==9)rgb=mix(rgb,stripe,band(h+.82-.38*t,.055,aa));
   if(scheme==10||scheme==27){
    rgb=mix(paint,scheme==27?vec3(.75,.74,.59):white,smoothstep(-.1,.04,wave));
    if(scheme==27)rgb=mix(paint,white,1.-smoothstep(-.12,.05,wave));
    rgb=mix(rgb,stripe,band(wave,.111,aa));
   }
   if(scheme==12)rgb=mix(rgb,vec3(.73,.018,.021),smoothstep(.82,.86,sweep));
   if(scheme==14||scheme==15){
    float facet=fract(t*17.+floor(h*1.04)*.53);
    rgb=mix(rgb,mix(paint,stripe,.25+.55*step(.61,facet)),smoothstep(.61,.88,sweep));
   }
   if(scheme==17||scheme==18){
    rgb=mix(white,paint,smoothstep(-.5,-.42,h));
    rgb=mix(rgb,stripe,band(h+.39,.074,aa));
   }
   if(scheme==21)rgb=mix(white,paint,smoothstep(-.92,-.82,h));
   if(scheme==22){
    rgb=mix(vec3(.012,.054,.21),vec3(.63,.67,.71),smoothstep(-.2,.0,wave));
    rgb=mix(rgb,vec3(.92,.134,.011),band(wave,.103,aa));
   }
   if(scheme==28){
    // HB Greater Bay Airlines: pure clean white fuselage (teal only on vertical fin and winglets).
   }
   if(scheme==29){
    // UO HK Express: white fuselage, bold diagonal deep-purple rear sweep + cyan accent.
    float d29=t-.038*h;
    rgb=mix(rgb,paint,smoothstep(.748,.755,d29));
    rgb=mix(rgb,stripe,band(d29-.742,.008,aa*.12));
   }
   if(scheme==30){
    // 5J Cebu Pacific: white upper, vibrant golden-yellow belly rising into rear + teal wave.
    float belly30=h+1.25-2.6*smoothstep(.66,.96,t);
    rgb=mix(rgb,paint,1.-smoothstep(-aa,aa,belly30));
    float w30=h+.85-.75*sin(clamp((t-.58)/.34,0.,1.)*3.14159);
    float mask30=smoothstep(.58,.62,t)*(1.-smoothstep(.88,.94,t));
    rgb=mix(rgb,stripe,mask30*band(w30,.32,aa));
   }
   if(scheme==31){
    // HX Hong Kong Airlines: white fuselage, sweeping red rear/belly + gold ribbon.
    float c31=h+1.35-2.9*smoothstep(.56,.90,t);
    rgb=mix(rgb,paint,1.-smoothstep(-aa,aa,c31));
    rgb=mix(rgb,stripe,band(c31-.12,.10,aa)*smoothstep(.52,.60,t));
   }
   if(scheme==32){
    // BR EVA Air: white upper, dark emerald belly wave + bright orange ribbon sweeping into tail.
    float c32=h+.99+.29*sin(t*4.5)-3.36*smoothstep(.71,.93,t);
    rgb=mix(rgb,vec3(.004,.266,.084),smoothstep(.76,.91,t)*smoothstep(-.1,.48,c32)*smoothstep(.73,.83,sweep));
    rgb=mix(rgb,paint,1.-smoothstep(-aa,aa,c32));
    rgb=mix(rgb,stripe,band(c32-.057,.076,aa));
    rgb=mix(rgb,vec3(.018,.384,.112),smoothstep(.72,.9,t)*band(c32+.6,.41,.19));
   }
   if(scheme==33){
    // TG Thai Airways: white fuselage, royal-purple rear sweep bordered by magenta & gold silk.
    float c33=t-.042*h-.025*sin(h*1.2);
    rgb=mix(rgb,paint,smoothstep(.66,.672,c33));
    rgb=mix(rgb,vec3(.78,.08,.45),band(c33-.648,.012,aa*.15));
    rgb=mix(rgb,stripe,band(c33-.630,.008,aa*.15));
   }
   if(scheme==34){
    // UA United Evo Blue: white upper, light grey belly, swooping blue wave rising into tail.
    float c34=h+1.15+.22*sin(t*5.0)-2.5*smoothstep(.68,.95,t);
    rgb=mix(rgb,vec3(.62,.65,.68),1.-smoothstep(-aa,aa,c34));
    rgb=mix(rgb,paint,band(c34-.08,.12,aa));
    rgb=mix(rgb,stripe,band(c34-.22,.05,aa));
   }
   float no_cockpit=1.-(1.-smoothstep(4.91,5.57,z))*smoothstep(-.12,.14,h)*(1.-smoothstep(1.12,1.55,h));
   if(scheme==35){
    // QR Qatar Airways: warm light-grey fuselage with subtle maroon rear transition.
    rgb=mix(rgb,paint,no_cockpit);
    rgb=mix(rgb,stripe,smoothstep(.82,.88,t-.025*h));
   }
   if(scheme==36){
    // KE Korean Air: luminous sky-blue upper fuselage, crisp white lower belly.
    rgb=mix(rgb,paint,smoothstep(-1.08,-1.02,h)*no_cockpit);
   }
   if(scheme==37){
    // Follow the A330 sill datum, then lift the bands around the tail cone.
    float sill=variant_id==2?.0054*z-.047:0.;
    float upturn=.72*smoothstep(.75,.96,t);
    float cl=h-sill+.29-upturn;
    float mask=no_cockpit*(1.-smoothstep(.87,.88,t));
    rgb=mix(rgb,vec3(.73,.76,.78),edge(cl+.51,aa));
    rgb=mix(rgb,paint,band(cl,.487,aa)*mask);
    rgb=mix(rgb,vec3(.004,.014,.058),band(cl,.303,aa)*mask);
    rgb=mix(rgb,white,band(cl+.347,.031,aa)*mask);
   }
   if(scheme==38){
    // LH Lufthansa 2018: clean white fuselage, crisp diagonal deep-navy rear sweep.
    rgb=mix(rgb,paint,smoothstep(.781,.787,t-.037*h));
   }
   if(scheme==39){
    // EK Emirates: clean white fuselage, keep cockpit mask intact.
   }
   if(scheme==40){
    // TR Scoot: white mid-fuselage with bold golden-yellow forward & rear sweeps.
    rgb=mix(rgb,paint,(1.-smoothstep(.29,.35,t-.035*h))*no_cockpit);
    rgb=mix(rgb,paint,smoothstep(.67,.73,t-.035*h));
   }
   if(scheme==41){
    // AK AirAsia: vibrant red main fuselage, white nose radome and white rear sweep.
    float ak_m=smoothstep(.085,.105,t)*(1.-smoothstep(.74,.78,t-.03*h));
    rgb=mix(rgb,paint,ak_m*no_cockpit);
   }
   // Airline-specific fuselage artwork follows the longitudinal coordinate and cabin datum.
   if(scheme==42){
    float aft=t-.034*h;
    float lower=h+1.32;
    if(op==2){
     float curve=lower-.42*cos(6.3*t)-2.7*smoothstep(.65,.99,t);
     rgb=mix(rgb,paint,1.-smoothstep(-aa,aa,curve));
     rgb=mix(rgb,stripe,band(curve-.14,.08,aa));
    }
    if(op==4){
     float flame=aft+.014*sin(1.32*h);
     rgb=mix(rgb,paint,smoothstep(.731,.749,flame));
     rgb=mix(rgb,stripe,band(flame-.76,.008,.002));
    }
    if(op==23){
     float fan=aft+.01*h*h;
     rgb=mix(rgb,vec3(.0,.48,.59),smoothstep(.62,.85,fan));
     rgb=mix(rgb,vec3(.005,.073,.24),smoothstep(.775,.926,fan));

    }
    if(op==7){
     rgb=mix(rgb,paint,smoothstep(.769,.774,aft));
     rgb=mix(rgb,stripe,band(aft-.766,.004,.001));
    }
    if(op==11||op==31||op==32||op==49){
     float trim=op==32?-.44:op==31?-1.05:op==49?-1.39:-1.13;
     vec3 coat=op==32?vec3(0.,.37,.72):op==49?vec3(.016,.117,.33):paint;
     float edge0=h-trim;
     if(op==11||op==49)edge0-=2.*smoothstep(.72,.93,t);
     float coverage=smoothstep(-aa,aa,edge0);
     rgb=mix(rgb,coat,(op==11||op==49?1.-coverage:coverage)*no_cockpit);
     if(op!=31)rgb=mix(rgb,op==11?vec3(.014):stripe,band(edge0-.09,.089,aa));
    }
    if(op==20||op==21){
     float v=t-.04*h;
     float cell=fract(v*29.);
     float facet=floor(h*1.6)+floor(v*29.)+step(cell,fract(h*1.6));
     vec3 enamel=mix(paint,stripe,.25+.64*fract(facet*.381));
     rgb=mix(rgb,enamel,smoothstep(.625,.91,v));
    }
    if(op==22||op==28||op==63){
     float silk=h+1.56-3.2*smoothstep(.51,.91,t);
     float breadth=smoothstep(.43,.79,t);
     if(op!=22)rgb=mix(rgb,paint,breadth*(1.-smoothstep(-aa,aa,silk)));
     rgb=mix(rgb,op==22?paint:stripe,band(silk,.11+.19*breadth,aa)*(op==22?1.:breadth));
     if(op==63)rgb=mix(rgb,paint,band(h+.53,.108,aa));
    }
    if(op==27){
     float stream=h+1.86-1.56*smoothstep(.14,.36,t)-2.58*smoothstep(.54,.87,t);
     rgb=mix(rgb,paint,1.-smoothstep(-aa,aa,stream));
     rgb=mix(rgb,stripe,band(stream+.27,.14,aa));
    }
    if(op==24){
     rgb=mix(rgb,paint,no_cockpit*(1.-smoothstep(.19,.21,t+.026*h)+smoothstep(.58,.61,aft)));
     rgb=mix(rgb,stripe,band(aft-.57,.023,.003));
    }
    if(op==26){
     rgb=mix(rgb,paint,no_cockpit);
     rgb=mix(rgb,stripe,band(aft-.68,.009,.002));
    }
    if(op==34||op==36||op==50){
     float k=h+1.07-3.7*smoothstep(.58,.92,t);
     vec3 bandcolor=op==34?paint:op==36?stripe:vec3(.73,.012,.025);
     rgb=mix(rgb,bandcolor,(1.-smoothstep(-aa,aa,k))*smoothstep(.43,.67,t));
     if(op==36)rgb=mix(rgb,vec3(.75,.012,.022),band(k-.16,.15,aa)*smoothstep(.44,.69,t));
    }
    if(op==37)rgb=mix(rgb,mix(paint,stripe,smoothstep(.67,.94,t)),smoothstep(.31,.335,t-.07*h));
    if(op==41)rgb=mix(rgb,stripe,smoothstep(.73,.88,aft));
    if(op==42)rgb=mix(rgb,stripe,band(h+.84,.09,aa));
    if(op==45)rgb=mix(rgb,vec3(.60,.64,.68),1.-smoothstep(-1.57,-1.49,h));
    if(op==48){
     rgb=mix(rgb,paint,no_cockpit*smoothstep(-1.42,-1.35,h));
     rgb=mix(rgb,stripe,band(h+1.39,.041,aa));
    }
    if(op==56)rgb=mix(rgb,stripe,band(h+.85,.072,aa)*smoothstep(.45,.73,t));
    if(op==60){
     float gold=h+1.48-2.*smoothstep(.72,.98,t);
     rgb=mix(rgb,paint,no_cockpit*smoothstep(-aa,aa,gold));
     rgb=mix(rgb,stripe,band(gold,.067,aa));
    }
   }
   float rad0=variant_id==2?2.82:3.02;
   float arc0=rad0*atan(h,max(abs(pos.x),.006));
   float span=title_meta.a>.02?title_meta.r*36.:(scheme==8||scheme==26?19.:scheme==21?16.:12.5);
   float z_start=title_meta.a>.02?title_meta.g*24.:8.;
   float arc_c=title_meta.a>.02?(1.+title_meta.b*1.6):2.045;
   float h_title=title_meta.a>.02?(1.4+title_meta.a*3.4):2.41;
   vec2 q=vec2(.5+sign(pos.x)*(z_start+span*.5-z)/span,.5-(arc0-arc_c)/h_title);
   if(op==16){
    // CZ: keep each word clear of door 2. Read the Chinese name from
    // the nose on both sides, flipping the glyph order, never the glyphs.
    float sill=variant_id==2?.0054*z-.047:0.;
    float arc=rad0*atan(h-sill,max(abs(pos.x),.006));
    float door2=variant_id==0?18.849:variant_id==1?17.09:variant_id==2?17.71:18.314;
    vec2 uv_cz;
    if(z<door2){
     // Re-space the six glyphs individually using the source SVG viewBox.
     float cell=(z-(door2-10.29))/1.59;
     int glyph=int(floor(cell));
     float x=pos.x<0.?fract(cell):1.-fract(cell);
     float center=glyph==0?83.:glyph==1?222.:glyph==2?361.:glyph==3?501.:glyph==4?642.:780.;
     uv_cz=vec2(center+(x-.5)*217.,87.-(arc-1.66)*140.);
     if(cell<0. || cell>=6. || abs(x-.5)>.314 || uv_cz.y>163.)uv_cz.x=-20.;
    }else{
     float offset=arc-1.61;
     uv_cz=vec2(427.+(sign(pos.x)*(door2+5.62-z)-.16*offset)*89.,214.-offset*128.);
     if(uv_cz.y<166.)uv_cz.x=-20.;
    }
    q=(vec2(8.,6.)+uv_cz*vec2(752./841.,180./284.))/vec2(768.,192.);
    if(uv_cz.y<0. || uv_cz.y>284.)q.x=-1.;
   }
   if(op==25){
    float u=(z-8.15)/30.4;
    float ink=pos.x<0.?u:(u<.29?.29-u:1.15-u);
    q=vec2(ink,.5-(arc0-.82)/3.45);
    if(u<0. || u>.86)q.x=-1.;
   }
   if(op==18)q=vec2(.5+sign(pos.x)*(15.95-z)/16.2,.5-(arc0-.85)/3.30);
   vec4 badge=texture(operating_logos,(tile0+clamp(q,.01,.99))/8.);
   if(op==60)badge.rgb=vec3(.97,.77,.37);
   if(op==59)badge.rgb=white;
   if(op==37)badge.rgb=vec3(.56,.01,.33);
   if(op==25)badge.rgb=vec3(.006,.119,.228);
   if(op==18){
    vec3 gold=mix(vec3(.28,.136,.02),vec3(.422,.253,.067),smoothstep(-.7,2.6,h));
    badge.rgb=gold;
    vec2 ar=vec2(.5+sign(pos.x)*(26.94-z)/5.46,.5-(arc0-1.54)/1.2);
    rgb=mix(rgb,gold,texture(EK_arabic,ar).a*step(.0,min(ar.x,ar.y))*step(max(ar.x,ar.y),1.));
    vec2 belly=vec2(.5+(z-30.)/19.,.5+pos.x/3.05);
    if(h< -1.8 && min(belly.x,belly.y)>0. && max(belly.x,belly.y)<1.){
     rgb=mix(vec3(.765,.004,.012),white,texture(operating_logos,(tile0+belly)/8.).a);
    }
    float root_m=variant_id==0?50.18:variant_id==1?53.87:variant_id==2?47.65:45.55;
    float ribbon=z-root_m-h*(variant_id==1?1.62:1.34);
    if(t>.63 && h<2.8)rgb=mix(rgb,vec3(.52,.002,.008),smoothstep(-.25,.1,ribbon)*(1.-smoothstep(3.79,3.94,ribbon+.12*h)));
   }
   if(scheme==8||scheme==26||scheme==27||op==32||op==26)badge.rgb=white;
   if(op!=12 && min(q.x,q.y)>.0 && max(q.x,q.y)<1.)rgb=mix(rgb,badge.rgb,badge.a);
  }else if(part==6){
   float rise=texcoord.y;
   float chord=1.-texcoord.x;
   float y_min=variant_id==0?7.31:variant_id==1?7.38:variant_id==2?7.56:6.68;
   float y_max=variant_id==0?17.45:variant_id==1?18.65:variant_id==2?16.83:17.02;
   float fin_h=y_max-y_min;
   float y_norm=clamp((y_max-pos.y)/fin_h,0.,1.);
   float z_tip=variant_id==0?65.5:variant_id==1?72.4:variant_id==2?61.9:61.0;
   float z_root=variant_id==0?58.0:variant_id==1?63.6:variant_id==2?54.8:53.6;
   float z_mid=mix(z_tip,z_root,y_norm);
   bool custom_tail=tail_meta.a>.5;
   float t_mode=custom_tail?tail_meta.r:0.;
   bool no_mirror=custom_tail && tail_meta.g>.5;
   float t_scale=custom_tail?mix(.55,1.25,tail_meta.b):.85;
   float x_dir=no_mirror?(-sign(pos.x)):1.;
   vec2 q;
   if(t_mode>.75){
    float chord_est=mix(.46,.86,y_norm)*fin_h;
    q=vec2(.5+x_dir*(pos.z-z_mid)/(chord_est/t_scale),y_norm);
   }else if(t_mode>.25){
    float box_h=fin_h*.92/t_scale;
    q=vec2(.5+x_dir*(pos.z-z_mid)/box_h,.5+(y_norm-.5)*(fin_h/box_h));
   }else{
    float y_frac=op==38?.44:op==25?.50:op==57?.39:.455;
    float z_c=mix(z_tip,z_root,1.-y_frac);
    float y_c=y_min+y_frac*fin_h;
    float box_s=fin_h*(op==25?.687:.72)/t_scale;
    if(op!=38 && op!=25 && op!=18){
     z_c-=variant_id==0?.16:variant_id==1?.19:.11;
     if(op==57)z_c-=.67;
     if(op==33||op==31||op==53||op==5||op==32||op==21||op==28||op==27||op==24||op==0||op==36||op==54||op==61)box_s*=.82;
     if(op==3||op==62||op==58||op==8||op==55||op==59)box_s*=.78;
     if(op==33||op==53||op==31)z_c+=.15;
     // Fin chords differ at the same normalized height. Keep round badges inside both spars.
     if(variant_id==3){z_c+=.53;box_s*=.85;}
     if(variant_id==2){z_c-=.57;box_s*=.88;}
     if(op==16){box_s*=1.015;z_c+=.12;}
     if(op==1||op==49||op==12||op==4||op==30||op==58||op==0||op==53||op==5||op==61)box_s*=.83;
     if(op==31||op==33||(op==57 && variant_id==3))box_s*=.91;
     if(op==53)z_c-=.38;
    }
    if(op==62||op==55||op==37||op==8||op==3||op==59){
     vec2 local=vec2(pos.z-z_c,y_c-pos.y)/box_s;
     q=vec2(.5)+vec2(x_dir*(.664*local.x-.748*local.y),.748*local.x+.664*local.y);
    }else if(op==25 && pos.x>0.){
     vec2 v=vec2(-(pos.z-z_c)/box_s,(y_c-pos.y)/box_s);
     // Rotate -106 deg in texture space so GBA aligns along starboard leading edge without mirroring.
     q=vec2(.5)+vec2(v.x*(-.2756)+v.y*(.9613),-v.x*(.9613)+v.y*(-.2756));
    }else{
     q=vec2(.5+x_dir*(pos.z-z_c)/box_s,.5+(y_c-pos.y)/box_s);
    }
   }
   if(op==18){
    float root=variant_id==0?52.24:variant_id==1?55.39:variant_id==2?49.58:47.03;
    float tip=variant_id==0?66.61:variant_id==1?73.41:variant_id==2?62.39:61.94;
    q=vec2((pos.z-root)/(tip-root),y_norm);
    if(variant_id==1){
     float offset=.154*smoothstep(.1,.48,y_norm)*(1.-.58*smoothstep(.68,1.,y_norm));
     q.x-=offset*(1.-smoothstep(.52,.77,q.x));
    }
   }
   rgb=paint;
   if(scheme==6)rgb=mix(mix(vec3(.79,.01,.02),white,step(.19,chord)),stripe,step(.34,chord));
   if(scheme==12)rgb=mix(mix(vec3(.006),white,step(.29,chord)),stripe,step(.6,chord));
   if(scheme==14)rgb=mix(paint,stripe,.23+.63*fract(floor(rise*5.)*.32+floor(chord*4.)*.21));
   if(scheme==7||scheme==9||scheme==26)rgb=mix(rgb,stripe,band(chord-.86,.042,.01));
   if(scheme==22)rgb=mix(mix(stripe,white,step(.34,rise)),paint,step(.68,rise));
   vec2 qt=vec2(.02+clamp(q.x,0.,1.)*.96,.035+clamp(q.y,0.,1.)*.945);
   vec4 crest=texture(fleet_fins,(tile0+qt)/8.);
   if(!fin && (op==0||op==1||op==2||op==8||op==20||op==27||op==32||op==42||op==58||op==59||op==62||op==28||op==7||op==23||op==35||op==49||op==37||op==56||op==3||op==22||op==26||op==61))crest.rgb=white;
   if(min(q.x,q.y)>.0 && max(q.x,q.y)<1. && scheme!=6 && scheme!=12 && scheme!=22)rgb=mix(rgb,crest.rgb,crest.a);
  }else{
   if(op==18){
    float cy=variant_id==0?3.009:variant_id==1?2.932:variant_id==2?2.383:2.683;
    vec2 logo=vec2(.5+sign(pos.x)*(texcoord.y-1.86)/1.31,.5-(y-cy)/1.52);
    rgb=mix(white,vec3(.57,.347,.086),texture(EK_calligraphy,logo).a*step(.0,min(logo.x,logo.y))*step(max(logo.x,logo.y),1.));
   }else if(eng_meta.a>.5){rgb=eng_meta.rgb;}
   else{
    rgb=mix(rgb,paint,.94);
    if(scheme==11||scheme==6||scheme==12)rgb=mix(rgb,stripe,.56);
   }
  }
 }
 return rgb;
}
void fragment(){
 if(gear<.015 && (feature==12 || feature==13)) discard;
 if(presence<.9999){
  float sample_id=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
  if(sample_id>presence)discard;
 }
 int op=int(carrier+.5)-20;
 int line=op>=0?12:int(carrier+.5);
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
 float lettering=.0;
 float enamel=0.;
 float grain=texture(noise_map,vec2(z*.19,(y+x)*.31)).y;
 if(cabin_eye>.5 && part==1 && y>deck+1.012 && z>doors.x-1.59 && z<doors.w+3.3)discard;
 if(docking>1.5 && part==1)discard; // passenger camera sees through the interior window apertures
 if(docking>.5 && body.x<0. && abs(z-doors.x)<.739 && y>deck-.34 && y<deck+1.733)discard;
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
   float height=b+.48+.32*(1.-smoothstep(.0,7.,z))-.31*smoothstep(.75,.96,z/full);
   float stripe=max(band(height,.169,aa),band(height-.49,.054,aa));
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
  if(cabin_eye>.5 && row>.5 && centre-doors.x<46. && wr<.0)discard;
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
  lamps+=vec3(1.,.727,.414)*((.36+.64*night)*1.19)*win*(.34+seat*.72);
  // Pilot panes wrap onto the forehead. The A350 has a continuous black mask.
  float ac=model==0?1.166:model==1?1.228:model==2?1.285:1.146;
  float at=model==0?.412:model==1?.365:model==2?.475:.519;
  float base=deck+at+.083*cos(a*3.19)+.104*smoothstep(.77,.991,a);
  float top=base+(model==0?.811:model==1?.79:model==2?.82:.78)+.073*sin(a*3.38)-.047*a;
  float rear=model==0?3.949:model==1?3.72:model==2?3.79:3.477;
  rear+=.124*(top-y-.215);
  float hf=(top-base)*.5;
  vec2 k=vec2(z-rear+1.34,y-(base+top)*.5);
  float mask=rectangle(k,vec2(1.34,hf),model==0?.321:model==1?.154:model==2?.169:.174);
  mask=max(mask,(a-ac)*1.57);
  if(z<5.574){
   float frame=edge(mask-(model==0?.064:model==1?.034:model==2?.037:.047),aa);
   float panel=1.-band(x,.043,aa);
   float mullion=model==3?.606:model==0?.704:.574;
   panel*=1.-band((a-mullion)*1.878-.071*(y-base),model==0?.038:.044,aa);
   if(model!=3)panel*=1.-band(z-(model==0?3.247:model==1?2.418:2.589)+.186*(y-base),.036,aa);
   rgb=mix(rgb,model==3?vec3(.347,.353,.384):vec3(.008,.011,.015),frame);
   float glass=edge(mask+.042,aa)*panel;
   if(z<5.54 && mask<-.041 && panel>.5)discard;
   darken+=.42*edge(rectangle(vec2(z-1.444,b+.884),vec2(.051,.031),.023),aa);
   darken+=.783*band(tile(y,.196),.024,aa)*band(z-1.621+.37*(deck-1.12-y),.023,aa)*band(y-deck+.973,.378,aa);
   float escape=rectangle(vec2(z-4.618,a-.276),vec2(.26,.101),.059);
   darken+=.362*band(escape,.008,aa);
  }
  // Apply fleet wordmarks on the cylindrical sections using measured baseline lengths.
  float len=line==7?14.32:line==4||line==3?14.671:line==6?15.148:line==1?15.76:line==2?13.919:line==5?12.25:model==2?12.116:12.813;
  float ht=line==7?2.22:line==6?1.686:line==1?1.081:line==5?1.60:1.171;
  float cy=(line==7?.668:model==1?1.463:model==0?1.719:1.668);
  float dx=doors.x+(line==7?1.101:1.05);
  // Surface distance around the pressure shell keeps letter weight constant at the shoulder.
  float rad=model==0?3.043:model==1?3.1:model==2?2.82:2.97;
  float arc=rad*atan(b,max(x,.006));
  float centre_arc=rad*asin(clamp(cy/rad,-.979,.979));
  float title_h=ht*inversesqrt(1.-pow(cy/rad,2.))*(cx&&line==0?.907:1.);
  vec2 id=vec2(.5+side*(dx+len*.5-z)/len,.5-(arc-centre_arc)/title_h);
  if(line==12){rgb=fleet_color(rgb,op,part,model,full,y,z,deck,aa,white,UV,body);}else if(line==8){
   // The CI wordmark is applied after the joint livery.
  }else if(line>=8){
   float strip=float(line-8)*512.;
   float len0=line==8?12.68:line==9?12.18:line==10?20.47:6.38;
   float pixels=line==8?137.:line==9?201.:line==10?96.:385.;
   float rise0=line==8?1.611:line==9?1.987:line==10?(model==0?1.978:1.736):1.721;
   float along0=line==8?24.43:line==9?18.653:line==10?18.48:11.36;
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
   // 777-300ER: flag and English between doors 1/2, calligraphy aft of door 2.
   vec2 cn=vec2(.5+side*(doors.y+6.83-z)/11.54,.5-(arc-1.52)/1.36);
   vec2 en=vec2(.5+side*(doors.x+5.87-z)/5.22,.5-(arc-1.22)/.81);
   rgb=ca_flag(rgb,vec2(z-doors.x-1.91,1.22-arc),aa);
   vec2 ink_uv=(vec2(193.,181.)+clamp(cn,.0,1.)*vec2(400.,73.))/vec2(600.,338.);
   float brush=texture(ca_titles,ink_uv).a*step(.0,min(cn.x,cn.y))*step(max(cn.x,cn.y),1.);
   brush=smoothstep(.045,.69,brush);
   rgb=mix(rgb,vec3(.005,.008,.011),brush);
   float alpha=texture(airchina,clamp(en,.0,1.)).a*step(.0,min(en.x,en.y))*step(max(en.x,en.y),1.);
   lettering=max(brush,alpha);
   rgb=mix(rgb,vec3(.008,.012,.015),alpha);
  }else if(line==4){
   // China Eastern's official logotype: red Traditional 中國東方航空 (between doors 1-2) + navy CHINA EASTERN (behind door 2).
   vec2 q4=vec2(.5+side*(19.8-z)/23.1,.5-(arc-1.63)/1.31);
   vec4 badge=texture(operating_logos,(vec2(6.,4.)+clamp(q4,.01,.99))/8.);
   badge.a*=step(.0,min(q4.x,q4.y))*step(max(q4.x,q4.y),1.);
   rgb=mix(rgb,badge.rgb,badge.a);
  }else if(line==5)rgb=paint_on(rgb,printmark(id,vec4(1129.,970.,910.,118.)));
  else if(line==6)rgb=paint_on(rgb,printmark(id,vec4(4.,438.,2041.,232.)));
  else rgb=paint_on(rgb,icon(id,vec4(523.,.0,1510.,185.)));
  if(line==8){
   float seal_s=side<0.?33.103:19.955;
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
  if(line>=8&&line<12&&line!=8&&line!=10){
   vec2 reg0=vec2(.5+side*(doors.w-2.087-z)/1.712,.5-(b+.376)/.261);
   vec4 col=texture(pacific,(vec2(525.,float(line-8)*512.+420.)+clamp(reg0,.0,1.)*vec2(543.,72.))/2048.);
   rgb=mix(rgb,col.rgb,col.a*step(.0,min(reg0.x,reg0.y))*step(max(reg0.x,reg0.y),1.));
  }else if(line<8)rgb=paint_on(rgb,printmark(vec2(.5+side*(doors.w-2.087-z)/1.553,.5-(b+.107)/.274),vec4(index+vec2(1143.,1121.),373.,76.)));

  if(edition>.5&&edition<2.5){
   rgb=nickel(landscape,ray.y,local_n.y);
   float bezel=band(door,.061,aa);
   rgb*=1.-.44*bezel;
   float handle=rectangle(vec2(margin,b-.52),vec2(.11,.022),.014);
   rgb=mix(rgb,vec3(.042,.05,.055),edge(handle,aa));
   float port=band(wr,.014,aa)*row;
   rgb+=vec3(.24)*port;
   enamel=max(chrome_title(side,z,arc),.72*band(door,.026,aa));
   lettering=0.;
  }else{
   if(edition==3.)rgb=vec3(.832,.865,.897);
   rgb=festival(rgb,z,full,arc,rad,side);
  }
  if(line==8){
   bool co=edition==3.;
   vec2 qci=vec2(.5+side*((co?12.77:26.53)-z)/(co?10.06:12.13),.5-(arc-(co?-.208:1.639))/(co?1.035:1.382));
   float inkci=title_ink(word_ci,vec4(114.,68.,386.,41.),qci);
   rgb=mix(rgb,vec3(.008,.017,.102),inkci);
  }else if(op==12){
   // The second door is centred in the space between the two words on both sides.
   float offset_br=side*(doors.y-z);
   bool eva=offset_br<0.;
   float span_br=(model==1?5.49:5.04)*(eva?1.:.916);
   vec2 qbr=vec2(eva?1.+(offset_br+.849)/span_br:(offset_br-.849)/span_br,.5-(arc-1.86)/(model==1?1.75:1.59));
   vec4 crop_br=eva?vec4(.0,94.,162.,45.):vec4(177.,94.,149.,45.);
   rgb=mix(rgb,vec3(.002,.225,.067),title_ink(word_br,crop_br,qbr));
  }
  if(edition>=21.)rgb=kai_body(z,b,arc,side,full,false);
  if(edition==21.){
   float station=model==1?5.02:4.22;
   float mark_y=b-(model==1?.431:.713)+1.012;
   vec2 symbol=vec2(.5+(station-z)/1.391,.5-mark_y/1.397);
   rgb=mix(rgb,vec3(.99),printmark(symbol,vec4(6.,6.,241.,287.)).a);
  }
  float facing=sat(.5+.5*local_n.y);
  darken+=.105*(1.-facing)*sat(1.-abs(z/full-.46)*8.);
  darken+=.126*sat(-local_n.y)+.082*sat(-local_n.y)*band(z-32.,9.,10.);
  rgb*=1.-min(.861,darken);
  float cockpit=step(z,5.54)*window;
  lamps+=cockpit*vec3(.054,.082,.096);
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
  if(line==12){rgb=fleet_color(white,op,part,model,full,y,z,deck,aa,white,UV,body);}else if(line==4){rgb=fleet_color(white,38,part,model,full,y,z,deck,aa,white,UV,body);}else if(line>=8){
   vec2 uv0=vec2(.5+(along-(.146+.507*rise))/(.272+.364*rise),rise);
   if(line==8)uv0=vec2(.5+(along-.479)/.468,(rise-.415)/.533);
   if(line==9)uv0=vec2(.5-(along-.332)/.391,(rise-.128)/.654);
   if(line==10)uv0=vec2(.5+(along-(model==0?.492:.481)-(model==0?.092:.116)*(rise-.223))/(model==0?.411:.381),(rise-(model==0?.211:.236))/(model==0?.708:.693));
   if(line==11){
    float cy_fin=model==0?12.38:model==1?13.015:model==2?12.195:11.85;
    float cz_fin=model==0?61.75:model==1?68.:model==2?58.35:57.30;
    vec2 offset=vec2(z-cz_fin,cy_fin-y);
    uv0=vec2(.48,.49)+vec2(-sign(body.x)*(.69*offset.x-.724*offset.y)/8.8,(.724*offset.x+.69*offset.y)/5.36);
   }
   vec4 decal=texture(pacific,(vec2(2.,float(line-8)*512.+2.)+clamp(uv0,.0,1.)*vec2(504.))/2048.);
   rgb=decal.rgb;
   if(line==11){
    vec3 blue=vec3(.009,.034,.226);
    rgb=mix(blue,vec3(.001,.42,.71),1.-smoothstep(.045,.064,UV.x));
    float lettering_mask=step(.0,min(uv0.x,uv0.y))*step(uv0.x,.856)*step(uv0.y,1.);
    rgb=mix(rgb,white,smoothstep(.20,.90,decal.r)*lettering_mask);
   }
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
  if(edition==21.){
   float stripe=smoothstep(.284,.296,rise)*(1.-smoothstep(.841,.852,rise));
   rgb=mix(white,vec3(.002,.121,.139),stripe);
   rgb=mix(rgb,red,1.-smoothstep(.016,.024,abs(rise-.859)));
   rgb=mix(rgb,white,sat(art.r*art.a));
  }else if(edition>22.)rgb=kai_fin(st);
  else if(edition>21.)rgb=kai_fin(vec2(.5+(along-.453)/.537,(rise-.078)/.824));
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
   if(op>=0){
    ivec2 wslot=ivec2(op%8,op/8);
    vec4 wmeta=texelFetch(fleet_fins,wslot*256+ivec2(35,3),0);
    if(wmeta.a>.5)ground=wmeta.rgb;
   }
   if(line==8){
    ground=mix(vec3(.014,.033,.134),vec3(.377,.398,.716),smoothstep(8.467,8.612,body.y));
    ground=mix(ground,white,smoothstep(9.121,9.346,body.y));
   }
   if(line==9)ground=vec3(.087,.052,.028);
   if(line==10||line==11)ground=vec3(.006,.037,.154);
   if(edition>22.5)ground=vec3(.483,.004,.022);
   float leading=1.-smoothstep(.031,.067,t);
   vec3 colour=mix(ground,vec3(.597,.645,.66),leading);
   if(cx&&model==0){
    float side=sign(body.x);
    float inward=step(.0,local_n.y-.51*side*local_n.x);
    vec2 q=vec2(.5+(44.544-z)/1.841,.5-(body.y-8.618)/1.649);
    vec4 stamp=printmark(q,vec4(6.,6.,241.,287.));
    colour=mix(colour,white,stamp.a*inward);
   }
   if(op==18){
    vec2 tip_logo=vec2(.5+sign(body.x)*(44.03-z)/.69,.5-(y-8.48)/.76);
    colour=mix(ground,white,texture(EK_calligraphy,tip_logo).a*step(.0,min(tip_logo.x,tip_logo.y))*step(max(tip_logo.x,tip_logo.y),1.));
   }
   rgb=mix(rgb,colour,area);
  }

 }else if(part==5){metal=.874;spec=.246;glint=.286;
 }else if(part==7){
  rgb=cx?vec3(.647,.798,.829):line==2?vec3(.009,.027,.127):white;
  if(op>=0)rgb=fleet_color(rgb,op,part,model,full,y,z,deck,aa,white,UV,body);
  if(edition>21.)rgb=white;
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
 if(edition>.5&&edition<2.5&&(part==1||part==6||part==7)){
  if(part==6){
   vec2 q=vec2((UV.x-.48)*(.76+.88*UV.y),UV.y-.47);
   float stripe=abs(q.x-.32*q.y+sign(q.y)*.099);
   enamel=(1.-smoothstep(.094,.103,stripe))*smoothstep(.011,.025,abs(q.y))*(1.-smoothstep(.248,.266,abs(q.y)));
   vec2 star=abs(q+vec2(.235,.023));
   enamel=max(enamel,1.-smoothstep(.27,.32,sqrt(star.x)+sqrt(star.y)));
   rgb=nickel(landscape,ray.y,.33+.63*UV.y);
  }
  if(part==7)rgb=nickel(landscape,ray.y,local_n.y)*(1.-min(.75,darken));
  float enamel_mask=enamel*(1.-window);
  rgb=mix(rgb,vec3(.97),enamel_mask);
  metal=mix(.61,.052,enamel_mask);spec=mix(.208,.46,enamel_mask);cc=.56;
  lamps+=(1.-.92*night)*(1.-window)*(rgb*.31+vec3(.41,.428,.446)*enamel_mask);
 }
 // Clear lacquer: preserve pigment while the horizon moves over the curved skin.
 if(part==1||part==6||part==7){
  float coated=(edition>.5 && edition<2.5)?0.:1.-window;
  float sheen=pow(max(.0,1.-abs(dot(n,eye))),2.);
  float rim=exp2(-abs(ray.y-.047)*12.);
  float hv=smoothstep(-.20,.23,ray.y);
  vec3 env=landscape*(.046+.141*sheen)+vec3(.042,.053,.067)*rim;
  // Diffuse falloff on the belly and a soft reflected sky edge at grazing angles.
  float wrap=smoothstep(-.72,.54,n.y);
  float sky_edge=ray.y-.53+.086*ray.x-.062*ray.z;
  float width=.106+min(.38,fwidth(ray.y));
  env+=vec3(.075,.085,.107)*exp2(-sky_edge*sky_edge/(width*width))*(.106/width)*(.57+sheen);
  rgb*=1.-coated*(.081+.116*(1.-hv)+.172*(1.-wrap));
  lamps+=coated*env*(1.-.91*night);
  spec=mix(spec,.256+.026*grain-.031*sheen,coated);
  cc=mix(cc,.49,coated);
  metal=mix(metal,.028,coated);
  if(part==6){
   float u=UV.x;
   float v=UV.y;
   float hinge=.688+.146*v;
   float joint=abs(u-hinge);
   float rib=abs(fract(v*8.+.13)-.5);
   float line_width=max(.0012,fwidth(u));
   float strip=1.-smoothstep(.006,.009+line_width,joint);
   float gap=1.-smoothstep(.0005,.002+line_width,joint);
   float lock=strip*(1.-smoothstep(.045,.107,rib));
   float trim=(1.-smoothstep(.008,.022,u))*(1.-smoothstep(.7,.95,v));
   rgb=mix(rgb,vec3(.42,.469,.502),trim*.71);
   rgb*=1.-.19*strip-.39*gap-.12*lock-.19*smoothstep(.877,1.,v);
   rgb*=1.-.16*(1.-smoothstep(.003,.018,rib))*smoothstep(hinge,.93,u);
   rgb+=vec3(.056)*band(u-hinge-.008,.002,line_width);
   spec-=.085*trim;
  }
 }
 if(feature==13)rgb=tyre_finish(UV,body.z);
 ALBEDO=rgb*(.985+.033*grain);
 ROUGHNESS=spec+.021*(grain-.49);
 METALLIC=metal;
 CLEARCOAT_ROUGHNESS=.267;
 SPECULAR=mix(.41,.12,lettering);
 ROUGHNESS=mix(ROUGHNESS,.49,lettering);
 CLEARCOAT=cc*(1.-lettering*.8);
 EMISSION=lamps+landscape*glint*(.817*fres+.044)*(.813+.19*warmth)*(1.-.887*night);
}
