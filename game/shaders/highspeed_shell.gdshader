shader_type spatial;
render_mode cull_disabled;
uniform sampler2D roof_map:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D brushed:filter_linear_mipmap,repeat_enable;
uniform bool fuxing=false;
uniform bool shell=false;
uniform float train_length=172.;
varying vec3 uvw;
varying vec3 world_normal;
varying vec3 pos;
void vertex(){
 uvw=VERTEX;
 world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float rule(float d,float feather){
 return smoothstep(-feather,feather,d);
}
float line(float d,float width,float feather){return 1.-rule(abs(d)-width,feather);}
float interval(float x,float a,float b,float aa){
 return rule(min(x-a,b-x),aa);
}
float oval(vec2 p,vec2 r,float f){return 1.-rule(length(p/r)-1.,f);}
float sector(float a,float b,float r){
 vec2 c=vec2(a,b)-r;
 return min(max(c.x,c.y),.0)+length(max(c,vec2(.0)))+r;
}
float roundRect(vec2 p,vec2 h,float r){
 vec2 d=abs(p)-h+r;
 return length(max(d,0.))+min(max(d.x,d.y),.0)-r;
}
float roundJoin(float a,float b,float w){
 float c=clamp(.5+.5*(a-b)/w,0.,1.);
 return mix(a,b,c)-w*c*(1.-c);
}
float hump(float x){return sqrt(max(.0,1.-x*x));}

void fragment(){
 vec3 n=normalize(world_normal);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
 if(dot(n,eye)<.0)n=-n;
 vec3 r=reflect(-eye,n);
 vec2 st=vec2(atan(r.x,r.z)*.15915494+.5,acos(clamp(r.y,-1.,1.))*.31830988);
 float z=shell?abs(pos.z+58.524):abs(uvw.z);
 z=min(z,train_length-z);
 float x=shell?1.649:abs(uvw.x);
 float y=shell?pos.y+170.:uvw.y;
 // arc is the station on one transverse meridian, measured from the
 // crown. The two independent shells carry their own arc coordinates.
 float q=abs(UV.x);
 float aa=clamp(length(fwidth(pos))*.412,.00185,.064);
 float qa=min(.035,aa*.363);
 float grain=texture(brushed,vec2(z*.243,y*.316)).y;
 float tint=.948+.089*grain;
 vec3 silver=vec3(.62,.678,.736)*tint;
 vec3 silk=vec3(.849,.866,.91)*tint;
 vec3 red=vec3(.869,.009,.022);
 vec3 ruby=vec3(.519,.009,.023);
 vec3 orange=vec3(1.,.099,.005);
 vec3 visor=vec3(.007,.013,.017);
 vec3 bezel=vec3(.004,.006,.008);
 vec3 glass=vec3(.015,.033,.044);
 float apron=fuxing?.092+.139*smoothstep(.2,4.7,z)-.423*smoothstep(5.8,10.7,z):-.229;
 float lower=1.-rule(y-apron,aa);
 vec3 body=silver;
 float pane=0.;
 float joint=0.;
 float lacquer=0.;
 float mask=0.;
 float lens=0.;
 float side=0.;
 vec3 extra=vec3(.0);
 vec3 cool=vec3(.829,.926,1.);
 float seam=0.;
 float facing=0.;
 float edge=0.;
 float shield=0.;
 float lamp=0.;
 float lu=0.;
 float lv=0.;
 float low=0.;
 float high=0.;
 float gate=1.;
 float end=0.;
 if(!shell){
  if(!fuxing){
   // CRH380A-025x: silver crown falls to a warm-white flank. A deep
   // scarlet mask wraps the lamps and the two quarter lights.
   float split=.935-.223*smoothstep(.761,6.991,z)-.22*smoothstep(5.621,10.752,z);
   body=mix(silver,silk,rule(q-split,qa)*smoothstep(.851,2.567,z));
   float tip=2.411-.299*q*q;
   float flare=.377+.294*smoothstep(2.516,4.911,z)-.283*smoothstep(5.401,8.818,z);
   float outer=roundJoin((z-tip)*.326,flare-q,.092);
   outer=roundJoin(outer,(8.288-z)*.31-q*.368,.131);
   mask=rule(outer,qa);
   body=mix(body,ruby,mask);
   lacquer=mask;
   float cab=roundJoin((z-3.673-.937*q*q)*.353,.516-q,.163);
   cab=roundJoin(cab,(8.029-z)*.32-q*.47,.093);
   facing=rule(cab,qa);
   body=mix(body,visor,facing);
   shield=roundJoin((z-3.794-1.072*q*q)*.35,.424-q,.113);
   shield=roundJoin(shield,(6.923-z)*.323-.69*q*q,.269);
   float rear=roundJoin(q-.414,.484-q,.027);
   rear=roundJoin(rear,(z-4.547-2.32*(q-.447))*.29,.083);
   rear=roundJoin(rear,(6.376-z)*.36-.117*(q-.46),.128);
   edge=max(shield,rear);
   lu=(z-3.952)/1.246;
   lv=(q-(.308+.243*smoothstep(2.812,5.123,z)))*2.905;
   low=-.214*hump(lu)*(.988+.265*lu);
   high=.236*hump(lu)*(.988+.196*lu);
   lamp=roundJoin(min((lu+1.)*.86,(1.-lu)*1.55),min(lv-low,high-lv),.104);
   float hood=.667+.027*cos(q*3.14)-.077*smoothstep(.51,1.3,q);
   seam=line(z-hood,.0088,aa);
   seam=max(seam,line(z-1.012-.147*q,.0056,aa)*.407);
   float stripe0=line((q-split),.0032,qa)*smoothstep(1.976,5.684,z)*(1.-mask);
   body*=1.-stripe0*.158;
  }else{
   // CR400AF: the black cab roof and red hairline are separate from the
   // swept crimson letter V on the side. Silver lower cheek has a chine.
   float chine=.787-.064*smoothstep(1.163,7.233,z);
   body=mix(silver,silk,rule(chine-q,qa)*smoothstep(.561,1.942,z));
   body=mix(body,silver*(.79+.145*smoothstep(2.,7.36,z)),rule(q-chine,qa)*smoothstep(.683,2.582,z));
   body=mix(body,vec3(.401,.444,.481),lower*.801);
   float tip=1.257+.874*q*q;
   float bound=.309+.135*smoothstep(1.232,6.9,z);
   float outer=roundJoin((z-tip)*.372,bound-q,.129);
   outer=roundJoin(outer,(8.016-z)*.275-q*.16,.127);
   float lining=.025+.011*(1.-smoothstep(1.361,4.183,z));
   float cover=outer-lining*(1.-smoothstep(6.453,8.073,z));
   mask=rule(outer,qa);
   body=mix(body,red,mask);
   facing=rule(cover,qa);
   body=mix(body,vec3(.074,.091,.114),facing);
   shield=roundJoin((z-2.917-1.233*q*q)*.338,.312-q,.141);
   shield=roundJoin(shield,(6.613-z)*.33-.573*q*q,.23);
   float quarter=roundJoin((z-4.911)*.325,(7.824-z)*.309,.154);
   quarter=roundJoin(quarter,q-(.504-.019*smoothstep(5.416,7.947,z)),.033);
   float inner=min(.508+.086*(z-4.856),.641-.075*max(.0,z-6.557));
   quarter=roundJoin(quarter,inner-q,.021);
   edge=max(quarter,shield);
   body=mix(body,bezel,rule(quarter+.009,qa));
   lu=(z-3.543)/1.113;
   lv=(q-(.403+.129*smoothstep(2.254,4.864,z)))*2.831;
   low=-.024-.087*hump(lu)-.004*lu;
   high=.019+.087*hump(lu)+.023*lu;
   lamp=roundJoin(min((lu+1.)*.893,(1.-lu)*1.922),min(lv-low,high-lv),.08);
   float hood=.651-.239*smoothstep(.08,.843,q)+.194*smoothstep(.903,1.479,q);
   seam=max(line(z-hood,.0091,aa),line(x,.0063,aa)*rule(hood-z,aa));
   seam=max(seam,line(y-apron,.0072,aa)*smoothstep(.119,.983,z)*smoothstep(.741,.887,q));
   seam=max(seam,line(q-chine,.0035,qa)*.167*smoothstep(.773,1.856,z));
   lacquer=mask;
  }
  // Curved laminated windshields, concealed seals, ceramic gradient.
  float rubber=rule(edge+.022,qa);
  pane=rule(edge-.006,qa);
  float border=line(edge+.012,.0031,qa);
  body=mix(body,bezel,rubber);
  body=mix(body,vec3(.149,.171,.191),border*.716);
  float top=smoothstep(3.069,6.628,z);
  vec3 reflection=mix(vec3(.073,.086,.101),vec3(.018,.026,.039),top);
  vec3 flash=(vec3(.208,.191,.159)+vec3(.091,.09,.08)*sin(9.*q+1.4*z))*.229;
  body=mix(body,reflection+flash*rule(shield-.094,.037),pane);
  body=mix(body,vec3(.068,.096,.111),pane*line(edge-.039,.0021,qa));
  // Sealed polycarbonate clusters with optical reflectors and triangular
  // marker lights. Keep the individual diodes visible at approach range.
  float cover=rule(lamp+.029,aa);
  lens=rule(lamp,aa);
  body=mix(body,ruby,cover*(1.-float(fuxing)));
  body=mix(body,vec3(.037,.048,.064),line(lamp+.02,.008,aa));
  body=mix(body,vec3(.241,.259,.289),lens);
  float eyelet=0.;
  for(int j=0;j<2;j++){
   vec2 d=vec2((lu+.223-float(j)*.328)*1.241,lv-.004);
   float k=length(d);
   float r0=fuxing?.079:.097;
   float mount=line(k-r0,.013,aa);
   float iris=1.-rule(k-r0+.006,aa);
   float bright=1.-rule(k-r0*.496,aa);
   body=mix(body,vec3(.041,.055,.069),lens*mount);
   body=mix(body,vec3(.229,.274,.358),lens*iris);
   extra+=lens*iris*vec3(.77,.892,1.)*(.129+.577*abs(sin(52.*k)));
   eyelet+=bright;
  }
  float marker=rule(lu-.581+.88*lv,aa)*rule(.193-lv,aa)*rule(lamp-.037,aa);
  vec2 pin=abs(fract(vec2(lu*18.,lv*33.))-.5);
  float rows=(1.-smoothstep(.28,.44,length(pin)))*.6+.4;
  extra+=lens*line(lamp-.019,.006,aa)*cool*.365;
  extra+=eyelet*cool*(fuxing?.985:.321)*lens;
  extra+=vec3(1.,.054,.012)*rows*marker*(fuxing?.062:4.156);
  body=mix(body,fuxing?vec3(.416,.446,.481):red,marker*.821);
  if(fuxing){
   // Small rail emblem on the lower black panel.
   vec2 uv=vec2(x,(z-2.053)*.758);
   float rim=line(length(uv)-.137,.0185,aa)*rule(uv.y+.076,aa);
   float tie=line(uv.y-.028,.021,aa)*rule(.074-uv.x,aa);
   float post=line(uv.x,.029,aa)*interval(uv.y,-.108,.033,aa);
   float foot=interval(uv.y,-.126,-.077,aa)*rule(.035-(.075+uv.y)*1.9-uv.x,aa);
   float sign0=max(max(tie,post),max(foot,rim))*facing;
   body=mix(body,vec3(.749,.271,.039),sign0);
   extra+=vec3(.227,.074,.015)*sign0;
  }
  joint=max(seam,line(y+.179,.007,aa)*smoothstep(.996,2.143,z)*rule(q-.834,.042));
  lacquer=max(lacquer,cover);
  float cap=.778*smoothstep(.609,1.347,z);
  float chin=1.-rule(y+.485+.149*smoothstep(.882,2.611,z),aa);
  body=mix(body,vec3(.094,.104,.118),cap*chin);
  gate=rule(q-(fuxing?.561:.521),qa);
  end=1.-smoothstep(10.976,11.197,z);
 }
 // Both cars have a silver sill separating their cab from their window band.
 if(fuxing){
  float bottom=.134+.342*smoothstep(1.653,10.33,z);
  float u=clamp((z-1.58)*.119,0.,1.);
  float top=bottom+1.479*(1.-pow(1.-u,1.452));
  float wedge=interval(y,bottom,top,aa)*rule(z-1.571,aa)*gate;
  wedge*=1.-smoothstep(7.636,10.247,z);
  float band=interval(y,bottom,.598-.111*(1.-u),aa)*smoothstep(3.524,7.811,z)*gate;
  body=mix(body,red,max(wedge,band));
  float base=.52+.131*smoothstep(4.333,8.418,z);
  float start=(z-3.991)/6.213;
  float roof=base+1.28*(1.-pow(clamp(1.-start,0.,1.),1.841));
  float window=min(y-base,min(roof-y,(z-3.991)*.421));
  body=mix(body,silk,rule(window+.043,aa)*gate*rule((z-3.991)*.393+.054-abs(y-base+.021),aa));
  side=rule(window,aa)*gate*rule(z-3.991,aa);
 }else{
  float c=(z-3.846)/5.541;
  float lift=1.-pow(clamp(1.-c,0.,1.),2.184);
  float upper=.273+lift*1.963-.129*smoothstep(8.344,11.3,z);
  float lower=.143+.291*smoothstep(4.058,10.67,z);
  float sweep=roundJoin(z-3.681,y-lower,.983);
  sweep=roundJoin(sweep,upper-y,.632);
  float da=clamp((z-5.032)/4.319,0.,1.);
  float cutTop=upper-.066-.678*(1.-smoothstep(4.413,7.946,z));
  float cutLow=.311+.184*smoothstep(5.283,10.347,z);
  float cut=roundJoin(z-5.072,y-cutLow,.884);
  cut=roundJoin(cut,cutTop-y,.691);
  body=mix(body,orange,rule(sweep,aa)*gate);
  body=mix(body,silver,rule(cut,aa)*gate);
  float rail=.436;
  body=mix(body,silver,gate*smoothstep(9.072,10.753,z)*rule(y-.247,aa));
  float a=clamp((z-6.072)/3.72,0.,1.);
  float roof=.938+.981*(1.-pow(1.-a,2.579));
  float arch=roundJoin(z-6.07,y-.653,.963);
  arch=roundJoin(arch,roof-y,1.086);
  side=rule(arch,aa)*gate;
 }
 if(!shell){
  pane=max(pane,side);
  vec3 tint=mix(visor,glass,.676+.213*sin(.617*z));
  float reveal=line(roundRect(vec2(z-8.965,y-1.291),vec2(.633,.496),.135),.013,aa);
  reveal=max(reveal,line(roundRect(vec2(z-7.411,y-1.076),vec2(.603,.307),.206),.016,aa));
  body=mix(body,mix(tint,vec3(.081,.096,.108),reveal),side);
  float sill=line(roundRect(vec2(z-5.011,y-.094),vec2(.114,.072),.023),.009,aa);
  joint=max(joint,sill*gate);
  float slot=line(roundRect(vec2(z-8.226,y-.092),vec2(.159,.083),.032),.009,aa);
  joint=max(joint,slot*gate);
  joint=max(joint,line(z-9.945-.069*y,.009,aa)*gate);
 }
 body*=1.-min(1.,joint)*.813;
 float f=pow(1.-max(.0,dot(n,eye)),3.61);
 float top_light=smoothstep(.016,.248,r.y);
 vec2 locus=pos.xz+r.xz*abs((y-4.923)/max(.011,r.y));
 vec2 lines=abs(fract(locus/vec2(3.77,10.294)+vec2(.5,.113))-.5);
 vec2 pen=clamp(fwidth(lines),vec2(.009),vec2(.132));
 vec2 light=vec2(1.)-smoothstep(vec2(.021,.278)-pen,vec2(.021,.278)+pen,lines);
 float wash=light.x*(.38+.62*light.y)*top_light*smoothstep(.188,.637,r.y)*(1.-.51*f);
 vec3 env=textureLod(roof_map,st,1.167+1.174*grain).rgb;
 vec3 shine=mix(env*.196,env*.694,pane)+vec3(.813,.832,.901)*wash*.676;
 NORMAL=normalize((VIEW_MATRIX*vec4(n,.0)).xyz);
 ALBEDO=body;
 EMISSION=shine*(.245+.544*f+.071*pane+.249*lens)+extra+body*mix(.181,.355,lacquer);
 SPECULAR=.457;
 METALLIC=mix(.343,.141,max(pane,lacquer));
 ROUGHNESS=mix(.201+grain*.041,.103,pane);
 CLEARCOAT=.92;
 CLEARCOAT_ROUGHNESS=.132;
}
