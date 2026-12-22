shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D satin : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hall : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D brand_logo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform mat4 to_cabin;
uniform vec3 mood_color : source_color;
uniform vec3 accent_color : source_color;
uniform float grade;
uniform bool narrow_liner=false;
uniform bool apron_door=false;
uniform float upper_level=0.;
uniform float upper_span=0.;
uniform sampler2D divider : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float collection=-1.;
varying vec3 pos;
varying vec3 at;
varying flat vec3 span;
varying flat vec4 props;
varying vec3 axis;

void vertex(){
 props=INSTANCE_CUSTOM;
 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 // Support loops on the shared upholstery mesh. Shape and shade in metres.
 if(UV2.x>3.5){
  float r=min(.055,min(span.x,min(span.y,span.z))*.43);
  vec3 dir=normalize(sign(VERTEX)*max(abs(VERTEX)-.34,vec3(0.)));
  VERTEX=(sign(VERTEX)*(span*.5-r)+dir*r)/span;
  NORMAL=normalize(dir*span);
 }
 at=VERTEX*span;
 pos=(to_cabin*MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 axis=normalize(mat3(to_cabin)*MODEL_NORMAL_MATRIX*NORMAL);
}

float hash21(vec2 p){
 p=fract(p*vec2(123.34,456.21));
 p+=dot(p,p+45.32);
 return fract(p.x*p.y);
}
float noise2(vec2 p){
 vec2 i=floor(p);
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.,1.)),f.x),f.y);
}
float stripe(float x,float w){
 float a=max(.0001,fwidth(x)*.64);
 return 1.-smoothstep(w-a,w+a,abs(x));
}
float repeat_line(float x,float w){
 float a=max(.0001,fwidth(x)*.64);
 return (1.-smoothstep(w-a,w+a,abs(fract(x+.5)-.5)))*(1.-smoothstep(.22,.6,a));
}

// Seatback welcome screen: a dark moving-map canvas, an ivory brand card
// carrying the operator's wordmark, and a thin boarding-progress line.
vec3 screen_ui(vec2 uv){
 vec3 accent=accent_color;
 vec3 deep=mix(vec3(.010,.017,.024),accent*.085,.6);
 vec3 col=deep;
 col+=accent*.075*exp(-5.*length((uv-vec2(.5,.86))*vec2(1.35,1.)));
 // three faint route arcs over the map
 for(int i=0;i<3;i++){
  float k=float(i);
  vec2 c0=vec2(.5+.02*k,.44-.10*k);
  float arc=abs(length((uv-c0)*vec2(1.,1.55))-(.30+.10*k));
  col+=accent*(1.-smoothstep(0.,.0045,arc))*.09;
 }
 // rounded ivory card
 vec2 c=uv-vec2(.5,.635);
 vec2 hs=vec2(.365,.235);
 vec2 q=abs(c)-hs;
 float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-.045;
 float aa=max(.0016,fwidth(uv.x)*.7);
 float card=1.-smoothstep(-aa,aa,d);
 col*=1.-.38*(1.-smoothstep(0.,.06,d))*step(0.,d);
  vec3 paper=vec3(.82,.79,.72);
 col=mix(col,paper,card);
 vec2 lu=(uv-vec2(.5,.635))/vec2(.300,.166)*.5+.5;
 if(lu.x>0.&&lu.x<1.&&lu.y>0.&&lu.y<1.){
  vec4 lg=texture(brand_logo,lu);
  col=mix(col,lg.rgb*.94,lg.a*card);
 }
 // header accent rule
 float rule_y=abs(uv.y-.930);
 float rule_x=abs(uv.x-.5);
 float line=(1.-smoothstep(.0015,.0035,rule_y))*(1.-smoothstep(.39,.40,rule_x));
 col=mix(col,accent*1.25,line*.85);
 // boarding progress track with an aircraft dot
 float by=.058;
 float tr=(1.-smoothstep(.004,.007,abs(uv.y-by)))*step(.12,uv.x)*step(uv.x,.88);
 col=mix(col,vec3(.18,.21,.22),tr);
 float fl=(1.-smoothstep(.004,.007,abs(uv.y-by)))*step(.12,uv.x)*step(uv.x,.65);
 col=mix(col,accent*1.25,fl);
 float dot=1.-smoothstep(.008,.012,length((uv-vec2(.665,by))*vec2(1.55,1.)));
 col=mix(col,vec3(1.,.95,.84),dot*.92);
 // seat the image into the bezel
 vec2 e=min(uv,1.-uv);
 col*=.80+.20*smoothstep(0.,.055,min(e.x,e.y));
 return col;
}

