shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/skyfield.gdshaderinc"
#include "res://shaders/mirrors.gdshaderinc"
#include "res://shaders/gold.gdshaderinc"
#include "res://shaders/sunline.gdshaderinc"
#include "res://shaders/quays.gdshaderinc"
uniform sampler2D cement : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
// Half-resolution radiance from actual triangles in the city. Reject
// projection mismatches at a corner or when the nearest facade is occluded.
uniform bool rt_on=false;
uniform sampler2D rt_light: filter_linear, repeat_disable;
uniform sampler2D rt_mask: filter_linear, repeat_disable;
uniform vec3 rt_at;
uniform vec3 rt_x;
uniform vec3 rt_y;
uniform vec3 rt_z;
varying vec3 wpos;
varying vec3 face;
varying vec3 wall;
varying vec2 data;
varying float grade_u2;

void vertex(){
 wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 wall=pow(COLOR.rgb,vec3(2.2));
 data=UV2;
 grade_u2=UV.x*UV.x;
}
// The room extends behind several neighbouring panes, so interior corners, ceiling
// fixtures and structural cores stay at a fixed depth as the eye moves.
vec3 suite(vec2 s,vec2 grid,vec2 slope,float beds,float vheight,float deep,float rand,float row,vec3 tint,bool lobby,bool office){
 vec3 limits=vec3(beds*grid.x,vheight,deep);
 vec3 src=vec3(mod(s.x,limits.x),s.y,.0);
 vec3 dir=vec3(slope,1.);
 vec3 inv=sign(dir+.0000001)/max(abs(dir),vec3(.00001));
 vec3 end=(step(vec3(0.),dir)*limits-src)*inv;
 float t=max(.0,min(end.x,min(end.y,end.z)));
 vec3 hit=clamp(src+t*dir,vec3(0.),limits);
 vec3 wallp=hit/limits;
 vec2 ceiling=hit.xz;
 float w=rand;
 float edge=min(min(hit.x,limits.x-hit.x),min(limits.z-hit.z,hit.z+.3));
 float corner=smoothstep(.0,.86,edge);
 vec3 room=vec3(.0);
 vec3 pear=vec3(.93,.861,.718);
 if(end.y<=min(end.x,end.z)&&dir.y>0.){
  vec2 tile=abs(fract(ceiling/vec2(1.18,.622))-.5);
  float seam=max(smoothstep(.483,.496,tile.x),smoothstep(.469,.496,tile.y));
  vec2 cell=abs(fract((ceiling+vec2(w,.0))/vec2(2.36,1.866))-.5);
  float strip=band(cell.x,.202,.017)*band(cell.y,.076,.032);
  float spot=1.-smoothstep(.014,.04,length(cell*vec2(1.38,1.)));
  float gridlamp=lobby?max(.74*spot,band(cross_section(ceiling.y/2.68),.008,.004)):strip;
  float air=band(cross_section(ceiling.y/3.732),.049,.009);
  room=pear*(.261-.054*seam-.093*air)*(.67+.33*corner)+vec3(1.,.969,.936)*gridlamp*mix(3.1,1.52,night);
 }else if(end.y<=min(end.x,end.z)&&dir.y<0.){
  vec2 g=fract(ceiling*.777);
  room=vec3(.088,.087,.085)*(.671+corner*.33)+.015*step(.953,max(g.x,g.y));
  float pool=exp2(-6.7*cross_section(ceiling.x/2.41))*(.24+.37*corner);
  room+=vec3(.093,.083,.068)*pool;
 }else{
  bool side=end.x<end.z;
  float x=side?hit.z:hit.x;
  float f=side?min(hit.z,limits.z-hit.z):min(hit.x,limits.x-hit.x);
  float panel=cross_section(x*.834);
  float line=band(panel,.006,.004);
  float top=smoothstep(.37,1.,wallp.y);
  float bottom=smoothstep(.01,.083,wallp.y);
  float light=pow(.5+.5*cos(3.6*x),2.)*top;
  vec3 paint=mix(pear,vec3(.436,.315,.215),step(.604,rand));
  if(office&&row>.66)paint=vec3(.751,.791,.814);
  room=paint*(.157+.355*light+.129*top-.077*line)*(.62+.38*bottom)*(.612+.39*smoothstep(.0,.81,f));
  float door=band(fract(x*.27)-.5,.174,.006)*(1.-smoothstep(.0,.043,hit.y-2.26))*step(.356,row);
  float seam=band(cross_section(x*.27+.5),.002,.002);
  room=mix(room,vec3(.036+.017*top-.029*seam),door*.84);
  float cornice=band(vheight-hit.y-.225,.028,.01);
  room+=cornice*vec3(.751,.681,.566);
 }
 // Set the desks in front of the rear wall.
 if(!lobby&&t>1.25){
  float z=1.48+w*1.02;
  vec2 xy=src.xy+slope*z;
  float u=cross_section(xy.x*.714);
  float web=step(z,t);
  float desk=band(xy.y-.76,.047,.023)*band(u,.456,.016);
  float screen=band(xy.y-1.069,.191,.026)*band(u,.197,.018);
  float leg=band(u-.321,.02,.019)*step(xy.y,.765);
  float wardrobe=step(.816,rand)*step(xy.x,.816)*step(xy.y,1.86);
  float furniture=max(max(max(desk,screen),leg),wardrobe);
  room=mix(room,vec3(.048,.041,.037),furniture*web*.94);
 }
 return room*tint;
}
// Exact box integral of a train of mullions. Without this coverage term
// a whole extrusion appears and disappears if a distant face moves half a pixel.
float rolled_width(float a,float span,float footprint){
 float r=max(.001,footprint)*.5;
 vec2 q=vec2(a-r,a+r)+.5*span;
 vec2 I=floor(q)*span+min(fract(q),vec2(span));
 return clamp((I.y-I.x)/max(.002,2.*r),.0,1.);
}
#include "res://shaders/suburb_foundation.gdshaderinc"
#include "res://shaders/night_room.gdshaderinc"
void fragment(){
 vec3 delta=CAMERA_POSITION_WORLD-wpos;
 float dist=max(.001,length(delta));
 vec3 dir=delta/dist;
 vec3 n=normalize(face);
 float cosine=clamp(dot(n,dir),.0,1.);
 vec3 across=normalize(vec3(n.z,.0,-n.x));
 float type_id=floor(data.x+.0001);
 float rn=fract(data.x);
 bool office=(type_id>=4.&&type_id<=7.)||type_id>=10.;
 bool assembled=type_id>=32. && type_id<40.;
 bool special=(type_id>=21. && type_id<30.)||assembled;
 float u=UV.x;
 float v=UV.y;
 float plinth=office?6.64:4.14;
 bool lobby=v<plinth;
 bool curtain=lobby||office;
 float pitch_x=office?mix(1.41,1.98,rn):mix(2.38,3.13,rn);
 if(lobby&&!office)pitch_x=1.365;
 float pitch_y=office?3.832:3.09;
 float storey=floor((v-plinth)/pitch_y);
 float headroom=lobby?plinth:pitch_y;
 vec2 measure=vec2(pitch_x,headroom);
 vec2 plane=vec2(u,lobby?v:(v-plinth)-storey*pitch_y);
 vec2 st=vec2(u/pitch_x,plane.y/headroom);
 vec2 cell=vec2(floor(st.x),lobby?-1.:storey);
 vec2 pixel=fract(st);
 vec2 edge=min(pixel,1.-pixel)*measure;
 vec2 df=clamp(.531*fwidth(UV),vec2(.0009),vec2(.71));
 float fine=1.-smoothstep(.076,.62,max(df.x,df.y));
 // A 400 m office viewed through the telescope can span more pixels
 // than a 50 m facade at street level. Use the projected sample footprint.
 float pixel_width=length(fwidth(UV));
 float resolved=1.-smoothstep(.177,1.13,pixel_width);
 float high=level>=2?1.:level==1?.63:.0;
 float near_detail=max(1.-smoothstep(41.,172.,dist),
   high*resolved*(1.-smoothstep(590.,1880.,dist)));
 float distance_mix=1.-smoothstep(580.,2680.,dist);
 vec2 seed=cell+floor(rn*2077.);
 float w=hash12(seed);
 float w2=hash12(seed+31.32);
 float row=hash12(vec2(floor(rn*511.),cell.y+417.));
 float suite_width=office?4.:2.;
 float zone=hash12(vec2(floor(cell.x/suite_width),cell.y)+floor(rn*171.));
 float bay=mod(cell.x,4.);
 float assembly=hash12(vec2(rn,97.))*.812+.094;

 // Silicone gaskets, the metallic cap and the shaded reveal are separate widths.
 float concrete_width=office?.0:.18+.29*rn;
 float concrete_y=office?.0:.445+.164*rn;
 float feature=band(cross_section(st.x*.25)*pitch_x*4.,.103,df.x);
 float cornice=band(cross_section((v-plinth)/pitch_y*.2)*pitch_y*5.,.151,df.y);
 bool ribbon=office&&(type_id==4.||type_id==7.);
 float thin=curtain?.029:concrete_width;
 float thick=curtain?.043:concrete_y;
 vec2 frame=1.-smoothstep(vec2(thin,thick)-df,vec2(thin,thick)+df,edge);
 float mullion=max(frame.x,frame.y);
 float neutral=band(u/pitch_x-floor(st.x)-.5,.012,df.x/pitch_x);
 float sealh=band(plane.y-(lobby?2.805:headroom*.698),.027,df.y);
 if(!curtain){
  mullion=max(mullion,max(neutral,sealh*.921));
 }else if(lobby){
  mullion=max(mullion,sealh);
  mullion=max(mullion,band(plane.y-(office?5.634:3.457),.059,df.y));
  if(!office)mullion=max(mullion,step(3.456,plane.y));
 }else{
  float slim=band(plane.y-.775,.018,df.y);
  mullion=max(mullion,slim*.86);
 }
 if(ribbon&&!lobby)mullion=max(mullion,max(cornice*.89,feature*.96));
 float base=1.-smoothstep(.18,.234,v);
 mullion=max(mullion,base);
 float pane=mix(curtain?.878:.42,1.-mullion,clamp(1.18-1.22*max(df.x,df.y),.066,1.));
 if(type_id==24.){
  // The circular openings are recessed behind a light-coloured precast skin.
  vec2 tile=vec2(u/2.66,(v-.42)/3.625);
  vec2 local=(fract(tile)-.5)*vec2(2.66,3.625);
  float radius=length(local);
  float width=clamp(.57*length(fwidth(UV)),.004,.62);
  float portal=1.-smoothstep(.863-width,.863+width,radius);
  pane=mix(.288,portal,1.-smoothstep(.621,3.,length(fwidth(UV))));

 }
 // Reconstructed stone ribbons on the two Exchange Square towers. Fade
 // towards the area average after the stone course becomes sub-pixel.
 float rose_course=.0;
 if(type_id==36.){
  float radius=abs(fract(pixel.y-.151+.5)-.5);
  float filter_size=clamp(.51*fwidth(st.y),.0001,.55);
  rose_course=1.-smoothstep(.151-filter_size,.151+filter_size,radius);
  rose_course=mix(rose_course,.302,smoothstep(.279,.61,filter_size));
  pane*=1.-rose_course;
 }
 float spandrel=curtain&&!lobby?1.-smoothstep(.701-df.y,.786+df.y,plane.y):.0;
 float blind_height=mix(.0,1.65,w)*smoothstep(.33,.83,w2);
 float blind=(!lobby)?smoothstep(headroom-blind_height-.023,headroom-blind_height+.02,plane.y):.0;
 vec2 weathering=texture(weather,UV*vec2(.147,.0271)).rg;
 float shadow=(.711+.289*smoothstep(.0,.17,edge.x))*(.724+.276*smoothstep(.0,.22,edge.y));
 vec3 concrete=wall*(.92+.18*weathering.y-.192*(1.-smoothstep(.0,.163,pixel.y)));
 vec3 metal=mix(vec3(.057,.064,.071),vec3(.394,.391,.375),assembly)*(.86+.116*weathering.x);
 if(near_detail>.0){
  vec3 grain=texture(cement,UV*vec2(.271,.22)).rgb;
  concrete*=mix(vec3(1.),.659+grain*.866,near_detail);
  float joint=max(band(cross_section(u/.333),.016,df.x*3.),band(cross_section(v/.178),.023,df.y*5.61));
  concrete*=1.-joint*near_detail*.177;
 }
 vec3 casing=curtain?metal:concrete;
 if(type_id==24.){
  vec2 local=(fract(vec2(u/2.66,(v-.42)/3.625))-.5)*vec2(2.66,3.625);
  float r=length(local);
  casing=wall*(.952+.06*weathering.y)*(.536+.464*smoothstep(.851,1.11,r));
 }
 if(!curtain){
  float rim=band(edge.x-concrete_width,.056,df.x)+band(edge.y-concrete_y,.053,df.y);
  casing=mix(casing,metal*.6,clamp(max(max(neutral,sealh),rim)*.92,.0,1.));
  casing*=.735+.265*smoothstep(.0,.62,headroom-plane.y);
  float streak=texture(weather,vec2(u*.422,v*.031)).r;
  casing*=.85+.237*streak;
  if(near_detail>.0){
   float edge_down=smoothstep(.224,.0+.973,1.-plane.y/headroom);
   float runoff=texture(weather,UV*vec2(1.822,.079)).b;
   float patina=smoothstep(.418,.792,.319*runoff+.241*streak+.44*weathering.y);
   float stain=near_detail*(patina*(.366+.26*edge_down)+.16*(1.-shadow));
   vec2 tile=UV*vec2(12.03,18.4);
   vec2 pix=max(vec2(.0002),fwidth(tile));
   vec2 lines=1.-smoothstep(vec2(.041)-.44*pix,vec2(.041)+.44*pix,abs(fract(tile+.5)-.5));
   float joint=max(lines.x,lines.y)*(1.-smoothstep(.32,.867,max(pix.x,pix.y)));
   casing=mix(casing,casing*vec3(.228,.255,.241),stain);
   casing*=1.-joint*.264*near_detail;
  }
 }else{
  float joint=max(band(edge.x,.009,df.x),band(edge.y,.013,df.y));
  casing=mix(casing,casing*.159,joint*.917*fine);
  if(lobby&&!office&&plane.y>3.45)casing=wall*.714;
 }
 if(type_id==36.){
  vec3 sill=mix(vec3(.206,.139,.101),vec3(.387,.268,.179),rn);
  float return_shade=.74+.26*smoothstep(.0,.194,pixel.y);
  casing=mix(casing,sill*return_shade*(.883+.168*weathering.y),rose_course);
 }
 if(v<.213)casing=vec3(.094,.102,.113);
 vec2 warp=pane_warp(UV,pixel,.28+.72*fine,w,w2);
 vec2 bounce_info;
 vec3 light=optical_street(wpos,n,dir,dist,SCREEN_UV,warp,rn,bounce_info);
 vec3 received=light;
 float confidence=.0;
 float to_sun=1.;
 float sky_amount=1.;
 if(rt_on){
  vec3 relative=wpos-rt_at;
  vec2 proj=vec2(dot(relative,rt_x),-dot(relative,rt_y))*(.5/max(.001,dot(relative,rt_z)))+.5;
  vec2 query=proj+vec2(-warp.x,warp.y)*.796;
  vec2 texel=1./vec2(textureSize(rt_light,0));
  float target_dist=length(relative);
  float tolerance=.38+.023*dist;
  vec4 cast_acc=vec4(.0);
  vec4 geom_acc=vec4(.0);
  float w_acc=.0;
  vec2 offs[5]=vec2[](vec2(0.,0.),vec2(texel.x,0.),vec2(-texel.x,0.),vec2(0.,texel.y),vec2(0.,-texel.y));
  for(int k=0;k<5;k++){
   vec2 qk=query+offs[k];
   vec4 ck=textureLod(rt_light,qk,0.);
   vec4 gk=textureLod(rt_mask,qk,0.);
   float md=abs(dot(gk.rg,n.xz));
   float gp=abs(ck.w-target_dist);
   float wk=(k==0?1.8:1.)*smoothstep(.90,.992,md)*(1.-smoothstep(tolerance*.28,tolerance,gp));
   cast_acc+=ck*wk;
   geom_acc+=gk*wk;
   w_acc+=wk;
  }
  vec4 cast=w_acc>.001?cast_acc/w_acc:textureLod(rt_light,query,0.);
  vec4 geom=w_acc>.001?geom_acc/w_acc:textureLod(rt_mask,query,0.);
  float match_dir=abs(dot(geom.rg,n.xz));
  float gap=abs(cast.w-target_dist);
  confidence=clamp(w_acc/2.8,.0,1.)*smoothstep(.916,.992,match_dir)*(1.-smoothstep(tolerance*.29,tolerance,gap));
  float border=min(min(query.x,1.-query.x),min(query.y,1.-query.y));
  confidence*=smoothstep(.0,.014,border);
  sky_amount=clamp(geom.a,.0,1.);
  to_sun=mix(1.,clamp(geom.b,.0,1.),confidence);
  vec3 incoming=reflect(-dir,n);
  vec3 upper=mirror_sky(incoming,clamp(log2(1.+dist*.021),.51,4.93));
  if(amber>.01)upper=golden_sky(normalize(vec3(incoming.x,max(.001,incoming.y),incoming.z)),showers);
  received=cast.rgb+upper*sky_amount;
  float street=local_share(wpos,n)*plate_fade(vec2(1.-SCREEN_UV.x,SCREEN_UV.y)+warp,dist);
  // Preserve the near, live image of moving cars and pedestrians.
  float share=mix(.941,.013+.347*smoothstep(8.,53.,wpos.y),street);
  light=mix(light,received,share*confidence);
 }
 float dirt=weathering.x*.16+weathering.y*.09;
 float angle=pow(1.-cosine,4.32);
 float fresnel=mix(curtain?(office?.431+.119*assembly:.277):.292,.954,angle);
 fresnel*=.976-.143*dirt;
 vec3 filter_color=mix(vec3(.818,.979,1.),normalize(.041+wall)*1.77,.398);
 vec3 reflection=light*filter_color*fresnel*(.921+.071*w+.042*row)*(1.-.52*night);
 // Lighting is assigned per suite or per floor. A dark floor still reflects the sky.
 float lit=office?smoothstep(.498,.606,zone*.51+row*.426+.067*w):smoothstep(.725,.829,w*.681+zone*.319);
 float kelvin=clamp(.137+.768*zone+.34*(row-.5),.0,1.);
 vec3 light_color=mix(vec3(1.,.496,.221),vec3(.668,.846,1.),kelvin);
 if(office)light_color=mix(light_color,vec3(.952,.811,.605),.201);
 float lamp=(.041+.959*night)*lit*(.461+.432*row+.168*zone);
 if(lobby){
  light_color=mix(vec3(1.,.533,.228),vec3(.833,.869,.941),office?rn*.63:rn*.279);
  lamp=(.183+.796*night)*(.468+.371*zone);
 }
 float ceiling=band(pixel.y-.787,.033,df.y/headroom);
 vec3 indoor=light_color*(.257+.31*pixel.y+.211*ceiling);
 float room_detail=near_detail*(1.-smoothstep(.58,.98,night));
 if(room_detail>.001&&cosine>.071&&v>.0){
  float graze_fade=smoothstep(.08,.32,cosine);
  vec2 slope=-vec2(dot(dir,across),dir.y)/max(.14,cosine);
  vec3 actual=suite(plane,measure,slope,lobby?5.:suite_width,headroom,lobby?9.78:5.71,zone,row,light_color,lobby,office);
  indoor=mix(indoor,actual,room_detail*graze_fade);
 }
 float blind_slat=.416+.064*cos(plane.y*133.)*(1.-smoothstep(.002,.037,df.y));
 indoor=mix(indoor,light_color*blind_slat,blind*.786);
 vec3 inside=indoor*(lamp+.036*(.51+.49*night))*(1.-.977*spandrel);
 inside*=.162+.891*pow(cosine,.377);
 inside*=1.-.76*fresnel;
 vec3 gleam=(reflection+inside)*(.68+.32*shadow);
 vec3 smoked=mix(vec3(.044,.066,.069),wall*.134,.33)*(1.+w*.151);
 // Low-emissivity coating over the floor slab. It shares the reflected
 // building with the clear pane, with less transmission through the frit.
 if(type_id>=32.){
  vec3 cool=vec3(.815,.958,1.012);
  vec3 bronze=vec3(.935,.882,.813);
  vec3 clear_coat=vec3(.941,.959,.964);
  vec3 coat=type_id==32.?clear_coat:type_id==34.?bronze:type_id==35.?vec3(.662,.697,.715):cool;
  vec2 drift=texture(weather,UV*vec2(.43,.037)).rg;
  float gel=1.-smoothstep(.0,.182,min(edge.x,edge.y));
  float seal=1.-smoothstep(.0,.083,edge.y);
  float dust=.949+.073*drift.g+.025*drift.r-.122*gel;
  float frit=.16+.37*spandrel+.14*gel+.03*seal;
  gleam=coat*gleam*dust*(1.-frit*.173);
  gleam+=mix(vec3(.007,.013,.017),vec3(.047,.053,.057),row)*(.246+dirt+.226*spandrel)*(1.-.872*night);
  smoked=mix(smoked,wall*.127,spandrel*.692);
  if(type_id==35.)smoked*=.468;
 }
 smoked=mix(smoked,wall*.229,spandrel*.71);
 if(lobby)smoked*=.603;
 float foggy=smoothstep(.0,29.,v);
 vec3 surface=mix(casing,smoked,pane);
 surface*=.721+.279*foggy;
 surface=mix(surface,wall*(office?.322:.618),(1.-distance_mix)*.156);
 // Avoid double-counting the glossy sky in the engine's direct specular pass.
 ALBEDO=clamp(surface,vec3(.0),vec3(.91));
 METALLIC=mix(curtain?.42:.034,.102,pane);
 ROUGHNESS=mix(curtain?.387:.796,.297+.069*dirt+.028*showers,pane);
 SPECULAR=mix(.367,.26,pane);
 EMISSION=clamp(gleam*pane,vec3(.0),vec3(3.8));
 if(night>.58){
  float after=smoothstep(.58,.99,night);
  // Different office tenants occupy several adjacent bays. Apartments
  // have separate curtains even when two rooms share a light switch.
  float building=hash12(vec2(floor(1471.*rn),.72));
  float count=lobby?5.:office?4.+floor(3.*building):2.;
  vec2 key=vec2(floor(cell.x/count),cell.y)+floor(4217.*rn);
  float lease=hash12(key+vec2(68.81,81.77));
  float layout=hash12(key+vec2(9.29,31.37));
  float shift=hash12(vec2(floor(993.*rn)+1.72,cell.y+118.));
  float switch_on=office?.62*lease+.27*shift+.11*w:.56*lease+.44*w;
  float threshold=(office?.476:.492)+.165*(building-.5);
  float occ=lobby?.84:smoothstep(threshold-.061,threshold+.058,switch_on);
  float kelvin0=office?.5*building+.3*shift+.2*layout:.6*layout+.23*building+.17*shift;
  vec3 color_temp=mix(vec3(1.,.485,.22),vec3(1.,.84,.623),smoothstep(.1,.61,kelvin0));
  color_temp=mix(color_temp,vec3(.609,.808,1.),smoothstep(office?.46:.68,office?.72:.86,kelvin0));
  // Differentiate continuous UVs, never the wrapped local floor coordinate.
  vec2 footprint=fwidth(UV)/measure;
  float px=max(footprint.x,footprint.y);
  float resolve=1.-smoothstep(.34,1.13,px);
  float light_mask=pane*(1.-.983*spandrel)*mix(.39,1.,1.-blind);
  float angle_fade=smoothstep(.016,.39,cosine);
  float amplitude=mix(.72,1.62,layout)*(.59+.54*shift);
  float sheer=smoothstep(.48,.96,w2);
  amplitude*=mix(1.26,.79,sheer);
  if(lobby)amplitude*=.83;
  vec3 lit_room=vec3(.0);
  if(light_mask*resolve>.001 && cosine>.025 && (occ>.001 || px<.41)){
   vec2 size=vec2(count*pitch_x,headroom);
   vec2 entry=vec2(mod(u,size.x),plane.y);
   vec2 ray=-vec2(dot(dir,across),dir.y)/max(.14,cosine);
   lit_room=room_light(entry,size,ray,lobby?8.2:office?5.4:3.7,layout,lease,color_temp,office,pixel_width);
  }
  // A subpixel facade integrates luminous area. Keep one seed per
  // group of floors instead of sampling a new window each frame.
  vec2 cluster=floor(vec2(u,(v-plinth))/vec2(14.,pitch_y*3.))+floor(rn*817.);
  float pool=hash12(cluster);
  vec3 average=mix(vec3(1.,.58,.291),vec3(.682,.812,1.),office?.38+.57*building:.63*building);
  average*=(office?.068:.036)*mix(.19,1.42,pool)*(.65+.56*building);
  float section=1.-smoothstep(.48,1.39,px);
  vec3 low=mix(average,color_temp*(office?.13:.079)*occ*amplitude,section);
  vec3 ambient_room=lit_room*vec3(.058,.092,.167);
  vec3 transmitted=mix(ambient_room,lit_room*amplitude,occ);
  vec3 lamps=mix(low,transmitted*light_mask,resolve)*angle_fade;
  vec3 reflected=reflection*pane*(.14+.58*angle)*(.81+.19*shadow);
  // The unoccupied glass retains the vertical gradient of the skyline.
  float height=smoothstep(2.,155.,wpos.y);
  reflected+=vec3(.006,.014,.024)*height*pane*(.46+.54*building);
  SPECULAR*=1.-.56*after*pane;
  float landmark=office&&v>21.&&special?1.:.0;
  float fins=rolled_width(st.x*.139+rn,.024,max(.003,df.x*.289/pitch_x));
  vec3 accent=mix(vec3(.293,.638,1.),vec3(1.,.468,.182),step(.514,rn));
  vec3 night_glass=reflected+lamps+accent*landmark*fins*.11*smoothstep(.59,.93,building);
  EMISSION=mix(EMISSION,night_glass,after);
  ALBEDO*=1.-after*mix(.32,.84,pane);
 }
 if(amber>.01){
  float remote=smoothstep(178.,661.,dist)*(1.-.68*near_detail*high);
  // Distinct, broad faces of glazing at a distance. Window frequencies are
  // filtered in metres so that their contrast survives in a narrow skyline.
  if(remote>.001){
   vec3 r=reflect(-dir,n);
   vec3 beyond=normalize(vec3(r.x,max(.0,r.y),r.z));
   float wall_sun=max(.0,dot(n,solar));
   float wide=smoothstep(.0,67.,v);
   float tall=smoothstep(16.,326.,wpos.y);
   float open_sky=.47+.53*smoothstep(.0,158.,wpos.y);
   float sunlit=in_light(wpos+vec3(.0,1.14,.0)+n*4.13);
   sunlit=mix(sunlit,to_sun,confidence*.706);
   float diffuse=wall_sun*(.124+.876*sunlit);
   float near_sun=pow(clamp(dot(r,solar),.0,1.),26.);
   vec3 scene=golden_sky(beyond,showers);
   float nearby_return=1.-smoothstep(1900.,3950.,dist);
   float strong_neighbour=1.-smoothstep(91.,327.,bounce_info.y);
   float neighbour=bounce_info.x*(.39+.421*nearby_return+.14*strong_neighbour);
   scene=mix(scene,light,min(.98,neighbour));
   if(rt_on){
    // Long slant paths soften the returned contrast through the marine air.
    float weight=.928-.175*smoothstep(980.,3400.,dist);
    float strength=clamp(photopic(received)/max(.07,photopic(scene)),.19,1.86);
    scene=mix(scene,received*.781+scene*.219*strength,confidence*weight*(1.-sky_amount));
   }
   float longitude=.5+.5*sin(13.342*rn+7.87*type_id);
   float relief_factor=smoothstep(.0,122.,v);
   float reflection_gain=.089+.161*longitude+.079*tall;
   float solar_az=clamp(dot(normalize(r.xz),normalize(solar.xz)),.0,1.);
   float off_sun=clamp(dot(r,solar),.0,1.);
   float spec=pow(solar_az,81.)*smoothstep(-.071,.167,r.y)*.389;
   spec+=.631*pow(off_sun,154.)+.622*pow(off_sun,948.);
   float filterpulse=smoothstep(-.137,.524,r.y);
   // Transom and slim horizontal spandrel at every floor, broader bands at
   // the mechanical floors. Subpixel upright fins converge to a satin sheen.
   vec2 tile=UV/vec2(office?3.39:3.03,pitch_y);
   vec2 span=min(fwidth(tile),vec2(2.1));
   vec2 t=fract(tile);
   vec2 fshade=1.-smoothstep(vec2(.058,.119)-span*.448,vec2(.058,.119)+span*.448,min(t,1.-t));
   float slats=max(fshade.x*.74,fshade.y*.874);
   float panels=hash12(floor(tile*vec2(.414,1.))+floor(rn*1011.));
   float louver=hash12(vec2(floor(tile.x*.831),floor(rn*284.)));
   float belt=band(cross_section(v/(pitch_y*13.)),.043,max(.003,df.y*.0201));
   float stop=band(cross_section(v/(pitch_y*5.)),.019,max(.005,df.y*.054));
   float scrape=clamp(.782+.244*panels+.164*row+.084*louver-.211*slats-.266*belt-.071*stop,.481,1.327);
   float vanishing=1.-smoothstep(1450.,5497.,dist);
   float dark_band=1.-smoothstep(.0,.25,abs(t.y-.43));
   float glass=(office?.921:.59)*(.91-.227*dark_band);
   if(!office)glass*=.668+.191*longitude;
   vec3 bronze=mix(vec3(.611,.784,.891),vec3(1.09,.888,.684),smoothstep(.61,.97,longitude));
   if(office&&rn>.637)bronze=mix(bronze,vec3(.53,.617,.633),.418);
   float grade=hash12(vec2(231.,rn));
   float class_id=hash12(vec2(37.,floor(1341.*rn+3.)));
   vec3 tint=mix(.145+wall*1.17,bronze,.582);
   vec3 copper=vec3(1.109,.953,.742);
   vec3 neutral_glass=vec3(1.164,1.088,.993);
   vec3 cyan=vec3(.793,.96,1.071);
   vec3 green=vec3(.762,.963,.917);
   vec3 coating=class_id<.29?cyan:class_id<.472?green:class_id<.787?neutral_glass:copper;
   if(office)tint=mix(tint,coating,.513);
   else tint=mix(tint,mix(vec3(.422,.564,.744),vec3(1.218,.856,.637),grade),.761);
   vec3 cool=vec3(.052,.092,.136)*(.445+1.184*rn);
   float oblique=1.-abs(dot(n,dir));
   float glint=.319+.743*pow(max(.0,abs(n.z)),2.617)+.633*oblique;
   vec3 mirror=mix(cool,scene*(reflection_gain*1.373),.347+.573*filterpulse);
   float plate=mix(.417,1.617,grade)*glint;
   mirror*=plate;
   mirror*=tint*(.47+.63*open_sky)*(.57+.501*wide);
   mirror+=vec3(1.192,.877,.441)*(.741*spec+.322*near_sun)*(.239+.763*sunlit);
   mirror+=vec3(.846,.614,.327)*diffuse*(.192+.349*louver)*(.326+.632*grade);
   vec3 frame_base=wall*(.177+.091*longitude);
   vec3 panel=mix(frame_base,vec3(.076,.081,.082)*bronze,glass);
   float cut=1.-.16*smoothstep(.15,.97,stop);
   panel*=.41+.73*open_sky;
   float shadow_gain=clamp(.196+.817*sunlit,.0,1.);
   panel*=mix(vec3(.76,.881,.961),vec3(1.),sunlit);
   float optical=mix(.844,scrape,vanishing);
   float reveal=hash12(vec2(floor(UV.x/3.41),floor(rn*992.)));
   optical*=.613+.413*louver+.331*reveal;
   float service=(office?.762:.343)*smoothstep(.768,.976,mod(v/(31.+39.*rn),1.));
   optical*=1.-service*.651;
   float inset=.707+.293*smoothstep(.0,12.,v);
   ALBEDO=mix(ALBEDO,panel*optical*inset*shadow_gain,remote);
   vec3 sun_color=vec3(1.,.829,.547);
   vec3 far_mirror=mirror*glass*optical*inset;
   far_mirror+=sun_color*(.472+.213*rn)*diffuse*(1.-glass);
   // Single square rooms reflect less sky than open-plan bays.
   far_mirror*=.78+.235*relief_factor;
   far_mirror*=mix(.61,1.,smoothstep(-.18,.216,r.y+tall*.08));
   far_mirror+=inside*.56;
   float tenant=hash12(vec2(floor(tile.x*.46),floor(tile.y))+floor(rn*63.));
   far_mirror+=vec3(1.,.762,.34)*smoothstep(.961,.997,tenant)*.082;
   if(special){
    float return_gain=data.y;
    float bevel=pow(1.-clamp(dot(dir,n),.0,1.),2.);
    float view_softening=.769+.232*open_sky;
    float shadow_cast=1.;
    // The incidence already traversed the actual wall geometry once.
    // A reflected upper floor is obscured only by the finite elevation
    // in front of it, without height-map steps or a second screen trace.
    if(level>0)shadow_cast=1.-bounce_info.x*(.317-.117*smoothstep(2.,245.,bounce_info.y));
    if(rt_on)shadow_cast=mix(shadow_cast,mix(.648,1.,sky_amount),confidence*.842);
    float floor_grad=.49+.24*open_sky+.28*smoothstep(.0,119.,v);
    float lantern=pow(near_sun,.614)*(.262+.76*sunlit);
    float view=pow(clamp(dot(r,normalize(vec3(-.146,.357,-.925))),.0,1.),2.222);
    float grey=photopic(scene);
    float shade=min(.351+.749*pow(max(.0,cosine),.37),1.);
    float gloss=clamp(.544+.551*shade+.61*bevel+.68*view,.13,2.71);
    vec3 background=mix(vec3(.11,.171,.202),mix(scene,vec3(grey),.446),.49+.42*filterpulse);
    vec3 body=wall*.043;
    vec3 pigment=pow(wall,vec3(.773));
    if(type_id==26.)pigment=pow(wall,vec3(1.22));
    vec3 reflection_color=pigment*background*(.422*gloss)*floor_grad;
    reflection_color*=return_gain*shadow_cast;
    reflection_color+=vec3(1.,.793,.467)*(.723*lantern+.628*spec*sunlit);
    reflection_color+=vec3(1.,.721,.342)*diffuse*mix(.318,1.22,rn);
    float smooth_optic=.784+.128*panels+.13*row+.171*reveal-.173*slats;
    float partition=smoothstep(.216,.924,fwidth(tile.x));
    float haze=clamp(.086*(dist/2582.),.017,.26);
    smooth_optic=mix(smooth_optic,.93,haze);
    vec3 outer=reflection_color*smooth_optic;
    vec3 steel=mix(vec3(.313,.374,.433),vec3(.944,.801,.538),diffuse);
    steel*=.347+.633*sunlit;
    float fin=band(cross_section(u/5.47),.092,clamp(fwidth(u)*.073,.0004,.311));
    float stripe=band(cross_section(u/2.635),.041,clamp(fwidth(u)*.162,.001,.411));
    float banding=band(cross_section(v/(3.912*3.)),.113,clamp(fwidth(v)*.041,.001,.294));
    float relief_panel=.0;
    if(assembled){
     // Shadow, visible office floors and reflected neighbouring towers use
     // the same family of coatings at either side of a geometry transition.
     vec3 coat=type_id==32.?vec3(.907,.977,.988):type_id==33.?vec3(.731,.931,1.112):type_id==34.?vec3(1.11,.874,.707):type_id==35.?vec3(.585,.672,.71):vec3(.711,.981,1.114);
     float drop=.931-.128*spandrel+.038*panels+.049*reveal;
     vec3 light_return=mix(gleam,reflection_color*1.229,smoothstep(355.,1570.,dist));
     float group_lite=.63+.372*shade+.19*open_sky;
     outer=light_return*coat*drop*group_lite;
     outer+=pow(wall,vec3(.652))*.049*floor_grad;
     float aluminium=mix(.117,.074,smoothstep(87.,741.,dist));
     relief_panel=aluminium*clamp(mullion+.42*stripe,.0,1.);
     if(type_id==36.){
      steel=mix(vec3(.17,.109,.092),vec3(.594,.391,.271),diffuse);
      steel*=.71+.29*sunlit;
      relief_panel=clamp(rose_course+.042*stripe,.0,1.);
     }
    }else if(type_id==21.){
     // Platinum glass and the running silver fins of Two IFC.
     float streak=band(cross_section(u/8.72),.058,clamp(fwidth(u)*.046,.001,.219));
     outer=reflection_color*(.847+.027*row+.056*panels+.044*reveal+.171*streak);
     outer*=.58+.513*tall;
     outer+=vec3(.038,.043,.045)*return_gain*open_sky;
     relief_panel=.151*fin+.343*stripe;
     outer*=1.-.104*banding;
     float nimbus=smoothstep(315.,415.,wpos.y);
     outer+=nimbus*vec3(.022,.019,.011)*(.29+.71*return_gain);
    }else if(type_id==22.){
     outer*=.658+.342*(1.-banding);
     outer*=vec3(.931,1.,1.083);
     relief_panel=.083*fin;
    }else if(type_id==23. || type_id==28.){
     // Shaded ribbon windows below the continuous precast spandrel.
     float spine=type_id==23.?.93:.51;
     relief_panel=clamp(fin*spine+banding*.64+.114,.0,1.);
     steel=wall*(.273+.705*diffuse)*view_softening;
     outer*=vec3(.741,.86,.91)*.76;
    }else if(type_id==24.){
     float cutout=.71-.64*pane;
     relief_panel=clamp(cutout+.14,.0,.94);
     steel=wall*(.318+.726*diffuse)*view_softening*(1.-.127*banding);
     outer*=.393;
    }else if(type_id==25.){
     outer*=1.-.362*banding;
     relief_panel=.28*banding+.136*stripe;
     steel=wall*.187+.057*diffuse;
    }else if(type_id==26.){
     outer*=vec3(1.233,.941,.728)*(1.-.168*banding);
     relief_panel=.125*stripe;
    }else if(type_id==27.){
     outer*=.923+.244*view;
     outer+=.078*pigment*open_sky;
     relief_panel=.081*stripe+.118*fin;
    }
    far_mirror=mix(outer,steel*.84,relief_panel);
    far_mirror*=inset*(.596+.445*wide);
    far_mirror+=inside*.505+vec3(1.,.681,.313)*smoothstep(.987,.997,tenant)*.127;
    ALBEDO=mix(surface,body*shadow_gain,remote);
   }
   if(office&&!lobby){
    // On a long lens the visible detail is rarely a complete row of offices.
    // Keep glass, vertical pressure plates and the bright aluminium edges
    // independent so that a distant return does not collapse into grey slats.
    vec2 metric=vec2(u/pitch_x,(v-plinth)/pitch_y);
    vec2 extent=clamp(fwidth(UV)/measure,vec2(.0001),vec2(6.));
    float uprights=rolled_width(metric.x,.092+.073*class_id,extent.x);
    float clear=rolled_width(metric.x/3.,.028+.057*rn,extent.x/3.);
    float shadowline=rolled_width(metric.x/3.+.061,.036+.045*oblique,extent.x/3.);
    float drip=rolled_width(metric.y-.163,.05,extent.y);
    float sills=rolled_width(metric.y+.017,.104,extent.y);
    float finlight=rolled_width(metric.x/2.-.049,.029,extent.x/2.);
    float strut=clamp(uprights+.612*clear,.0,1.);
    float closed=smoothstep(.541,.891,w2*.376+zone*.721);
    float daylight=clamp((w-.5)*.296+(w2-.5)*.163+(zone-.5)*.103,-.341,.307);
    float roll=1.-smoothstep(.39,1.317,extent.x+.244*extent.y);
    float sectors=.646*w+.354*zone;
    float aperture=smoothstep(.417,.887,sectors);
    float blinds=closed*rolled_width(metric.y+.212,.237+.318*w,extent.y);
    float bright_jamb=(.17+.548*sunlit+.271*diffuse)*(.647+.636*rn);
    float glimmer=pow(clamp(abs(dot(across,solar)),.0,1.),4.61);
    vec3 nickel=mix(vec3(.161,.222,.263),vec3(.629,.579,.496),.223+.687*diffuse);
    if(type_id==36. || type_id==34.)nickel*=vec3(1.025,.77,.579);
    float opacity=mix(.554,.153,1.-roll);
    float structural=type_id==21.?.763:type_id==32.?.945:type_id==35.?.757:type_id==33.?.91:.628;
    float mask=structural*opacity*(.621*strut+.542*finlight);
    float glaze=1.+roll*(daylight-.22*blinds+.031-.115*drip-.177*shadowline-.081*sills);
    vec3 glass_face=far_mirror*glaze;
    float shade_shift=.43+.624*open_sky+.132*wall_sun;
    glass_face=mix(glass_face,nickel*bright_jamb*.672*shade_shift,min(.699,mask));
    float trim=(.017+glimmer*.065)*(.321+1.17*sunlit);
    vec3 warm_rail=mix(vec3(.232,.291,.296),vec3(.96,.742,.399),sunlit);
    glass_face+=warm_rail*(trim*(finlight+.38*drip)*(.36+.64*roll));
    glass_face+=vec3(.957,.809,.543)*.053*aperture*roll*(.91-.573*open_sky)*lit;
    // Near-horizon marine haze leaves enough variation to read the cool
    // faces in shadow, and softens the blue coating in direct sun.
    // Paired equalisation joints, stainless cover plates and their occlusion
    // have separate footprints. Use projected coverage for the widths that
    // would otherwise alias to a solid bright strip across Victoria Harbour.
    float long_view=smoothstep(238.,842.,dist);
    if(long_view>.001){
     float family=(type_id==21.)?4.:(class_id<.317?3.:class_id<.823?5.:7.);
     vec2 pack=vec2(family,1.+floor(1.331*grade));
     vec2 net=metric/pack;
     vec2 bw=extent/pack;
     float facing=dot(across,solar);
     float rhythm=1.-smoothstep(.45,1.08,bw.x);
     float rib=rolled_width(net.x,.087,bw.x);
     float lip=rolled_width(net.x+sign(facing)*.058,.077,bw.x);
     float tuck=rolled_width(net.x-sign(facing)*.088,.121,bw.x);
     float rail=rolled_width(metric.y-.088,.163,extent.y);
     float rail_shadow=rolled_width(metric.y-.22,.088,extent.y);
     float lamina=1.-smoothstep(.187,.86,bw.y);
     float catchment=hash12(vec2(floor(net.x),floor(395.*rn)+137.));
     float infill=hash12(floor(net*vec2(1.,.41))+floor(rn*428.)+63.);
     float solar_facing=clamp(.35+.62*glimmer+.35*diffuse,.24,1.);
     float level_mix=lamina*(.617*row+.383*infill-.5);
     float film=.147*(catchment-.5)+.176*(infill-.5);
     vec3 dark_band_tint=mix(vec3(.934,.977,1.027),vec3(1.051,1.012,.966),grade);
     vec3 lamination=glass_face*dark_band_tint;
     float shaft=(type_id==21.)?.637:.381+.284*grade;
     float cover_shade=.813-.193*tall+.159*sunlit;
     float reveal_shade=shaft*(.372*tuck+.163*rib)*rhythm;
     float floor_mod=lamina*(.087-.349*rail-.211*rail_shadow);
     lamination*=clamp(1.+film*rhythm+.148*level_mix+floor_mod-reveal_shade,.36,1.45);
     vec3 stainless=mix(vec3(.139,.184,.223),vec3(.917,.702,.441),solar_facing*.698);
     float edge_radiance=(.132+.745*glimmer+.53*diffuse)*open_sky;
     float lit_edge=(rib*.46+lip)*rhythm*shaft*cover_shade;
     lamination+=stainless*(edge_radiance*lit_edge+.044*lamina*rail);
     // Neighbouring floors in a single lease share blinds and the same
     // colour temperature. Interior luminaires remain behind the mullions.
     float afterwork=smoothstep(.791,.939,zone*.731+row*.269);
     float ceiling=rolled_width(metric.y+.267,.351,extent.y);
     vec3 office_kelvin=mix(vec3(.652,.817,.951),vec3(1.,.692,.342),smoothstep(.25,.76,rn));
     lamination+=office_kelvin*afterwork*(.062+.398*ceiling)*(.69+.31*lamina)*(.81-.59*rib)*(.87-.68*diffuse);
     glass_face=mix(glass_face,lamination,long_view);
    }
    float distance_fade=smoothstep(218.,1706.,dist);
    float warmth_air=clamp(near_sun+.547*wall_sun,.0,1.);
    vec3 air_tone=mix(vec3(.944,.986,1.023),vec3(1.064,.996,.884),warmth_air);
    glass_face=mix(glass_face,air_tone*photopic(glass_face),distance_fade*.173);
    far_mirror=mix(far_mirror,glass_face,smoothstep(179.,546.,dist));
   }
   // An outer sheet, dark spandrel and nosing read as three different
   // depths. Integrate the projected widths instead of point-sampling them.
   vec2 bay_uv=vec2(u,(v-plinth))/vec2(pitch_x,pitch_y);
   vec2 px=clamp(fwidth(UV)/vec2(pitch_x,pitch_y),vec2(.0001),vec2(4.));
   if(!lobby&&level>0){
    float resolve=1.-smoothstep(.379,1.314,px.y);
    float outer=rolled_width(bay_uv.y-.014,.157,px.y);
    float occl=rolled_width(bay_uv.y-.196,.121,px.y);
    float shaft=rolled_width(bay_uv.x-.011,office?.058:.21,px.x);
    float reveal=rolled_width(bay_uv.x+.061,.074,px.x);
    float angular=abs(dot(n,solar));
    float mirrorband=textureLod(weather,vec2((u+rn*71.)*.007,v*.011+rn),1.7).g-.5;
    float keylight=pow(max(.0,dot(solar,r)),5.);
    float natural=clamp(.073+.784*max(.0,dot(n,solar)),.0,1.);
    vec3 mullion_color=mix(vec3(.081,.116,.142),vec3(.506,.414,.265),diffuse);
    if(office){
     float spandrel_mix=resolve*(.298*outer+.352*occl+.219*reveal);
     float silhouette=1.-smoothstep(.367,1.04,px.x);
     far_mirror*=1.-spandrel_mix;
     float broad=clamp(mirrorband*1.47+.651*smoothstep(34.,207.,v)-.238,-.43,.636);
     far_mirror*=mix(vec3(1.),vec3(.91,1.02,1.119),.47+.53*angular);
     far_mirror*=1.+broad*(.607-.327*keylight);
     far_mirror+=mullion_color*(shaft*(.142+.271*sunlit)*silhouette+.169*outer*resolve);
     float rim=rolled_width(bay_uv.x/5.,.058,px.x*.2);
     far_mirror+=vec3(.134,.169,.193)*rim*(.24+.61*sunlit)*resolve;
     float occupied=smoothstep(.783,.913,.59*zone+.293*row+.117*w2);
     float strip=rolled_width(bay_uv.y+.234,.112,px.y);
     far_mirror+=mix(vec3(.61,.78,1.),vec3(1.,.691,.333),kelvin)*occupied*(.061+.348*strip)*resolve*(1.-shaft);
    }else{
     // Old residential towers keep pale tiled walls and recessed square
     // windows, not the continuous mirror of a Central office tower.
     float grille=rolled_width(bay_uv.y-.079,.295,px.y);
     float opening=(1.-shaft)*(1.-grille);
     vec3 tile=wall*(.136+.683*diffuse)*(.944+.204*row);
     tile*=mix(vec3(.784,.921,1.11),vec3(1.077,.938,.763),natural);
     vec3 panes=far_mirror*vec3(.418,.549,.637)+inside*.717;
     vec3 return_light=mix(tile,panes,opening);
     far_mirror=mix(far_mirror,return_light,.788*resolve);
    }
   }
   EMISSION=mix(EMISSION,clamp(far_mirror,vec3(.001),vec3(3.8)),remote);
   METALLIC=mix(METALLIC,.116,remote);
   ROUGHNESS=mix(ROUGHNESS,.49,remote);
   SPECULAR=mix(SPECULAR,.059,remote);
  }else{
   ALBEDO*=vec3(.846,.83,.779);
   EMISSION*=vec3(1.079,.973,.861);
  }
 }
 if(amber<.01){
  float reach=smoothstep(71.,247.,dist);
  vec2 st0=vec2(u,(v-plinth))/vec2(pitch_x,pitch_y);
  vec2 spread=clamp(fwidth(UV)/vec2(pitch_x,pitch_y),vec2(.0001),vec2(4.));
  float level_band=rolled_width(st0.y-.067,.124,spread.y);
  float rib=rolled_width(st0.x-.018,office?.072:.113,spread.x);
  float recessed=clamp(.29*level_band+.19*rib,.0,.44)*reach;
  vec3 incoming=reflect(-dir,n);
  float grazing=pow(1.-abs(dot(dir,n)),3.);
  vec3 horizon=mix(vec3(.136,.241,.342),vec3(.61,.755,.833),smoothstep(-.14,.41,incoming.y));
  vec3 glint=vec3(.997,.788,.507)*pow(max(0.,dot(incoming,solar)),11.)*.32;
  ALBEDO*=1.-recessed;
  EMISSION=(EMISSION+(horizon*(.054+.22*grazing)+glint)*pane*(1.-.943*night))*(1.-recessed);
 }
 // Thin camera-dependent specular glazing coat from the Take04 trailer look.
 if(amber>.01 && office && !lobby){
  vec3 hl_panel_n=normalize(n+across*(.013*(w-.5)+.003*(row-.5)+.006*sin(.41*v+.8*rn))+vec3(0.,.012*(zone-.5)+.002*(pixel.y-.5),.0));
  vec3 hl_rr=reflect(-dir,hl_panel_n);
  float hl_anis=clamp(1.-cosine,0.,1.);
  float hl_sheen=.059+.52*pow(hl_anis,3.26);
  vec3 hl_cgl=golden_sky(normalize(vec3(hl_rr.x,max(.002,hl_rr.y),hl_rr.z)),showers);
  float hl_occlusion=smoothstep(-.14,.095,hl_rr.y)*(.39+.61*smoothstep(12.,156.,wpos.y));
  hl_cgl*=.08+.92*hl_occlusion;
  vec3 hl_tr=mix(hl_cgl,received,confidence*(1.-sky_amount)*.97);
  float hl_litband=pow(clamp(dot(normalize(hl_rr),solar),0.,1.),490.);
  float hl_seal_aa=rolled_width(u/pitch_x,.053,fwidth(u/pitch_x));
  float hl_header=rolled_width((v-plinth)/pitch_y,.198,fwidth(v/pitch_y));
  float hl_clearcoat=(1.-hl_seal_aa*.86)*(1.-.48*hl_header);
  vec3 hl_film_light=hl_tr*(.71+.29*row)*vec3(.782,.925,.977)*(.174+hl_sheen)+vec3(.31,.24,.148)*hl_litband;
  float hl_area=clamp(.68*pane+.32*hl_clearcoat,.0,1.);
  float hl_importance=(.47+.31*confidence)*hl_area;
  EMISSION=mix(EMISSION,hl_film_light*hl_clearcoat+inside*.86,hl_importance);
  ALBEDO*=1.-.24*hl_area;
  ROUGHNESS=mix(ROUGHNESS,.181+.032*w,hl_area);
 }
 vec4 sky=skyfield(wpos+n*3.43,amber);
 if(sky.w>.0){
  float remote0=smoothstep(65.,185.,dist)*(1.-.89*night);
  float blocked=(1.-sky.x)*remote0;
  ALBEDO*=mix(vec3(1.),vec3(.341,.464,.586),blocked);
  ALBEDO*=1.-.42*(1.-sky.y)*(1.-smoothstep(1.,32.,v));
  EMISSION*=1.-blocked*.362;
  EMISSION+=vec3(.023,.039,.057)*blocked;
 }
 // On sloping suburban lots the survey skirt extends below UV zero.
 // Give the exposed foundation stone courses instead of continuing the lobby.
 if(lobby && (wpos.x< -4750. || wpos.x>6750. || wpos.z< -4580. || wpos.z>2220.)){
  float course=floor(v/.54);
  float joint=max(rolled_width(v/.54,.027,df.y*3.7),rolled_width((u+course*.815)/1.63,.009,df.x*1.23));
  float trim=1.-smoothstep(.04,.068+df.y,abs(v-.155));
  vec3 granite=mix(vec3(.209,.192,.164),vec3(.339,.343,.319),rn)*(.98+.045*sin(course*7.3+rn))*(1.-joint*.43);
  float foundation=1.-smoothstep(.17,.2+df.y,v);
  ALBEDO=mix(ALBEDO,mix(granite,vec3(.112,.117,.12),trim),foundation);
  ROUGHNESS=mix(ROUGHNESS,.72-.38*trim,foundation);
  EMISSION=mix(EMISSION+vec3(.027,.035,.044)*(.35+.65*pane),granite*vec3(.167,.19,.222),foundation)*(1.-night*.15);
  if(hillside_lot>.5 && v<.012 && dist<310.)suburb_foundation(UV,df,rn,wall,n,dir,reflection,dist,ALBEDO,EMISSION,ROUGHNESS,METALLIC);
 }
 // On unbroken suburban podium walls, alternate glazed bays, deep jambs
 // and screened service cores. UV.x runs 0..span on each surveyed wall.
 // A second moment recovers that span without touching the streamed mesh.
 if(hillside_lot>.5 && office && !special && dist<640. && v>.18){
  float span=grade_u2/max(.001,u);
  float strength=smoothstep(32.,62.,span)*(1.-smoothstep(344.,640.,dist));
  float rhythm=pitch_x*(8.+floor(rn*5.));
  float group=floor((u+rhythm*.5)/rhythm);
  float master=hash12(vec2(group,19.+floor(rn*105.)));
  float panel_x=u-rhythm*group;
  float post_w=mix(.47,1.27,master)+step(.79,master)*1.44;
  float facing=dot(dir,across);
  float dx=abs(panel_x)-post_w;
  float pier=1.-smoothstep(-df.x,.013+df.x,dx);
  float jamb=1.-smoothstep(.0,.25+df.x,abs(dx+.144));
  float slab=band(plane.y-.331,.32,df.y);
  float reveal=band(plane.y-.72,.065,df.y);
  float fins=rolled_width((u+.092*facing)/.196,.47,df.x*10.2);
  float rebate=1.-smoothstep(.0,.325+df.x,abs(dx-.174*facing));
  vec3 stone=mix(vec3(.31,.283,.237),vec3(.474,.461,.414),rn);
  vec3 bronze=mix(vec3(.086,.074,.053),vec3(.278,.191,.098),fins);
  vec3 facing_mat=mix(stone*(1.-.38*jamb),bronze,step(.46,master));
  float seam=rolled_width(v/.86,.022,df.y*2.33);
  facing_mat*=1.-.26*seam;
  float mask=max(pier,max(slab,reveal))*strength;
  ALBEDO=mix(ALBEDO,mix(mix(stone*.73,vec3(.077,.091,.093),reveal),facing_mat,pier),mask);
  ROUGHNESS=mix(ROUGHNESS,.54,mask);
  METALLIC=mix(METALLIC,.17+.41*step(.46,master)*pier,mask);
  EMISSION=mix(EMISSION,vec3(.022,.014,.008)*pier,mask);
  float cavity=strength*(.48*rebate+.29*band(plane.y-.875,.165,df.y));
  EMISSION*=1.-cavity;
  ALBEDO*=1.-cavity;
 }
 // Recesses, tiled stair cores, split casements and condenser baskets
 // for the generic housing stock. Keep shop entrances, special buildings,
 // night occupancy and the position of the real window grid intact.
 if(hillside_lot>.5 && !lobby && type_id>=1. && type_id<=3. && dist<920.){
  float family=fract(rn*11.967);
  float strength=(1.-smoothstep(465.,920.,dist))*(1.-.6*night);
  vec2 bw=2.*df/measure;
  float col=mod(cell.x,4.+floor(rn*2.));
  float core=1.-step(.5,col);
  float sash=rolled_width(st.x,.282+.074*rn+.193*core,bw.x);
  float lintel=rolled_width(st.y-.012,.363+.119*core,bw.y);
  float shell=max(sash,lintel);
  float sill=rolled_width(st.y-.205,.061,bw.y);
  float drip=rolled_width(st.y-.748,.109,bw.y);
  float vent=step(.28,w)*rolled_width(st.x-.625,.291,bw.x)*rolled_width(st.y-.097,.152,bw.y);
  float banding=family<.32?core:(family<.7?step(1.5,col)*step(col,2.5):lintel);
  vec3 accent=rn<.28?vec3(.174,.289,.268):(rn<.57?vec3(.416,.211,.148):(rn<.78?vec3(.186,.263,.339):vec3(.478,.391,.278)));
  vec3 plaster=mix(vec3(.619,.566,.457),vec3(.626,.643,.603),rn);
  vec3 cladding=mix(plaster,accent,banding*.88);
  cladding*=1.-.13*rolled_width(st.y-.024,.025,bw.y);
  cladding*=1.-.18*core-.19*drip-.12*vent;
  cladding=mix(cladding,vec3(.222,.231,.226),.82*vent);
  float shade=1.-.47*drip-.19*core;
  float live=clamp(strength*shell,.0,1.);
  float transom=rolled_width(st.x-.5,.025,bw.x);
  ALBEDO=mix(ALBEDO*mix(1.,.71*shade,strength),cladding,live);
  EMISSION=mix(EMISSION*mix(1.,shade*(1.-.49*transom),strength),cladding*vec3(.063,.072,.081)*(1.-.91*night),live);
  ALBEDO+=vec3(.22,.197,.164)*sill*strength*(1.-sash);
  ROUGHNESS=mix(ROUGHNESS,.78,live);
  METALLIC*=1.-live;
 }
}
