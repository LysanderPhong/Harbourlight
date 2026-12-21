shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Offline indirect light, dynamically lit details and parallax-corrected indoor probes.
uniform sampler2D incident:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D panorama:filter_linear_mipmap,repeat_enable;
uniform sampler2D material_set:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pastry:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D grain_dir:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D travertine:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool local_room=false;
uniform int shop_scheme=0;
uniform vec4 shop_base:source_color;
uniform vec4 shop_accent:source_color;
uniform vec4 shop_wall:source_color;
uniform vec4 shop_ceiling:source_color;
uniform vec3 shop_stain=vec3(1.);
uniform sampler2D reflection_buffer:source_color,filter_linear,repeat_disable;
uniform float reflect_y=-170.;
uniform float shine=.0;
uniform float grade=.0;
uniform sampler2D solar_depth:filter_nearest,repeat_disable;
uniform vec3 sill=vec3(.0);
uniform vec3 slope=vec3(.0);
uniform float skyline=.0;
uniform vec2 frontlight=vec2(.0);
uniform vec2 sunspill=vec2(.0);
uniform vec3 screenwash=vec3(.0);
uniform vec3 probe=vec3(0.,1.54,.2);
uniform vec3 lower=vec3(-8.,0.,-8.);
uniform vec3 upper=vec3(8.,4.45,8.);
uniform vec3 tint=vec3(.391,.019,.026);
uniform float key_gain=.90;
uniform float lamp_gain=1.;
varying vec3 pt;
varying flat vec3 local_x;
varying flat vec3 local_z;
varying flat int material_id;
float square_hash(vec2 p){
 vec3 t=fract(p.xyx*vec3(.11369,.13787,.108739));
 t+=dot(t,t.zyx+35.71);
 return fract((t.x+t.z)*t.y);
}
float joint(vec2 p,float width){
 vec2 aa=max(vec2(.00001),fwidth(p));
 vec2 u=abs(fract(p)-.5);
 vec2 v=smoothstep(.5-width-aa*.48,.5-width+aa*.48,u)*(1.-smoothstep(.28,1.16,aa));
 return max(v.x,v.y);
}
vec3 reflect_room(vec3 at,vec3 r,float rough){
 vec3 side=mix(lower,upper,step(vec3(.0),r));
 vec3 delta=(side-at)/(r+vec3(.000031));
 vec3 hit=at+max(.02,min(delta.x,min(delta.y,delta.z)))*r;
 vec3 dir=normalize(hit-probe);
 vec2 uv=vec2(atan(dir.x,dir.z)*.15915494+.5,.5-asin(clamp(dir.y,-1.,1.))*.3183099);
 vec3 tex=textureLod(panorama,uv,clamp(rough*7.7-.66,.0,6.7)).rgb;
 return tex*tex*5.;
}
void vertex(){
 local_x=normalize(MODEL_MATRIX[0].xyz);
 local_z=normalize(MODEL_MATRIX[2].xyz);
 pt=local_room?VERTEX:(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(0.,170.,0.);
 material_id=int(COLOR.a*255.+.5);
}
void fragment(){
 if(CAMERA_VISIBLE_LAYERS==131103u && pt.y<.032 && !local_room){discard;}
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 if(local_room){
  n=vec3(dot(n,local_x),n.y,dot(n,local_z));
  v=vec3(dot(v,local_x),v.y,dot(v,local_z));
 }
 vec3 x_axis=(abs(n.y)>.69)?vec3(1.,0.,0.):normalize(cross(vec3(0.,1.,0.),n));
 vec3 y_axis=normalize(cross(n,x_axis));
 vec2 coord=vec2(dot(x_axis,pt),dot(y_axis,pt));
 vec3 c=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 vec3 lum;
 if(UV2.x<0.){
  float t=clamp(UV2.y,-1.,1.);
  lum=(-UV2.x)*vec3(1.+.45*t,1.-.04*t,1.-.55*t);
 }else{
  vec3 light_data=textureLod(incident,UV2,0.).rgb;
  lum=light_data*light_data*3.;
 }
 float rough=.51;
 float metal=.0;
 float dielectric=.044;
 float local_gain=.64;
 float ss=.0;
 int kind=material_id;
 float br=texture(material_set,coord*vec2(1.23,1.86)).a-.5;
 vec2 grad=vec2(.0);
 if(kind==2||kind==9||kind==15||kind==23||kind==28){
  rough=.773;
  float grain=texture(material_set,coord*vec2(2.03,4.06)).r;
  c*=.85+.287*grain;
  local_gain=.101;
 }
 if(kind==9){
  // Quarter-turn carpet tiles. Rotate both weave and out-of-plane fibres.
  vec2 tiles=coord*2.;
  vec2 index=floor(tiles);
  float turn=mod(index.x+index.y,2.);
  vec2 field=mix(coord.yx,coord,turn);
  vec2 nap=texture(material_set,field*vec2(2.36,6.87)).rg;
  float grain=texture(material_set,field*vec2(.64,9.143)).g;
  float seams=joint(tiles,.005);
  float relief=.953+.296*(nap.x-.5)+.121*(nap.y-.5)+.197*(grain-.5);
  float warp=cos(field.y*734.);
  relief+=warp*.069*(1.-smoothstep(.001,.0052,fwidth(field.y)));
  c*=relief*(.884+turn*.04+.167*square_hash(index+8.))*(1.-.237*seams);
  grad=(nap-.5)*.268;
 }
 if(kind==3||kind==4||kind==12||kind==25||kind==32){
  metal=kind==4?.893:.662;
  rough=kind==4?.128:kind==25?.205:kind==12?.221:.28;
  rough+=br*.473;
  c*=.97+.361*br;
  grad=vec2(.0,br*.145);
  local_gain=kind==4?.81:.675;
 }
 if(kind==5||kind==16||kind==19||kind==26||kind==31){
  vec2 s=coord;
  if(kind==16||kind==31)s=s.yx;
  if(kind==19){
   float slat=floor(s.x*5.);
   vec2 box=vec2(s.x*5.,s.y*.83+square_hash(vec2(slat,2.14)));
   float edge=joint(box,.006);
   c*=mix(.816,1.16,square_hash(floor(box)))*(1.-edge*.616);
   s=vec2(s.y+slat*.311,s.x);
  }
  float a=texture(material_set,s*vec2(.84,1.74)).g-.5;
  c*=1.+a*1.91;
  rough=(kind==26?.47:.32)+br*.176+a*.24;
  local_gain=.67;
  if(kind==31)c*=.932+.068*cos(coord.y*384.);
 }
 if(kind==6||kind==30){
  float a=texture(material_set,coord*.65).b-.5;
  c*=1.+a*.626+br*.122;
  rough=kind==30?.311:.749;
  local_gain=.154;
 }
 if(kind==7||kind==13||kind==20||kind==21||kind==29){
  vec2 grid=coord*(kind==7?vec2(21.):kind==13?vec2(4.75,9.5):kind==20?vec2(16.):kind==29?vec2(21.,.38):vec2(7.5));
  if(kind==13)grid.x+=mod(floor(grid.y),2.)*.5;
  float h=square_hash(floor(grid))-.5;
  float h2=square_hash(floor(grid)+vec2(77.,14.))-.5;
  vec2 i=fract(grid)-.5;
  float seam=joint(grid,kind==7?.024:.012);
  c*=kind==7?tint:vec3(1.);
  c*=1.+h*(kind==7?.283:.127)+br*.136;
  c=mix(c,kind==7?vec3(.154,.119,.092):c*.32,seam*.63);
  vec2 roll=sign(i)*smoothstep(.419,.477,abs(i));
  float distance_fade=1.-smoothstep(.32,1.,length(fwidth(grid)));
  grad+=distance_fade*(roll*.137+vec2(h,h2)*.028);
  rough=.221+seam*.312+h2*.10;
  local_gain=.83;
  ss=.32;
 }
 if(kind==8||kind==17||kind==22||kind==18){
  float a=texture(material_set,coord*(kind==18?2.67:.63)).r-.5;
  float g=texture(stone,coord*.237).r;
  vec2 grid=coord*(kind==17?1.7:kind==18?.661:kind==8?2.37:2.);
  float seam=joint(grid,kind==18?.00056:.00276);
  float v1=square_hash(floor(grid));
  if(kind==18)c*=1.+a*1.61;
  else if(kind==8){
   float check=mod(floor(grid.x)+floor(grid.y),2.);
   c*=mix(vec3(.92,.94,.94),vec3(.64,.69,.66),check);
   c*=1.+a*.977;
  }else c*=clamp(.657+.689*g+a*.579,.36,1.3);
  c*=1.-.66*seam;
  c*=.96+.08*v1;
  rough=(kind==18?.406:.251)+br*.163+seam*.222+a*.087+.093*g;
  grad+=vec2(br,a)*.045;
  local_gain=.88;
  ss=.139;
 }
 if(kind==10||kind==11||kind==27||kind==14){
  rough=(kind==11?.18:kind==14?.351:.243)+br*.107;
  ss=kind==14?.211:.548;
  if(kind==14){
   vec2 t=coord*vec2(2.14,3.21);
   float a=texture(material_set,t).b-.5;
   c*=.98+.94*a;
   rough+=a*.48;
   grad=vec2(a,br)*.127;
  }
 }
 if(kind==34){
  vec3 coat=texture(pastry,UV).rgb;
  vec2 pastry_slope=texture(grain_dir,UV).xy*2.-1.;
  c*=coat*.91;
  grad=pastry_slope*.42;
  rough=clamp(.611+br*.61-coat.g*.28,.38,.838);
  local_gain=.316;
 }
 if(kind==35||kind==39){
  float a=texture(material_set,coord*32.).r-.5;
  float b=texture(material_set,coord*6.13).b-.5;
  c*=max(.31,1.+a*(kind==39?.53:1.24)+b*1.613);
  grad=vec2(a,b)*.435;
  rough=kind==39?.388:.762;
  local_gain=.236;
 }
 if(kind==36||kind==37||kind==38){
  vec4 grain=texture(material_set,coord*17.31);
  float a=grain.g-.5;
  float b=grain.r-.5;
  float depth=kind==36?.047:kind==37?.455:.067;
  c*=1.+a*depth*1.67;
  grad=vec2(a,b)*depth*.844;
  rough=kind==36?.111:kind==37?.274:.139;
  local_gain=1.316;
  ss=.938;
 }
 if(kind==40||kind==41){
  vec2 box=coord*.253;
  vec3 block=texture(travertine,box).rgb;
  float grain=texture(material_set,coord*.697).r-.5;
  float smudge=texture(material_set,coord*1.176).g-.5;
  float crest=dot(block,vec3(.38,.43,.19));
  float vein=smoothstep(-.022,.018,.167-abs(.156*sin(coord.x*4.+coord.y*1.83)+2.1*grain+.624*smudge));
  vec3 tile=(.556+block*vec3(1.011,1.58,2.43))*(.872+smudge*.22);
  if(kind==41)tile=(.64+.36*tile)*(.918+vein*.268+grain*1.17);
  c*=tile;
  rough=(kind==41?.208:.369)+smudge*.28+grain*.121;
  local_gain=.976;
  ss=.43;
  grad=vec2(smudge,grain)*.063;
 }
 if(kind==42||kind==43){
  vec2 at=coord*vec2(1.58,.312);
  float g=texture(material_set,at.yx).g-.5;
  float h=texture(material_set,at.yx*vec2(.54,7.842)).b-.5;
  float line=joint(vec2(coord.x*16.,.421),.089);
  c*=clamp(1.+g*1.66+.61*h,.361,1.53);
  c*=1.-line*.579;
  rough=.337+g*.143+h*.129+line*.283;
  grad=vec2(h*.417,line*.14);
  metal=kind==43?.619:.0;
  local_gain=.546;
 }
 if(kind==24){
  vec2 t=coord*vec2(80.,94.);
  t.x+=.5*mod(floor(t.y),2.);
  float h=length(fract(t)-.5);
  c*=mix(.101,1.,smoothstep(.216,.283,h));
  metal=.61;
 }
 // Apply shop-specific finishes before irradiance and mirror compositing.
 // The material atlas also contains food, glass and printed labels. Only
 // alter the floor plane, room envelope, joinery and upholstered seating.
 if(shop_scheme>0){
  vec2 st=pt.xz;
  vec2 detail=texture(material_set,st*.97).rg-.5;
  float age=texture(material_set,coord*.75).b-.5;
  if(n.y>.96 && abs(pt.y)<.013){
   vec3 dye=shop_accent.rgb;
   vec3 biscuit=shop_base.rgb;
   vec2 uv=st;
   float seam=.0;
   if(shop_scheme==1){
    // Octagonal glazed tiles with a separate square insert at each corner.
    uv=(st+.12)*2.64;
    vec2 edge=abs(fract(uv)-.5);
    float cut=edge.x+edge.y;
    float aa=max(.001,fwidth(cut));
    float insert=smoothstep(.754-aa,.754+aa,cut);
    seam=max(joint(uv,.007)*(1.-insert),1.-smoothstep(.003,.01+aa,abs(cut-.754)));
    c=mix(biscuit,dye,insert);
    rough=.251+.35*seam+.103*br;
   }else if(shop_scheme==2){
    // Terrazzo with paired metal dividers down the centre aisle.
    uv=st*1.34;
    vec3 chips=texture(stone,st*1.07).rgb;
    float line_dist=abs(abs(st.x)-.816);
    float aa=max(.001,fwidth(st.x));
    float border=1.-smoothstep(.011,.017+aa,abs(line_dist-.048));
    c=mix(biscuit,dye,.42+.5*smoothstep(.855,.862+aa,abs(st.x)));
    c*=.64+.97*chips;
    c=mix(c,vec3(.53,.35,.14),border);
    seam=joint(uv,.002);
    rough=.284+.28*br-.088*border;
    metal=.63*border;
   }else if(shop_scheme==3){
    // Diamond checkerboard in the old shop houses.
    uv=vec2(st.x+st.y,st.y-st.x)*1.32;
    float checker=mod(floor(uv.x)+floor(uv.y),2.);
    float fade=smoothstep(.25,.87,length(fwidth(uv)));
    c=mix(biscuit,dye,mix(checker,.5,fade)*.82);
    seam=joint(uv,.005);
    rough=.33+br*.11+seam*.27;
   }else if(shop_scheme==4){
    // Staggered timber with a central woven runner and woven fret borders.
    uv=st*vec2(4.67,.72);
    uv.y+=square_hash(vec2(floor(uv.x),2.33));
    float wood=texture(material_set,st.yx*vec2(.55,4.1)).g;
    c=biscuit*(.46+wood);
    seam=joint(uv,.007);
    float warp=abs(st.x);
    float aa=max(.001,fwidth(warp));
    float runner=1.-smoothstep(.882-aa,.882+aa,warp);
    float outer_edge=1.-smoothstep(.009,.014+aa,abs(warp-.825));
    float fret=abs(warp-.733)+abs(fract(st.y*4.)-.5)*.18;
    float trim=max(outer_edge,1.-smoothstep(.007,.012+aa,abs(fret-.077)));
    vec3 rug=mix(dye,vec3(.65,.417,.191),trim*.84);
    c=mix(c,rug*(1.+detail.x*.52),runner);
    seam*=1.-runner;
    rough=.334+.51*runner;
   }else{
    // Limestone flags with a course offset every other row.
    uv=st*vec2(.81,1.61);
    uv.x+=mod(floor(uv.y),2.)*.5;
    c=biscuit*(.71+texture(travertine,st*.21).rgb*.6);
    seam=joint(uv,.003);
    rough=.332+.25*age;
   }
   c*=clamp(.929+.163*square_hash(floor(uv))+.32*br,.58,1.26)*(1.-seam*.48);
   grad=detail*.041;
   ss=.155;
  }else if(n.y<-.96 && abs(pt.y-upper.y)<.035){
   c=shop_ceiling.rgb*(1.+age*.61);
   if(shop_scheme==4 || shop_scheme==5){
    c*=1.-.37*joint(pt.xz*vec2(1.16,.54),.007);
   }
  }else if(abs(n.y)<.04 && (abs(abs(pt.x)-upper.x)<.053 || abs(pt.z+upper.z)<.053)){
   if(kind==6 || kind==13 || kind==21 || kind==16 || kind==42){
    vec3 paint=shop_wall.rgb;
    if(shop_scheme==1 || shop_scheme==3){
     vec2 wall=coord*vec2(4.,8.);
     wall.x+=mod(floor(wall.y),2.)*.5;
     float glaze=joint(wall,.018);
     vec3 lower_wall=shop_accent.rgb*(.89+.22*square_hash(floor(wall)));
     paint=mix(lower_wall,paint,smoothstep(1.34,1.35,pt.y));
     paint*=1.-.43*glaze;
     if(abs(pt.y-1.35)<.035){paint=vec3(.42,.212,.061);}
     rough=.233+glaze*.32;
    }
    c=paint*(1.+age*.57);
   }
  }else if(kind==14){
   c=mix(c,shop_accent.rgb*(.948+.32*br),.85);
  }else if(kind==16 || kind==42 || kind==26){
   c*=shop_stain;
  }
 }
 rough=clamp(rough,.095,.951);
 n=normalize(n+grad.x*x_axis+grad.y*y_axis);
 vec3 wn=local_room?local_x*n.x+vec3(.0,n.y,.0)+local_z*n.z:n;
 NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);
 float ndv=max(.0,dot(n,v));
 vec3 r=reflect(-v,n);
 vec3 env=reflect_room(pt,r,rough);
 vec3 f0=mix(vec3(dielectric),c,metal);
 vec3 fre=f0+(max(f0,vec3(1.-rough))-f0)*pow(1.-ndv,5.);
 float ao=clamp(dot(lum,vec3(.37,.65,.21))*1.67,.12,1.);
 float local=ao*local_gain*(1.-.63*rough);
 float daylight=1.;
 if(skyline>.01){
  // Late low-angle sun entering through the measured wall of glazing.
  // Project the mullions and recessed soffit on the floor and desks.
  vec3 ray=normalize(vec3(-.86,.299,-1.));
  float travel=(pt.z-lower.z)/max(.1,-ray.z);
  float intercept=pt.y+ray.y*travel;
  float line=pt.x+ray.x*travel;
  float on=1.-smoothstep(upper.x-.02,upper.x+.42,abs(line));
  float soft=.023+.0257*max(travel,.0);
  float gasket=abs(fract((line+upper.x)*13./(2.*upper.x)+.5)-.5)*2.*upper.x/13.;
  float visible=smoothstep(.043-soft,.053+soft,gasket)*on;
  visible*=smoothstep(.632-soft,.683+soft,intercept)*(1.-smoothstep(2.384-soft,2.562+soft,intercept));
  visible*=smoothstep(.0,.261,intercept-.883);
  visible*=max(.0,dot(n,ray));
  lum+=vec3(1.652,1.257,.779)*visible*skyline*(.86+.14*ao);
  daylight=mix(.882,1.018,smoothstep(.81,11.,upper.z-pt.z));
 }
 if(frontlight.x>.001){
  // Side-lit sheet of dust and warm pools of sun between the shopfront piers.
  float path=max(.0,upper.z+.06-pt.z);
  float height=pt.y+path*.332;
  float x=abs(pt.x-.632*path);
  float reach=1.-smoothstep(upper.x-.09,upper.x+.069,x);
  float r=.017+.0143*min(path,8.5);
  float count=max(2.,floor((upper.x-.921)/1.327+.5));
  float interval=(upper.x-.962)/count;
  float b=abs(fract((x-.962)/interval+.5)-.5)*interval;
  float vertical=x<.923?min(abs(x-.04),abs(x-.94)):b;
  float opening=reach*smoothstep(.037-r,.049+r,vertical);
  opening*=smoothstep(.049-r,.051+r,abs(height-2.192));
  opening*=smoothstep(.45-r,.56+r,height)*(1.-smoothstep(frontlight.y-.16-r,frontlight.y-.029+r,height));
  float pool=max(dot(n,normalize(vec3(-.632,.332,1.))),.0);
  float softbounce=pow(max(.0,1.-path/8.7),2.)*.092;
  vec3 sun=vec3(1.53,.97,.471)*frontlight.x;
  lum+=sun*(pool*opening*1.314+softbounce)*(.28+.72*ao);
  daylight=mix(1.,.918,frontlight.x);
 }
 if(sunspill.x>.001){
  // Broad warm bounce from the ground and a cool contribution of sky.
  float path=max(.0,upper.z-pt.z*sunspill.y);
  float nearwall=1.-smoothstep(.0,9.66,path);
  float along=clamp(.5+.5*n.z*sunspill.y,.0,1.);
  float track=nearwall*(.12+.44*along)+.108*(1.-smoothstep(.0,9.,path-4.));
  lum+=sunspill.x*ao*(track*vec3(.357,.268,.21)+nearwall*max(.0,n.y)*vec3(.163,.156,.175));
  daylight=mix(1.,sunspill.y<.0?.921:.888,sunspill.x);
 }
 if(screenwash.b>.001){
  vec3 beam=normalize(vec3(-.024*pt.x,.774,-.413-.019*pt.z));
  float reveal=.246+.814*max(.0,dot(n,beam));
  float row=.719+.328*ao;
  float border=1.-.542*smoothstep(7.97,10.277,length(pt.xz));
  lum+=screenwash*row*border*reveal;
 }
 // Forward scatter at the boundary of a true sunlit patch, using the
 // measured occluder depth along the same path as the volume.
 vec3 shaft=vec3(.0);
 if(sill.x>.25 && sunspill.x>.002 && grade>.1){
  float gap=sill.z-pt.z*slope.z;
  vec2 st=(pt.xy+slope.xy*gap)*vec2(.5,1.)/sill.xy+vec2(.5,.0);
  if(min(st.x,st.y)>.0 && max(st.x,st.y)<1. && gap>.0){
   vec2 step0=(vec2(1.)/vec2(textureSize(solar_depth,0)))*(1.02+.224*gap);
   float weight=.0;
   float along=clamp(dot(n,normalize(slope)),.0,1.);
   for(int i=0;i<10;i++){
    float angle=float(i)*2.399963;
    vec2 taps=vec2(cos(angle),sin(angle))*step0*sqrt(float(i))*.694;
    float limit=textureLod(solar_depth,st+taps,.0).r;
    float feather=.068+.026*gap;
    weight+=smoothstep(-feather,feather*.187,limit-gap)*.1;
   }
   float glow=weight*along*sunspill.x*smoothstep(.03,.196,gap);
   shaft=c*vec3(1.314,.679,.252)*glow*(.179+.819*ao);
  }
 }
 vec3 bounce=c*min(lum,vec3(2.61))*(1.-metal*.658)*key_gain*daylight;
 vec3 spec=env*fre*local+shaft;
 if(grade>.5){
  vec3 washed=lum;
  float brightness=dot(washed,vec3(.227,.686,.087));
  float door=smoothstep(.15,1.,sunspill.x);
  vec3 soft=mix(vec3(.47,.603,.76),vec3(.946,.918,.866),smoothstep(.043,1.027,brightness));
  bounce*=soft*(.878+.124*ao);
  bounce+=c*vec3(.008,.014,.022)*(.36+.64*ao)*(.374+door*.626);
  spec*=.91;
 }
 if(shine>.0 && n.y>.913 && abs(pt.y)<.062 && rough<.641){
  vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
  vec2 tc=pt.xz*.871;
  float seam=joint(tc,.003);
  vec2 tile=floor(tc);
  float z=square_hash(tile);
  vec2 scuff=texture(material_set,pt.xz*.121).rg-vec2(.47);
  vec2 grain=texture(stone,pt.zx*.32).gr-vec2(.316);
  float fres=pow(1.-clamp(ndv,.0,1.),3.);
  vec2 rad=vec2(.0031,.0067)*(.19+rough*2.34+z*.23)*(1.27-.42*fres);
  uv+=(scuff*.79+grain*.73)*rad;
  vec3 glow=texture(reflection_buffer,uv).rgb*.171;
  for(int j=0;j<12;j++){
   float t=2.39996323*float(j);
   vec2 d=vec2(cos(t),sin(t))*sqrt(1.+float(j));
   glow+=texture(reflection_buffer,uv+rad*d*.561).rgb*.06908;
  }
  float w=(.342+1.014*fres)*shine*(1.-.542*seam)*(.72+.281*ao);
  w*=1.-smoothstep(.331,.646,rough);
  w=clamp(w,.0,.784);
  glow=min(glow,vec3(4.51));
  spec=mix(spec,glow,w);
  bounce*=1.-.956*w;
  rough=clamp(rough+z*.046+seam*.224,.134,.84);
 }
 ROUGHNESS=rough;
 float window_fill=sunspill.x*mix(.068,.156,step(sunspill.y,.0));
 ALBEDO=clamp(c*(.34+.28*ao+window_fill)*lamp_gain,vec3(.001),vec3(1.));
 EMISSION=clamp((bounce*.88+spec),vec3(0.),vec3(8.));
 SPECULAR=.276;
 METALLIC=metal*.738;
 CLEARCOAT=ss;
 CLEARCOAT_ROUGHNESS=.32;
}