void fragment(){
 // Hide only the cabin dressing outside the pressure hull when viewed from
 // the apron. Keep the bridge and mobile step geometry on the port side.
 if(apron_door){
  vec3 eye=(to_cabin*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
  // L1 is the only opening onto the stairs. In particular a camera
  // looking aft from the platform must not see the scaled window liners.
  float hull=narrow_liner?1.88:2.86;
  if(eye.x< -hull && pos.x> -hull-.48 && abs(pos.z)>1.1){
   float t=clamp((-hull-eye.x)/max(.001,pos.x-eye.x),0.,1.);
   vec3 hit=mix(eye,pos,t);
   if(abs(hit.z)>.82 || hit.y<-.05 || hit.y>2.13 || pos.x< -hull+.48)discard;
  }
 }
 if(narrow_liner && pos.x> -1.89 && pos.z> -1.26){
  vec3 cam=(to_cabin*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
  bool doorway=cam.x<0. && abs(cam.z)<1.37 && cam.y>.0 && cam.y<2.49;
  if(!doorway && (abs(cam.x)>2.19 || cam.y<-.15 || cam.y>2.55 || cam.z< -1.44)){
   if(length(vec2(pos.x,(pos.y-.44)*.96))>1.626 || pos.z>24.)discard;
  }
 }
 vec3 n=normalize(axis);
 vec3 a=abs(n);
 vec3 base=COLOR.rgb;
 float id=props.x;
 float rough=abs(props.y);
 float metal=0.;
 vec3 glow=vec3(0.);
 vec2 uv=a.y>.65?pos.xz:(a.x>.65?pos.zy:pos.xy);
 float grain=texture(satin,uv*1.42).g-.5;
 float x=abs(pos.x);
 float z=pos.z;
 float h=pos.y-grade*min(z+1.5,0.);
 // The upper cabin has a separate lighting datum. Keep the shared
 // stair opening continuous instead of applying the floor shadow to it.
 bool upper=upper_level>1. && h>=upper_level-.12 && z>6.66;
 if(upper)h-=upper_level;

 if(id>3.5 && id<4.5){
  // Sidewall window sheet: oval bezel around the aperture; the front
  // windows are cut through so the parked airframe stays visible, the aft
  // windows carry a lowered roller shade with soft pleats.
  vec2 q=at.zy;
  vec2 corner=abs(q)-vec2(.031,.082);
  float d=length(max(corner,vec2(0.)))+min(max(corner.x,corner.y),0.)-.121;
  float blind=step(.005,props.w);
  if(d<0. && blind<.5){discard;}
  float lip=1.-smoothstep(.0,.058,d);
  base=mix(base,base*vec3(.86,.84,.79),lip*.85);
  float ring=1.-smoothstep(.0,.020,d);
  float shade=1.-.30*ring;
  if(d<0.){
   float pl=.5+.5*cos(q.y*300.+sin(q.x*120.)*.45);
   vec3 sh=mix(vec3(.54,.525,.475),vec3(.70,.675,.615),pl);
   sh*=.80+.20*smoothstep(.0,.10,-d);
   base=sh*shade;
   rough=.86;
  }else{
   base*=shade;
   base+=vec3(.035,.032,.026)*(1.-smoothstep(.0,.009,d));
  }
 }else if(id>8.5){
  // Inflight entertainment display (texture v is top-down, screen v bottom-up).
  vec2 suv=vec2(.5+sign(axis.z)*at.x/span.x,.5-at.y/span.y);
  if(collection>=.0){
   vec2 frame=vec2(clamp(suv.x,.0,1.),(collection+clamp(suv.y,.034,.962))/14.);
   vec4 ink=texture(divider,frame);
   glow=mix(mood_color,ink.rgb,ink.a)*.74;
  }else glow=screen_ui(suv)*.99;
  base=vec3(.007,.013,.019);
  rough=.17;
 }else if(id>7.5){
  // Rubber tread on the bridge.
  vec2 t=uv*vec2(29.,36.);
  t.x+=floor(t.y)*.5;
  float stud=length(fract(t)-.5);
  float fade=1.-smoothstep(.2,.53,fwidth(t.x));
  base*=1.+grain*.58+fade*(.14-.38*smoothstep(.29,.33,stud));
  rough=.73;
 }else if(id>6.5){
  // Upholstery: fine two-tone weave, accent piping on the main panels,
  // and a tighter grain for the leather headrest covers.
  float yarn=repeat_line((uv.x+.30*uv.y)*330.,.13);
  float weft=repeat_line((uv.y-.26*uv.x)*235.,.17);
  float rib=repeat_line((uv.x+uv.y*.08)*64.,.15);
  float blot=texture(satin,uv*3.3).g-.5;
  base*=.955+.10*blot+.032*yarn-.022*weft;
  float piping=min(span.x*.5-abs(at.x),span.y*.5-abs(at.y));
  float seam=stripe(piping-.020,.0017);
  if(span.x>.20 && span.y>.075 && span.z>.018){
   base=mix(base,base*.42+accent_color*.72+vec3(.04,.036,.026),seam*.42);
   base*=1.-.20*stripe(piping-.024,.0020);
  }
  if(span.x<.27 && span.y<.14 && span.z<.045){
   // leather headrest cover: fine pebble grain, no woven rib
   base*=.94+.10*texture(satin,uv*8.5).g+.012*yarn;
   rough=.70;
  }else{
   base*=.97+.045*rib;
   rough=.92;
  }
  base*=1.+.05*smoothstep(.6,.95,abs(n.y));
 }else if(id>4.5 && id<5.5){
  // Brushed metal: latches, pulls, seat tracks, trim lines.
  float br=repeat_line((at.x+at.z)*130.+at.y*7.,.20);
  base*=.93+.09*br+.16*grain;
  metal=.58;
  rough=.34+.10*grain;
 }else if(id>2.5 && id<3.5){
  // Walnut and champagne-wood trim.
  float g1=sin((uv.x*80.+uv.y*11.)+sin(uv.y*300.)*.8);
  float g2=texture(satin,uv*vec2(5.,38.)).g-.5;
  base*=.88+.09*g1+.16*g2;
  rough=.46;
 }else if(id>1.5 && id<2.5){
  // Woven carpet: low-contrast fibre and a faint jacquard diamond.
  float blot=texture(satin,uv*2.4).g-.5;
  float weave=repeat_line((uv.x+uv.y*.4)*116.,.22);
  float weft=repeat_line((uv.y-.35*uv.x)*152.,.20);
  base*=.88+.10*blot+.075*weave-.05*weft+.07*grain;
  float dia=abs(fract((uv.x+uv.y)*2.2)-.5)+abs(fract((uv.x-uv.y)*2.2)-.5);
  base*=.97+.05*smoothstep(.32,.48,dia);
  rough=.96;
 }else if(id>5.5 && id<6.5){
  // Moulded panels, seat shells and tray tables.
  float pn=texture(satin,uv*2.6).g-.5;
  base*=.95+.09*pn+.05*grain;
  rough=.60+.10*abs(grain);
  if(span.x>.40 && span.x<.50 && span.y>.68 && span.y<.84 && span.z<.08){
   // seatback shell: soft centre ridge and shoulder falloff
   base*=.86+.14*smoothstep(-.36,.34,at.y);
   base*=1.+.10*exp(-pow(abs(at.x)/.16,2.));
   rough=.48;
  }
  if(span.x>.31 && span.x<.36 && span.y>.19 && span.y<.25 && span.z<.035){
   // folded tray table: fine ribbed face
   base*=.94+.08*repeat_line(at.y*150.,.20)+.04*repeat_line(at.x*210.,.2);
   rough=.56;
  }
  if(span.z>1.0 && h>1.75 && h<2.2){
   // bin faces pick up a gentle falloff under the cove
   base*=1.-.10*smoothstep(1.9,2.11,h);
  }
 }else{
  // Default / emissive optics: keep the micro texture quiet.
  base*=.94+.10*grain;
  rough=.60;
 }

 // Warm indirect fill from the two ceiling coves and the PSU strip, a
 // little daylight near the front open windows, and restrained shadowing
 // under the bins and seat cushions.
 vec3 bounce=vec3(.085,.082,.078);
 if(z>-.94 && pos.x>(narrow_liner?-1.92:-2.92)){
  float roof=smoothstep(1.74,2.20,h);
  float wall=upper?upper_span:(narrow_liner?1.84:2.815);
  float strip_x=upper?wall-.844:(narrow_liner?.86:1.35);
  float cove=exp(-6.5*abs(x-strip_x));
  float inner=exp(-8.*abs(x-.60));
  float sidefill=smoothstep(wall-1.22,wall-.13,x);
  float radius=abs(x-(upper?wall-.221:wall-.37));
  float sill=exp(-4.2*radius-5.*abs(h-1.62));
  float longitudinal=cos((z-1.35)*3.653);
  float pool=.5+.5*longitudinal;
  float shaft=exp(-1.42*abs(x-.31))*pool*pool;
  bounce+=vec3(.25,.19,.127)*sill;
  bounce+=vec3(.161,.142,.112)*shaft*(.44+.56*roof);
  bounce+=mood_color*(.068*roof+.055*sidefill)*(.6+.4*pool);
  base*=1.-.128*sidefill*exp(-8.*abs(h-1.54));
  bounce+=vec3(.140,.126,.106)*(.55+.45*smoothstep(.4,1.4,h));
  bounce+=vec3(.253,.209,.157)*roof*cove;
  bounce+=mood_color*.10*roof*(.55+.9*inner);
  bounce+=vec3(.055,.065,.075)*sidefill*smoothstep(.55,1.6,h);
  bounce+=vec3(.05,.045,.035)*exp(-2.5*abs(x-1.35))*smoothstep(1.5,1.9,h);
  bounce+=vec3(.06,.075,.085)*sidefill*exp(-5.5*abs(h-1.0));
  base*=.74+.26*smoothstep(.05,.8,h);
  base*=.86+.14*smoothstep(.02,.28,h);
 }else{
  bounce+=vec3(.075,.076,.078)+vec3(.14,.13,.115)*exp(-2.*abs(x-5.4));
 }
 float e=props.w;
 if(id<8.5){
  glow+=base*(1.09*e+1.12*bounce*(1.-.42*metal));
 }
 ALBEDO=base*(1.-min(e,.87));
 EMISSION=glow;
 ROUGHNESS=rough;
 METALLIC=metal;
 SPECULAR=.36;
}
