shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 fabric : source_color;
uniform vec3 cap : source_color;
uniform vec3 rim : source_color;
uniform vec3 shell : source_color;
uniform vec3 belt : source_color;
uniform sampler2D weave : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D emblem : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D motifs : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float theme=-1.;
uniform sampler2D cover : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool premium=false;
uniform bool value_service=false;
// Index is local to a single material/batch. Keep empty seats at rest.
uniform int seated_index=-1;
uniform int released_index=-1;
uniform float load_factor=0.;
uniform float recovery=0.;
varying float impression;
varying flat float occupied;
varying vec3 local_ray;
varying vec3 local_up;
uniform sampler2D inserts : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying flat int kind;
varying vec3 p;
varying flat float variation;
uniform vec3 cove_tint : source_color = vec3(1.);
varying flat vec2 window_light;
void vertex(){
 kind=int(UV2.x+.5);
 variation=mod(INSTANCE_CUSTOM.x,2.);
 window_light=vec2(INSTANCE_CUSTOM.w>.5?1.:-1.,fract(INSTANCE_CUSTOM.w)/.39);
 float load0=INSTANCE_CUSTOM.x>1.5?1.0:0.0;
 if(INSTANCE_ID==seated_index)load0=load_factor;
 else if(INSTANCE_ID==released_index)load0=recovery;
 impression=0.;
 occupied=load0;
 local_up=normalize(MODELVIEW_MATRIX[1].xyz);
 local_ray=normalize(MODELVIEW_MATRIX[0].xyz);
 if(value_service&&premium&&(kind==14||kind==34||kind==36||kind==35||(kind==24&&VERTEX.y<.46)||(kind==5&&VERTEX.y<.2&&VERTEX.z<-.37))){
  VERTEX=vec3(0.,.48,.0);
 }
 if(kind>40){
  kind-=40;
  if(INSTANCE_CUSTOM.y>.5)VERTEX=vec3(0.,.48,.0);
 }else if(!premium&&VERTEX.x<-.212){
  VERTEX.x+=.24-INSTANCE_CUSTOM.z;
 }
 if(kind==29&&(value_service||variation>.65))VERTEX=vec3(0.,.48,.0);
 if(kind>=30&&kind<40){
  kind=kind==34?14:kind-30;
  if(INSTANCE_CUSTOM.y<.5)VERTEX=vec3(0.,.48,.0);
 }else if(premium&&VERTEX.x>.2675&&INSTANCE_CUSTOM.w<.5&&kind!=13){
  VERTEX.x=-VERTEX.x;
  NORMAL.x=-NORMAL.x;
 }
 p=VERTEX;
 if(kind==19 || kind==20 || kind==21){
  // The adjustable cradle slides up behind the skull. The textile retains
  // its original UV datum so the stitched trim follows the stretched foam.
  VERTEX.y+=.042+.098*load0;
  VERTEX.z-=kind==20?.041:(kind==19?.021:.026);
  if(kind==20 && load0>.0001){
   vec2 q=(p.xy-vec2(.0,1.188))/vec2(.084,.099);
   float d=dot(q,q);
   float bowl=exp(-d*.86);
   float press=.049*load0*bowl;
   float lip=.006*load0*exp(-pow(abs(d-1.56)*1.73,2.));
   float fold=.0026*load0*sin(q.x*15.+q.y*4.)*exp(-abs(d-1.35)*2.);
   VERTEX.z+=press-lip+fold;
   VERTEX.y-=.016*load0*exp(-q.x*q.x*1.47)*smoothstep(1.165,1.248,p.y);
   VERTEX.x+=.004*load0*q.x*bowl;
   vec2 grad=-1.72*press*q/vec2(.084,.099);
   NORMAL=normalize(vec3(NORMAL.xy-NORMAL.z*grad,NORMAL.z));
   impression=bowl*load0;
  }
  if(kind==19)VERTEX.x+=sign(VERTEX.x)*load0*.006;
 }else if(load0>.0001){
  if(kind==1 || kind==7 || (kind==6 && abs(p.x)<.077 && p.y<.59)){
   vec2 q=vec2(p.x/.151,(p.z+.025)/.177);
   VERTEX.y-=.033*load0*exp(-dot(q,q))*smoothstep(.4,.51,p.y);
  }else if(kind==2 || kind==28 || kind==29){
   vec2 q=vec2(p.x/.187,(p.y-.918)/.296);
   VERTEX.z+=load0*(kind==29?.102:.046)*exp(-dot(q,q));
   if(kind==29)VERTEX.z+=.056*load0;
  }
 }
}
float thread(float x,float w){
 return 1.-smoothstep(w,w+max(fwidth(x),.00028),abs(x));
}
vec3 embroidered(vec2 q){
 vec2 tile=vec2(mod(theme,2.),floor((theme-10.)*.5));
 return texture(cover,(tile+clamp(q,.038,.962))*.5).rgb;
}
void fragment(){
 vec2 f=vec2(p.x,p.y+p.z*.25);
 float dx=abs(p.x);
 vec3 color=fabric*(.963+.08*variation);
 vec3 glow=vec3(0.);
 float metal=.0;
 float rough=.68;
 float grain=texture(weave,f*7.).g-.5;
 if(kind==1||kind==2||kind==18||kind==19||kind==21||kind==20){
  vec2 q=kind==1?vec2(p.x,p.z):f;
  float micro=sin(q.x*1590.+2.*sin(q.y*153.))*sin(q.y*1410.);
  float fade=1.-smoothstep(.00036,.0024,fwidth(q.x)+fwidth(q.y));
  if(kind==2||kind==1){
   float hem=dx-(kind==2?.119+.016*smoothstep(.72,1.,p.y):.142);
   float mid=1.-smoothstep(-.002,.002,hem);
   vec2 twill=vec2(q.x+q.y*.47,q.y-q.x*.47)*(premium?19.:43.);
   float jac=cos(twill.x*6.283)*cos(twill.y*6.283);
   float dim=1.-smoothstep(.1,.69,fwidth(twill.x));
   color*=mix(.65,1.05+dim*(premium?.055:.081)*jac,mid);
   color*=1.-.51*exp(-abs(hem)*214.);
   color+=mix(fabric,rim,.38)*thread(hem-.004,.00064)*.47*smoothstep(.26,.5,fract(q.y*168.));
   if(kind==2){
    float tuck=p.y-.706+.008*cos(p.x*25.);
    color*=1.-.34*exp(-abs(tuck)*220.)*mid;
    color*=.59+.41*smoothstep(.513,.625,p.y)*(1.-smoothstep(.927,1.046,p.y));
    if(premium&&!value_service){
     vec2 edge=abs(fract(twill)-.5);
     color*=1.-dim*.24*exp(-min(edge.x,edge.y)*22.)*mid;
    }
   }else color*=.52+.48*smoothstep(.388,.52,p.y);
  }else if(kind==20){
   color=cap;
   if(value_service)color=mix(fabric,cap,.62);
   if(theme>=0.)color=mix(fabric,embroidered(vec2(.5+p.x/.25,(1.251-p.y)/.229)),.91)*.8;
   if(impression>.0001){
    vec2 q=(p.xy-vec2(.0,1.188))/vec2(.084,.099);
    float r=length(q);
    float az=atan(q.y,q.x);
    float tucks=sin(az*14.+r*3.)*.55+sin(az*21.-r*2.)*.45;
    float rim_weight=exp(-18.*(r-1.)*(r-1.))*min(1.,impression*3.1);
    color*=1.-.43*impression+(.047+.105*tucks)*rim_weight;
   }
   float welt=p.y-1.047-.006*pow(dx*7.,2.);
   color*=1.-.26*thread(welt,.0009)-.22*smoothstep(.095,.13,dx);
   color+=rim*.24*thread(welt+.003,.0008)*step(.42,fract(155.*p.x));
  }else{
   color=mix(fabric,vec3(.013,.016,.021),.34)*(.72+.28*smoothstep(.102,.15,dx));
   color+=rim*thread(dx-.161,.00085)*step(.41,fract(p.y*129.))*.23;
  }
  color*=1.+.16*grain+.071*micro*fade;
  rough=premium?.46:.74;
 }else if(kind==3||kind==10||kind==25){
  color=shell*(kind==10?1.22:kind==25?.53:1.);
  if(kind==10){
   color=mix(color,vec3(.585,.58,.536),.54);
   color*=.93+.07*smoothstep(.0,.08,min(UV.x,1.-UV.x));
  }
  rough=.41;
 }else if(kind==5){color=vec3(.014,.019,.026);rough=.41;}
 else if(kind==6){color=vec3(.41,.432,.439);metal=.72;rough=.28;}
 else if(kind==7){color=belt*(.84+.14*grain);rough=.74;}
 else if(kind==8){color=mix(rim,vec3(.683,.48,.254),premium?.87:.21);rough=.31;metal=.48;}
 else if(kind==9){color=vec3(.64,.047,.02);}
 else if(kind==11||kind==22){
  vec2 tex=vec2(UV.x,(clamp(UV.y,.006,.994)+(kind==11?0.:1.))*.5);
  vec3 ink=texture(inserts,tex,-.3).rgb;
  if(kind==11){
   glow=ink*.82;
   color=vec3(.013,.017,.024);
   rough=.18;
  }else color=ink*.81;
 }else if(kind==28){
  float hem=abs(UV.x-.5)-.406;
  float warp=sin(UV.y*339.+sin(UV.x*174.)*.6);
  float gauze=sin(UV.x*502.)*warp*(1.-smoothstep(.002,.014,fwidth(UV.x)));
  vec2 stitch=fract(vec2(UV.x*7.+UV.y*10.,UV.y*10.-UV.x*7.));
  float quilt=smoothstep(.014,.106,min(abs(stitch.x-.5),abs(stitch.y-.5)));
  color*=.98+.17*grain+.069*gauze;
  if(premium&&!value_service)color*=.82+.22*quilt;
  else color*=.92+.076*sin(UV.x*191.)*(1.-smoothstep(.004,.025,fwidth(UV.x)));
  color*=1.-.35*exp(-abs(hem)*45.)-.31*exp(-abs(UV.y-.333)*91.);
  color+=rim*.18*thread(hem-.018,.002)*smoothstep(.39,.57,fract(UV.y*81.));
  color*=.67+.33*smoothstep(.005,.115,UV.y)*(1.-smoothstep(.92,1.,UV.y));
  rough=.67;
 }else if(kind==29){
  vec2 hem=min(UV,vec2(1.)-UV);
  float welt=thread(min(hem.x,hem.y)-.041,.006);
  float thread0=sin(UV.y*239.+UV.x*173.)*sin(UV.y*221.-UV.x*193.);
  color=mix(vec3(.633,.555,.451),cap,.41)*(.923+.19*grain+.061*thread0);
  color=mix(color,fabric,welt*.65);
  color=mix(color,rim,.59*thread(UV.x-.79,.009));
  color=mix(color,fabric,.51*thread(UV.x-.83,.022));
 }else if(kind==27){
  color=mix(vec3(.064,.145,.19),rim*.76,smoothstep(.14,.48,UV.y));
  color+=vec3(.28,.235,.16)*thread(UV.y-.11,.024);
 }else if(kind==23){
  float knit=cos(p.x*724.)*cos(p.y*713.);
  color=mix(fabric,vec3(.015),.55)*(.82+.18*knit*(1.-smoothstep(.001,.004,fwidth(p.x))));
 }else if(kind==24){
  color=mix(fabric*.55,vec3(.025,.028,.034),.56)*(1.+.18*grain);
  rough=.43;
 }else if(kind==12){
  color=vec3(.55,.502,.438)*(.6+.4*smoothstep(.12,1.34,p.y));
  rough=.425;
 }else if(kind==13){
  color=mix(fabric,vec3(.047,.037,.028),.44)*(1.+.22*grain);
 }else if(kind==26){
  glow=vec3(1.,.643,.298)*(.91+.065*sin(p.y*635.));
  color=vec3(.64,.413,.24);
 }else{
  float wood=sin(p.x*272.+sin(p.z*18.)+1.6*sin(p.x*61.+p.z*11.));
  color=vec3(.237,.103,.047)*(.89+.12*wood+.3*grain);
  rough=.33;
 }
 float ao=.42+.58*smoothstep(.176,.887,p.y);
 // Keep fill in seat space. A large flat emissive term used to wash out
 // contact shadows and follow the viewer when they turned their head.
 vec3 n=normalize(NORMAL);
 float nv=clamp(dot(n,VIEW),.0,1.);
 float up=dot(n,local_up);
 float grazing=pow(1.-nv,3.);
 float seams=1.;
 bool cloth=kind==1||kind==2||kind==20||kind==28||kind==29||kind==7;
 bool hide=kind==19||kind==21||kind==24||kind==13||kind==18;
 bool plastic=kind==3||kind==10||kind==12||kind==25||kind==5;
 bool varnish=kind==14;
 float spec=.37;
 float coat=.0;
 float sheen=.0;
 if(cloth||hide){
  // A low amplitude, filtered weave and a grazing highlight on the nap.
  float relief=(cloth?.065:.032)*grain;
  vec3 tangent=cross(n,abs(up)>.92?local_ray:local_up);
  n=normalize(n+tangent*relief+cross(n,tangent)*relief*.67);
  rough=clamp((hide?.417:(premium&&!value_service?.616:.782))-.126*grain,.27,.89);
  sheen=hide?.053:.164;
  spec=hide?.44:.26;
  if(hide)coat=.098;
  // Thread direction follows the cushion, not the camera. Fade relief
  // before a repeat projects below two pixels to avoid distant shimmer.
  if(kind==1 || kind==2 || kind==20){
   vec2 panel=kind==1?p.xz:p.xy;
   float hand=sign(panel.x);
   vec2 bias=vec2(panel.x,panel.y+.27*abs(panel.x));
   float wale=bias.y*(premium&&!value_service?21.:53.);
   float edge=1.-smoothstep(.091,.158,dx);
   float band=1.-smoothstep(.15,.49,fwidth(wale));
   float profile=sin(wale*6.28318)*band*edge;
   float cushion=kind==20?.29:1.;
   vec3 across=normalize(local_ray);
   vec3 along=kind==1?normalize(cross(local_ray,local_up)):local_up;
   vec3 slope=(along+hand*.27*across)*profile;
   float seam_x=dx-(kind==20?.104:.145);
   float welt=exp(-abs(seam_x)*127.)*(1.-smoothstep(.005,.024,fwidth(seam_x)));
   slope+=across*(hand*2.2*sign(seam_x)*welt);
   n=normalize(n+(slope-dot(slope,n)*n)*(.085*cushion));
   rough=clamp(rough-.052*profile*cushion-.041*welt,.31,.89);
   color*=1.-.21*welt+.033*cushion*profile;
   if(kind==2 && premium && !value_service){
    vec2 pleat=vec2(bias.y,bias.y-.54*abs(panel.x))*17.;
    vec2 stitch=abs(fract(pleat)-.5);
    float seam=1.-smoothstep(.0,.084,min(stitch.x,stitch.y));
    color*=1.-.25*seam*edge*band;
   }
  }
  float side=1.-smoothstep(.105,.19,dx);
  if(kind==1)seams*=1.-.52*smoothstep(.0,.12,p.z)*side;
  if(kind==28||kind==2){
   seams*=.72+.28*smoothstep(.485,.602,p.y);
   seams*=1.-.43*exp(-abs(p.y-1.064)*19.)*side;
  }
  if(kind==20){
   float edge=min(.126-dx,min(p.y-1.024,1.251-p.y));
   seams*=.66+.34*smoothstep(.0,.019,edge);
   color+=rim*.51*thread(edge-.009,.00064)*smoothstep(.38,.58,fract((p.x+p.y)*135.));
  }
  if(kind==19||kind==21)seams*=.64+.36*smoothstep(.11,.162,dx);
  if(occupied>.0){
   vec2 footprint=vec2(p.x/.163,(p.y-.884)/.444);
   if(kind==20)footprint=vec2(p.x/.111,(p.y-1.195)/.106);
   if(kind==1)footprint=vec2(p.x/.191,(p.z+.02)/.24);
   seams*=1.-.67*occupied*exp(-dot(footprint,footprint)*.84);
  }
 }else if(plastic){
  rough=(kind==12?.32:.374)-.067*grain;
  spec=.43;
  coat=.146;
  seams*=1.-.22*exp(-abs(p.y-1.205)*29.);
  if(kind==3){
   float reveal=max(dx-.17,abs(p.y-.973)-.109);
   seams*=1.-.38*exp(-abs(reveal)*114.)*smoothstep(.28,.348,p.z);
  }
 }else if(kind==11||varnish){
  coat=varnish?.365:.58;
  rough=varnish?.263:.17;
  spec=.49;
 }
 // Soft reflection of the long ceiling strips and daylight on polished trims.
 vec3 refl=reflect(-VIEW,n);
 float ry=dot(refl,local_up);
 float rx=abs(dot(refl,local_ray));
 float rail=exp(-abs(ry-.76)*25.)*smoothstep(.18,.69,rx);
 float side_light=exp(-abs(ry-.135)*8.)*smoothstep(.64,.935,rx);
 vec3 highlights=(rail*vec3(1.,.89,.731)+side_light*vec3(.63,.821,1.))*(.19+.52*grazing);
 // Cooler, directional bounce beside open windows. Use warmer
 // overhead light near the aisle and keep the seat underside in shade.
 float rim_light=smoothstep(-.43,.92,dot(n,local_ray)*window_light.x);
 float sun=window_light.y*rim_light*smoothstep(.34,1.05,p.y);
 float top=smoothstep(-.68,.91,up);
 vec3 fill=vec3(.104,.101,.096)+vec3(.176,.158,.133)*top;
 fill+=cove_tint*(.056*top+.033*smoothstep(.77,1.38,p.y));
 fill+=vec3(.245,.308,.388)*sun;
 highlights+=vec3(.19,.235,.29)*side_light*window_light.y;
 if(cloth || hide)fill+=vec3(.095,.089,.078)*grazing*(.4+top);
 ao*=clamp(seams,.19,1.);
 ALBEDO=color*ao*.88;
 NORMAL=n;
 EMISSION=glow+color*(fill+vec3(1.,.86,.69)*(.072+.127*top))*ao*(1.-.67*metal)+highlights*(coat+.44*metal)*ao;
 METALLIC=metal;
 ROUGHNESS=rough;
 SPECULAR=spec;
 RIM=sheen;
 RIM_TINT=.72;
 CLEARCOAT=coat;
 CLEARCOAT_ROUGHNESS=.32;
}
