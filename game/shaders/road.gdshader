shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/skyfield.gdshaderinc"
#include "res://shaders/runoff.gdshaderinc"
uniform sampler2D bank_detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scratch : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D variation : filter_linear_mipmap, repeat_enable;
uniform sampler2D bump : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D casting : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D flecks : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray distances : filter_linear, repeat_disable;
uniform bool edges_ready=false;
uniform bool districts=false;
uniform sampler2D far_plot : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 road_center=vec2(.0);
float curb_distance(vec2 at){
 vec2 tile=floor(at/180.);
 vec2 off=abs(tile-road_center);
 if(max(off.x,off.y)>1.1)return 1.2;
 vec2 st=(at-tile*180.)/180.;
 float index=dot(mod(tile,3.),vec2(1.,3.));
 return textureLod(distances,vec3((st*512.+1.)/514.,index),0.).r*1.6-.4;
}
uniform float night=0.;
uniform float warmth=.0;
#include "res://shaders/sunline.gdshaderinc"
uniform float amber=.0;
uniform float wet=.43;
uniform float showers=.0;
uniform vec4 emitters[14];
uniform vec4 hues[14];
uniform int lamp_count=0;
// Stretch the nearest light sources along wet asphalt in the direction of their reflection.
vec3 sheen(vec3 p,vec3 view_pos,vec2 warp,float film) {
 vec3 lit=vec3(.0);
 vec2 away=-view_pos.xz+warp*.044*length(view_pos.xz);
 away/=max(.01,length(away));
 float v=abs(view_pos.y)/max(length(view_pos),.02);
 for(int i=0;i<lamp_count;i++){
  vec3 ray=emitters[i].xyz-p;
  float l2=dot(ray.xz,ray.xz);
  float range=emitters[i].w*2.6;
  if(l2>range*range || ray.y<=.0)continue;
  float reach=1.-smoothstep(.19*range,range,sqrt(l2));
  vec2 az=ray.xz*inversesqrt(max(.0001,l2));
  float h=ray.y*inversesqrt(max(.001,dot(ray,ray)));
  float angle=1.-clamp(dot(az,away),.0,1.);
  float stripe=exp2(-angle*mix(186.,562.,film));
  float tilt=v-h+warp.x*.019;
  float intensity=exp2(-tilt*tilt*10.8);
  vec4 tint=hues[i];
  lit+=tint.rgb*(tint.a*reach*stripe*intensity);
 }
 return lit;
}
float seed(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
vec2 ripples(vec2 p,float tm) {
 vec2 cell=floor(p);
 float salt=seed(cell);
 vec2 v=fract(p)-(.25+.5*vec2(salt,seed(cell+53.12)));
 float t=fract(tm*(.81+.46*salt)+salt*11.36);
 float radius=length(v);
 float d=radius-.38*t;
 float u=sin(72.*d)*exp(-abs(d)*25.)*(1.-t);
 return v/max(radius,.0001)*u*(1.-smoothstep(.20,.35,radius));
}
// Outside the harbour survey the street strips and the terrain come
// from separate meshes. Keep the core, airport and mountain paths intact.
float town_surface(vec2 wp,float height){
 float outer=max(max(-6240.-wp.x,wp.x-8100.),max(-4596.-wp.y,wp.y-3192.));
 float island=max(abs(wp.x+25400.)-4600.,abs(wp.y+2500.)-2440.);
 return smoothstep(-18.,58.,outer)*smoothstep(0.,283.,island)*(1.-smoothstep(164.,220.,height));
}
// Anti-aliased joints in metre space. At a grazing angle, retire the
// mortar gradually instead of turning the full surface into a dark stripe.
float mortar(float metric,float half_width,float pixel){
 float aa=clamp(.54*pixel,.0009,.073);
 float stroke=1.-smoothstep(half_width-aa,half_width+aa,metric);
 return stroke*min(1.,half_width/aa)*(1.-smoothstep(.037,.123,pixel));
}
uniform int kind=0;
varying vec3 world;
varying vec3 dist;
void vertex(){
 from_main=(CAMERA_VISIBLE_LAYERS&8u)==0u?1.:0.;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 dist=CAMERA_POSITION_WORLD-world;
}
void fragment(){
 vec2 wp=world.xz;
 vec2 uv=wp*.211;
 float d=length(dist);
 float near_vis=1.-smoothstep(50.,170.,d);
 float town=town_surface(wp,world.y);
 float local_finish=town*(1.-smoothstep(55.,140.,d));
 // The imported road, rail and walk strips are double-sided, with opposite
 // winding to the terrain. Backface normals can point below the street.
 // Derivatives of the camera-relative vector keep precision out at Fanling.
 bool upland=(kind==0||kind==2)&&world.y>220.;
 bool strip_top=(kind==0||kind==2||kind==4)&&town>.0;
 if(upland||strip_top){
  vec3 bank_n=cross(dFdx(dist),dFdy(dist));
  if(bank_n.y<0.)bank_n=-bank_n;
  if(bank_n.y>.00000001){
   vec3 bank=normalize(bank_n);
   if(strip_top&&!upland){
    // Surveyed strips share smoothed vertex normals across terrain cuts.
    // Unmodified HK02 strips have a constant vertical vertex normal.
    vec3 source=mat3(INV_VIEW_MATRIX)*NORMAL;
    if(source.y<0.)source=-source;
    float smooth_bank=smoothstep(.0005,.009,length(source.xz));
    // Do not light every 2 m triangulation fan as a separate facet.
    // Blend toward the surveyed vertex normal for gentle streets.
    float level=1.-smoothstep(.16,.44,length(bank.xz));
    float smooth_weight=max(smooth_bank*.97,level*town*.78);
    bank=normalize(mix(bank,source,smooth_weight));
   }
   vec3 upward=normalize(mat3(VIEW_MATRIX)*bank);
   // Do not light the underside of a viaduct as a street.
   if(upland||dot(upward,VIEW)>.0)NORMAL=upward;
  }
 }
 vec3 weather=texture(variation,wp*.036).rgb;
 float blue_dry=(1.-smoothstep(.01,.16,abs(night-.761)))*(1.-smoothstep(.02,.59,showers));
 weather=mix(weather,vec3(.5),.39*blue_dry);
 vec3 detail=texture(grain,uv).rgb;
 vec3 color=detail;
 float fine=texture(variation,wp*.31).g;
 float r=.76;
 float strip=0.;
 float m=0.;
 vec3 geology=texture(variation,wp*.107+weather.rb*.023).rgb;
 vec3 cavity=vec3(.86,.75,.0);
 if(kind<3||kind==4||kind==8)cavity=texture(arm,uv).rgb;
 float catchment=weather.r*.535+weather.g*.09+geology.b*.241+fine*.089+detail.g*.045;
 float pools=smoothstep(.601-wet*.367,.757-wet*.367,catchment);
 float film=smoothstep(.045,.812,wet);
 float puddles=wet*(.092+.118*film+.869*pools);
 float casting_mask=.0;
 vec2 relief=vec2(.0);
 float grate_height=0.;
 float repair=0.;
 float rail_drain=0.;
 float verge=0.;
 if(kind==0){
  float lane_open=(COLOR.g>.996 && COLOR.r<.004 && COLOR.b<.004)?smoothstep(.2,.91,COLOR.a):1.;
  float width=max(2.,UV2.x);
  float lanes=max(1.,floor(mod(UV2.y+.01,10.)));
  float uni=step(9.99,UV2.y);
  float service=step(.31,fract(UV2.y+.001));
  float lane_size=width/lanes;
  float x=UV.x;
  float edge=min(x,width-x);
  float lane=min(fract(x/lane_size),1.-fract(x/lane_size))*lane_size;
  float median=abs(x-width*.5);
  float ar=max(.008,fwidth(x)*.56);
  float across=1.-smoothstep(.06-ar,.06+ar,lane);
  float along=fract(.154*UV.y+.27);
  float line_aa=clamp(.073*fwidth(UV.y),.005,.13);
  float dash=1.-smoothstep(.19-line_aa,.19+line_aa,abs(along-.19));
  float line=across*dash*step(.5,edge);
  // On a three-lane road a third solid stripe at half width bisected
  // the middle lane. Keep a central divider only on even two-way roads.
  float lip=edges_ready?curb_distance(wp):edge;
  // The distance atlas does not extend into the territory d-tiles.
  // Use the local cross-section only for aggregate, not paint at junctions.
  verge=1.-smoothstep(.04,.52,edge+.042*(geology.g-.5));
  float dx=clamp(.547*fwidth(lip),.006,.512);
  float double_yellow=min(abs(lip-.228),abs(lip-.424));
  // A coverage average at distance prevents two ten-centimetre strokes
  // from coalescing into one very bright band.
  float yline=1.-smoothstep(.049-dx,.049+dx,double_yellow);
  yline*=1.-.608*smoothstep(.063,.214,dx);
  yline*=1.-smoothstep(58.,137.,d);
  float center=step(1.96,lanes)*(1.-uni)*(1.-smoothstep(.074-ar,.074+ar,median));
  center*=1.-mod(lanes,2.)*town;
  float border=1.-smoothstep(.043,.216,lip);
  float ditch=1.-smoothstep(.11,.673,lip);
  float wheeltrack=.116*exp(-pow(abs(lane-.71+.066*weather.g)*4.,2.));
  wheeltrack*=lane_open;
  verge*=lane_open;
  float segment=floor(UV.y*.135);
  float patch_seed=seed(vec2(segment,width));
  vec2 seam_pos=vec2(fract(UV.x/width)-.43+.23*(patch_seed-.5),fract(UV.y*.135)-.46);
  float patch_d=max(abs(seam_pos.x)-.134,abs(seam_pos.y)-.173);
  repair=(1.-smoothstep(.0,.0062,patch_d+.042*(geology.b-.5)+.009*(fine-.5)))*step(.76,patch_seed)*near_vis;
  vec3 cr=texture(scratch,wp*.072).rgb;
  color=mix(detail*.84,cr*.34,smoothstep(.28,.88,weather.g));
  color*=.76+.33*weather.r+.18*weather.b;
  color*=1.-wheeltrack*1.42;
  color=mix(color,vec3(.046,.052,.057)*(.86+detail.g*2.19),repair*.74);
  float seam=abs(sin(.31*x+UV.y*.357+weather.b*1.21+geology.r*.76));
  color*=1.-.23*near_vis*smoothstep(.54,.87,weather.b)*(1.-smoothstep(.001,.017,seam));
  color*=vec3(.83,.918,1.014)*(.82+.21*cavity.r+.131*geology.g);
  color*=1.-.161*ditch-.145*border;
  // The core distance atlas stops at the edge of the survey. A white
  // fallback tile is not a measured kerb. Use the actual strip width for
  // aggregate only, never for yellow lines or grates across side streets.
  float shoulder_grit=1.-smoothstep(.02,.43,edge+.077*(geology.g-.5));
  vec3 asphalt=vec3(.128,.125,.116)*(.67+.49*fine+.26*cavity.r);
  float shoulder_weight=.21+.35*shoulder_grit;
  color=mix(color,asphalt,local_finish*shoulder_weight*(1.-.76*repair));
  // A single continuous roll of asphalt, anchored in metre space. Avoid
  // resetting the patch pattern on every short source way or tile.
  vec2 offset=mat2(vec2(.78,.626),vec2(-.626,.78))*wp*.124;
  vec3 basalt=texture(grain,offset).rgb;
  float strata=.47*weather.g+.26*geology.r+.27*weather.b;
  vec3 mixstone=mix(detail,basalt,.28+.33*strata);
  vec3 course=mixstone*.57+cr*.085+vec3(.040,.044,.046);
  course*=vec3(.964,.99,1.0)*(.827+.195*strata+.134*cavity.r);
  course*=1.-.56*wheeltrack;
  float dust=verge*(.27+.37*geology.g);
  course=mix(course,vec3(.105,.092,.073)*(.61+.42*fine+.29*cavity.r),dust);
  // The edge of an individual source strip can end in the middle of
  // another lane. Use only a subtle dust margin away from intersections.
  course*=1.-.075*(1.-smoothstep(.0,.17,edge))*lane_open;
  color=mix(color,course,town);
  repair*=1.-town;
  float bead=smoothstep(.137,.251,geology.r*.53+.38*fine+detail.r*.49);
  float wear=clamp(.11+.351*fine+cavity.r*.73+.4*detail.g,.0,.95)*bead;
  wear*=.85+.15*step(.059,detail.r);
  vec3 grit=texture(flecks,wp*.616).rgb;
  float chips=smoothstep(.134,.923,grit.b+grit.r*.43+.124*(weather.g-.5));
  wear*=1.-(.203+.189*ditch)*chips;
  strip=lane_open*max(line,center)*(1.-service)*near_vis*smoothstep(.71,1.04,lip);
  color=mix(color,vec3(.91,.91,.83),strip*wear);
  color=mix(color,vec3(.886,.542,.074)*(.797+.314*grit.r),yline*near_vis*wear*(1.-service));
  strip=max(strip,yline*near_vis*(1.-service));
  // Accumulated splash stops at each real stone, including on a bend.
  vec3 trough=vec3(.099,.096,.083)*(.533+.581*grit.r+.484*detail.g);
  float fine_dust=clamp((grit.g-.35)*.71+.51*grit.b,.0,1.);
  color=mix(color,trough,border*(.36+.363*grit.g));
  color*=1.-.329*(1.-smoothstep(-.03,.12,lip));
  color=mix(color,vec3(.156,.116,.071),ditch*fine_dust*.427*(1.-strip*.632));
  puddles+=ditch*wet*(.12+.064*weather.g);
  // Weathered narrow upland service roads retain dusty aggregate and a
  // gravel verge after the road paint falls below pixel coverage.
  float hill=smoothstep(280.,505.,world.y)*(1.-smoothstep(4.,6.,width));
  float shoulder=1.-smoothstep(.07,.56+min(ar,.29),edge+.13*(geology.g-.5));
  vec3 chip=vec3(.157,.155,.139)*(.64+.37*weather.g+.32*geology.r);
  chip=mix(chip,vec3(.135,.126,.072)*(.72+.48*grit.g),shoulder);
  color=mix(color,chip,hill*(.27+.59*smoothstep(13.,119.,d))*(1.-strip));
  r=.48+fine*.106-wheeltrack+cavity.g*.213+repair*.132;
  // A repeated cover on each short slip lane produced crescents where
  // two strips overlap. Keep ironwork on full-width straight runs.
  if(d<51. && lane_open>.96 && (town<.01 || (width>5.2 && service<.5 && UV.y>7.))){
   // Cast covers and continuous slotted gullies in road-local metric UVs.
   vec2 drain=vec2((lip-.358)/.419,(fract((UV.y+.71)/14.6)-.5)*14.6/.691);
   vec2 hole=vec2(x-width*.369,(fract((UV.y+2.23)/23.4)-.5)*23.4)/.831;
   float dr=step(max(abs(drain.x),abs(drain.y)),.49);
   vec2 feature=mix(hole,drain,dr);
   float rad=mix(length(hole),max(abs(drain.x),abs(drain.y)),dr);
   if(rad<.767){
    vec2 tile=vec2(dr*.5,0.)+clamp(feature+.5,.008,.992)*vec2(.5,1.);
    vec3 iron=texture(casting,tile).rgb;
    float gate=(1.-smoothstep(23.,51.,d));
    gate*=mix(1.,.62,town);
    float edge_width=clamp(d*.00086,.005,.044);
    casting_mask=(1.-smoothstep(.475-edge_width,.475+edge_width,rad))*gate;
    color*=1.-.46*exp(-abs(.471-rad)*17.)*gate;
    grate_height=iron.b;
    float foundry=iron.b*(.587+.76*iron.b)*(.89+fine*.814);
    color=mix(color,vec3(.098,.087,.077)*(.289+foundry*1.56),casting_mask);
    relief=(iron.rg-.5)*casting_mask;
    m+=.59*casting_mask;
    r=mix(r,.45-.2*iron.b,casting_mask);
   }
  }
  puddles*=clamp(1.-wheeltrack*1.25-repair*.61,.12,1.);
  puddles*=1.-.74*casting_mask;
  puddles+=.042*strip*film;
 }
 if(kind==1){
  vec3 c=texture(scratch,wp*.011).rgb;
  color*=vec3(.91,.97,1.06)*(1.02+.34*weather.r+.39*c.r);
  puddles*=.813;
  vec2 edge=abs(fract(wp*.95)-.5);
  float seam=smoothstep(.484,.497,max(edge.x,edge.y));
  color*=1.-seam*.63*near_vis;
  r=.7;
  // Outside the streamed paving radius the grey slab still carries the
  // mapped streets, piers, shaded courtyards, tree crowns and promenades.
  // Use the same albedo and coordinates in reflected harbour views.
  if(districts&&d>224.){
   vec2 scan=(wp+vec2(6912.,4864.))/vec2(15360.,8640.);
   vec2 topo=texture(far_plot,scan).rg;
   float rgb_base=.019+.247*topo.r;
   float asphalt=1.-smoothstep(.139,.468,topo.r);
   float yard=smoothstep(.228,.919,topo.g);
   vec3 old_paving=vec3(.957,.944,.903)*rgb_base;
   vec3 garden=mix(vec3(.022,.046,.037),vec3(.108,.148,.077),weather.g*.584+fine*.23+topo.r*.155);
   vec3 mineral=mix(old_paving,old_paving*vec3(.453,.553,.656),asphalt);
   vec3 cluster=mix(mineral,garden,yard)*(.686+.438*weather.g+.443*c.r+.27*geology.g);
   if(amber>.0){
    float sun_gap=in_light(world+vec3(.0,2.1,.0));
    cluster*=mix(vec3(.166,.243,.321),vec3(1.,.932,.851),sun_gap*.72+.28);
   }
   float scale=smoothstep(244.,849.,d);
   float tower=smoothstep(36.,262.,CAMERA_POSITION_WORLD.y);
   float blend=scale*(.615+.385*tower);
   color=mix(color,cluster,blend);
   puddles*=1.-.811*blend;
   r+=.136*blend;
   float lane=asphalt*smoothstep(.28,.61,weather.g)*(1.-yard);
   float after=smoothstep(.61,1.,night);
   float glow=lane*night*.094;
   glow+=after*asphalt*(.017+.052*lane+.162*smoothstep(.56,.73,geology.g));
   EMISSION=vec3(1.,.507,.158)*glow*blend;
  }
 }
 if(kind==2){
  float edge_dist=min(UV.x,abs(UV2.x-UV.x));
  float trail=smoothstep(240.,432.,world.y);
  color=mix(color,vec3(.184,.154,.112)*(.63+.61*weather.g+.19*geology.r),trail*.86);
  color*=.89+.216*weather.r+.28*weather.b;
  // Small running-bond pavers follow the surveyed path, not world axes.
  // Leave distant mosaics to the existing mipmapped material.
  vec2 span_px=fwidth(UV);
  float curb=1.-smoothstep(.039,.23,edge_dist);
  color=mix(color,vec3(.158,.156,.146)*(.79+detail.g*2.),curb*.73);
  puddles*=.882;
  color=mix(color,texture(scratch,wp*.17).rgb*1.12,smoothstep(.49,.88,weather.x)*.16);
  r=.74;
  if(local_finish>.0){
   // World-aligned bond keeps the tessellation invisible through joins.
   vec2 course_uv=mat2(vec2(.866025,.5),vec2(-.5,.866025))*wp;
   span_px=fwidth(course_uv);
   float row=floor(course_uv.x/.184);
   vec2 course=vec2(course_uv.x/.184,course_uv.y/.368+.5*mod(row,2.));
   vec2 joint=abs(fract(course+.5)-.5)*vec2(.184,.368);
   float grout=max(mortar(joint.x,.004,span_px.x),mortar(joint.y,.004,span_px.y));
   float batch=seed(floor(course))-.5;
   float paver_vis=1.-smoothstep(.061,.324,max(span_px.x,span_px.y));
   vec3 clay=vec3(.193,.165,.14)*(.61+fine*.31+1.92*detail.g+.17*geology.b);
   clay*=1.+paver_vis*.259*batch;
   vec3 foot=mix(color,clay,.635)*(1.-.454*grout);
   float cut=abs(fract(UV.y/.923+.5)-.5)*.923;
   float seam=mortar(cut,.006,span_px.y);
   float border=1.-smoothstep(.131,.162,edge_dist);
   vec3 edging=vec3(.284,.248,.211)*(.667+.29*fine+.93*detail.g)*(1.-.53*seam);
   foot=mix(foot,edging,border);
   foot*=1.-.49*mortar(abs(edge_dist-.157),.009,span_px.x);
   color=mix(color,foot,local_finish);
   r+=local_finish*(.044+.034*grout);
  }
 }
 if(kind==3){
  color=texture(grain,wp*.089).rgb*vec3(.93,1.03,.66)*(.88+weather.b*.56);
  r=.98;puddles=0.;
  float gap=in_light(world+vec3(.0,3.4,.0));
  vec2 grove=texture(variation,wp*.0081).gb;
  float wild=texture(variation,wp*.023+grove*.037).g;
  float canopy_shade=.713+.456*grove.x+.334*(wild-.487);
  color*=canopy_shade;
  if(amber>.0){
   color*=vec3(.747,.706,.746)*(.416+.584*gap);
   color+=vec3(.011,.014,.017)*(.478+.411*grove.g);
  }
 }
 if(kind==4){
  // The support slab sits below adjacent routes. Only gaps in the road
  // network expose it, so use the same wet asphalt and world-space grain.
  vec3 aggregate=texture(scratch,wp*.072).rgb;
  vec3 road_film=mix(detail*.84,aggregate*.34,smoothstep(.28,.88,weather.g));
  road_film*=.76+.33*weather.r+.18*weather.b;
  road_film*=vec3(.83,.918,1.014)*(.82+.21*cavity.r+.131*geology.g);
  float bed=step(.5,UV2.x);
  float gap=abs(UV.x);
  float dx=clamp(fwidth(UV.x)*.533,.00086,.183);
  float loose=smoothstep(.009,.076,dx);
  float grit=texture(variation,wp*1.582).g;
  float joint=(abs(fract(UV.y*.2346+.293*UV2.y)-.5)*4.262);
  float length_blur=clamp(fwidth(UV.y)*.517,.00083,.12);
  float across=(1.-smoothstep(.008-length_blur,.008+length_blur,joint))*(1.-smoothstep(.009,.089,length_blur));
  vec3 paving=road_film*vec3(1.29,1.197,1.068)*(.87+.44*grit)+vec3(.018,.018,.017)*(.81+geology.r*.338);
  // A cast track bed drains to the recess along either rail. The worn
  // rail heads still reflect the sky. Avoid a continuous black puddle
  // on the coarse concrete or painting any road markings here.
  if(local_finish*bed>.0){
   float joint_cut=mortar(joint,.009,length_blur*2.);
   vec3 deck=vec3(.246,.236,.211)*(.546+.414*grit+.31*geology.g+.81*detail.g);
   float chamfer=1.-smoothstep(.034,.161,abs(gap-.552));
   float drain=mortar(abs(gap-1.283),.046,dx*2.);
   float spacing=abs(fract(UV.y*1.575+.5)-.5)/1.575;
   float clip=mortar(spacing,.073,length_blur*2.)*mortar(abs(gap-.71),.064,dx*2.);
   float outlet=mortar(spacing,.038,length_blur*2.)*drain;
   deck*=1.-.43*joint_cut-.24*drain-.45*outlet-.28*chamfer;
   deck=mix(deck,vec3(.062,.056,.046)*(.579+grit),clip);
   paving=mix(paving,deck,local_finish*.901);
   rail_drain=local_finish*(1.-max(drain,chamfer));
  }
  float cracked=1.-smoothstep(.003,.012+dx,abs(gap-.702)+.004*grit);
  paving*=1.-.31*cracked-.371*across;
  float crushed=1.-smoothstep(.03,.179,abs(gap-.55));
  paving*=1.-.2*crushed;
  float grout=1.-smoothstep(.063-dx,.09+dx,abs(gap-.542));
  float rust=clamp(.09+.651*smoothstep(.25,.76,geology.b)+.136*sin(UV.y*3.1),.0,1.);
  vec3 oxidized=mix(vec3(.022,.023,.024),vec3(.127,.065,.037),rust)*(.47+grit*.63);
  paving=mix(paving,oxidized,grout*.97);
  float flange=1.-smoothstep(.019-dx,.019+dx,abs(gap-.514));
  float rim=1.-smoothstep(.007-dx,.007+dx,abs(gap-.486));
  float top=1.-smoothstep(.026-dx,.026+dx,abs(gap-.558));
  float bright=1.-smoothstep(.011-dx,.011+dx,abs(gap-.559));
  float steel=clamp(top+rim*.59,.0,1.);
  paving=mix(paving,vec3(.004,.006,.008),flange*.93);
  float brushing=texture(variation,vec2(gap*23.,UV.y*.031)).g;
  vec3 alloy=mix(vec3(.279,.258,.228),vec3(.537,.547,.53),bright*.78+.146*brushing);
  alloy*=.797+.187*grit+.276*brushing;
  paving=mix(paving,alloy,steel*(1.-.77*loose));
  color=mix(road_film,paving,bed);
  m=(steel*.938+grout*.043)*bed*(1.-loose*.911);
  r=mix(.572+fine*.102,.211+.118*brushing,m);
  r+=.192*rail_drain;
  puddles*=1.-bed*steel*.47-.42*rail_drain;
 }
 if(kind==5){
  float h=max(0.,world.y);
  vec3 facet=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
  float slope=1.-abs(facet.y);
  // Translate the large aerial texture by drainage basin. Two oblique
  // projections keep the exposed rock striations off the city grid.
  vec2 basin=texture(variation,vec2(wp.x*.00073+wp.y*.00044,wp.y*.00073-wp.x*.00044)).rg-.5;
  vec2 bed=vec2(wp.x*.88+wp.y*.47,wp.y*.88-wp.x*.47);
  vec3 moss=texture(grain,bed*.0023+basin*.23).rgb;
  float forest=clamp(.5+basin.x,.0,1.);
  color=mix(vec3(.028,.087,.054),vec3(.151,.19,.073),clamp(moss.g*2.2+forest*.42,0.,1.));
  color*=.72+weather.r*.48+moss.r*1.35;
  color*=mix(.89,1.18,smoothstep(75.,500.,h));
  r=.98;puddles=0.;
  float gap=in_light(world+vec3(.0,3.4,.0));
  vec2 grove=texture(variation,bed*.0081+basin*.16).gb;
  vec2 fracture=vec2(dot(wp,vec2(.064,-.035)),h*.134+dot(wp,vec2(.008,.017)));
  vec2 joint=texture(variation,fracture+grove*.066).rg;
  float wild=joint.g;
  float canopy_shade=.713+.456*grove.x+.334*(wild-.487);
  float woodland=smoothstep(79.,147.,h)*(1.-.77*slope);
  vec3 shrub=mix(vec3(.019,.048,.044),vec3(.092,.107,.061),clamp(.835*forest+.318*grove.g,.0,1.));
  color=mix(color,shrub*(.64+weather.r*.426+geology.g*.237),woodland*.814);
  color*=canopy_shade;
  float cleft=smoothstep(.124,.286,slope+.137*basin.y+.081*(wild-.5)+.109*(grove.x-.5));
  vec3 granite=mix(vec3(.088,.081,.069),vec3(.222,.202,.169),smoothstep(.22,.71,joint.r+.212*basin.y));
  color=mix(color,granite*(.66+.53*wild+.23*geology.g),cleft*.91);
  if(amber>.0){
   color*=vec3(.747,.706,.746)*(.416+.584*gap);
   color+=vec3(.011,.014,.017)*(.478+.411*grove.g);
  }
 }
 if(kind==7){
  // Aerial grass, scrub, cliffs, reservoirs and paved ground share a continuous elevation mesh.
  vec3 facet=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
  float slope=1.-abs(facet.y);
  vec2 bed=vec2(wp.x*.88+wp.y*.47,wp.y*.88-wp.x*.47);
  vec2 cell=texture(variation,vec2(wp.x*.00073+wp.y*.00044,wp.y*.00073-wp.x*.00044)).rg;
  vec3 moss=texture(grain,bed*.0023+(cell-.5)*.23).rgb;
  vec3 stone=texture(scratch,wp*.224).rgb;
  float brush=clamp(moss.g*2.9+cell.r*.46,.0,1.);
  float fx=COLOR.r;
  vec2 grove=texture(variation,bed*.0081+(cell-.5)*.16).gb;
  vec2 fracture=vec2(dot(wp,vec2(.064,-.035)),world.y*.134+dot(wp,vec2(.008,.017)));
  vec2 seams=texture(variation,fracture+grove*.066).rg;
  float rock=smoothstep(.124,.286,slope+.137*(cell.g-.5)+.081*(seams.g-.5)+.109*(grove.x-.5));
  vec3 scrub=mix(vec3(.019,.058,.037),vec3(.14,.174,.068),brush);
  scrub*=.87+weather.r*.27+detail.r*.68;
  vec3 granite=mix(vec3(.088,.081,.069),vec3(.222,.202,.169),smoothstep(.22,.71,seams.r+.212*(cell.g-.5)));
  scrub=mix(scrub,granite*(.66+.53*seams.g+.23*geology.g),rock*.94);
  scrub*=1.-COLOR.g*.204;
  vec3 laurel=mix(vec3(.011,.037,.023),vec3(.098,.128,.046),smoothstep(.21,.78,grove.r*.59+cell.g*.41));
  float fern=smoothstep(.09,.71,grove.g+.17*stone.g-.21*facet.z);
  scrub=mix(scrub,laurel*(.69+.63*fern),.47*(1.-rock));
  scrub*=.773+.281*grove.r+.32*seams.g;
  scrub*=mix(vec3(1.),vec3(1.046,1.014,.945),smoothstep(455.,825.,world.y)*(1.-rock));
  // Broken granite, scrub and shaded gullies above the Kowloon basin.
  float ridge=smoothstep(33.,161.,world.y)*(1.-smoothstep(4900.,9200.,distance(wp,vec2(3070.,-5250.))));
  if(ridge>.0){
   vec3 outcrop=texture(grain,fracture*.061+.042*grove).rgb;
   float scree=smoothstep(.11,.38,slope+.21*(seams.g-.52)+.13*(cell.r-.47));
   vec3 valley=mix(vec3(.022,.053,.023),vec3(.108,.146,.061),smoothstep(.22,.83,grove.g*.57+seams.g*.43));
   valley*=.79+.48*cell.r+.19*grove.x;
   vec3 bluff=mix(granite,outcrop,.38)*(.62+seams.x*.56);
   scrub=mix(scrub,mix(valley,bluff,scree),ridge*.76);
  }
  float joint=max(abs(fract(wp.x*.788)-.5),abs(fract(wp.y*.788)-.5));
  vec3 city=stone*vec3(.935,.971,1.036)*(.858+weather.r*.24+fine*.314);
  city*=1.-smoothstep(.487,.497,joint)*near_vis*.51*(1.-local_finish);
  // The city term only contributes on mapped hardscape. A stretcher
  // bond and occasional dark granite courses break up large aprons.
  // The original granite photograph contains a 3 x 2 grid. Align
  // its own joints to our courses, including the half-block offset.
  vec2 tile_m=vec2(.6,.9);
  vec2 uv_x=dFdx(dist.xz)/1.8;
  vec2 uv_y=dFdy(dist.xz)/1.8;
  vec2 span_px=(abs(uv_x)+abs(uv_y))*1.8;
  if(local_finish>.0 && fx<.91 && COLOR.b<.411){
   vec2 slab_uv=wp/tile_m;
   float row=floor(slab_uv.y);
   slab_uv.x+=.5*mod(row,2.);
   vec2 dist_to_joint=abs(fract(slab_uv+.5)-.5)*tile_m;
   float mortar_line=max(mortar(dist_to_joint.x,.006,span_px.x),mortar(dist_to_joint.y,.006,span_px.y));
   float slab_var=seed(floor(slab_uv))-.5;
   float close_stone=1.-smoothstep(.126,.44,max(span_px.x,span_px.y));
   vec3 tile=textureGrad(scratch,slab_uv/vec2(3.,2.),-uv_x,-uv_y).rgb;
   vec3 block_colour=tile*vec3(1.139,1.177,1.165)+vec3(.042,.042,.038);
   block_colour*=.889+.197*weather.r+.108*geology.g+slab_var*close_stone*.194;
   block_colour*=1.-mortar_line*.512;
   float dark_course=step(9.5,mod(row,11.))*close_stone;
   block_colour*=1.-.122*dark_course;
   city=mix(city,block_colour,local_finish);
  }
  // Terrain classifications include a broad cleared area around narrow
  // upland paths. Keep level summits paved but recover scrub on the slopes.
  float bank=smoothstep(325.,613.,world.y)*smoothstep(.006,.067,slope);
  float cover=max(fx,bank*(.712+.176*grove.g+.141*(seams.g-.5)));
  // At hillside stations the coarse urban mask can carry a granite plaza
  // up the hillside. Expose the planted bank only on steep, inland ground.
  // Individual pavements and streets are drawn by separate meshes.
  float steep=town*smoothstep(.034,.079,slope+.012*(seams.g-.5))*(1.-smoothstep(.06,.18,COLOR.b));
  cover=max(cover,steep*(.883+.11*grove.y));
  // Aerial ground cover has no blade-scale structure at eye height.
  if(d<88.){
   vec3 sod=texture(grain,bed*.116+grove*.024).rgb;
   vec3 grit=texture(bank_detail,bed*.259+seams*.011).rgb;
   vec3 fleck=clamp(.52+1.89*sod+.88*grit,vec3(.47),vec3(1.68));
   float nearness=1.-smoothstep(26.,86.,d);
   float relief=clamp(dot(grit,vec3(.94,2.62,.44))+.51,.56,1.47);
   float exposure=smoothstep(.36,.81,geology.g*.6+weather.g*.28+slope*.97);
   vec3 soil=mix(scrub*fleck*vec3(.87,.94,.89),grit*vec3(.81,.78,.62),exposure*.67);
   scrub=mix(scrub,soil*relief,nearness);
  }
  color=mix(city,scrub,smoothstep(.18,.849,cover+weather.g*.112-.04));
  if(COLOR.b>.19){
   float shore=smoothstep(.59,.92,COLOR.b);
   vec3 lake=vec3(.024,.107,.115)*(.654+fine*.78);
   vec3 sand=vec3(.454,.354,.239)*(.728+detail.g*1.41);
   color=mix(color,mix(lake,sand,shore),smoothstep(.2,.407,COLOR.b));
  }
  if(districts&&d>597.){
   vec2 scan=(wp+vec2(37443.,31683.))/vec2(72582.,50118.);
   float lit=texture(far_plot,scan).r;
   float lane=smoothstep(.064,.745,lit)*smoothstep(615.,1422.,d);
   color=mix(color,vec3(.065,.071,.073)*(.724+.48*weather.g),lane);
   EMISSION=vec3(.884,.508,.192)*lane*night*(.038+.125*geology.g+.108*step(.75,weather.r));
  }
  float hard=(1.-fx)*(.712+.288*near_vis)*(1.-steep);
  color*=mix(1.,.766,hard*wet);
  float paving=local_finish*hard*(1.-smoothstep(.09,.19,COLOR.b));
  r=.887-.299*hard-.224*wet*hard+.175*paving;
  float garden_dry=max(town,blue_dry)*(1.-smoothstep(.04,.61,showers));
  puddles*=hard*(1.-.253*paving)*(1.-.855*garden_dry);
  r=mix(r,max(r,.78),garden_dry);
  if(d<82.){
   vec2 bump_t=(texture(bump,wp*.34).xy-vec2(.5))*(.032+.064*fx);
   vec3 nw=normalize((INV_VIEW_MATRIX*vec4(NORMAL,.0)).xyz);
   vec3 tu=normalize(cross(nw,vec3(.0,.0,1.)));
   if(length(cross(nw,vec3(.0,.0,1.)))<.01)tu=vec3(1.,.0,.0);
   vec3 tv=normalize(cross(tu,nw));
   NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(nw+tu*bump_t.x+tv*bump_t.y));
  }
 }
 if(kind==8){
  float width=UV2.x;
  float across=abs(UV.x-width*.5);
  float verge=width*.5-across;
  float t=UV.y;
  float blur=clamp(.511*fwidth(UV.x),.016,1.55);
  float along=clamp(.48*fwidth(t),.029,3.);
  float white=1.-smoothstep(.45-blur,.45+blur,abs(verge-.746));
  float center=1.-smoothstep(.463-blur,.463+blur,across);
  float dash=1.-smoothstep(15.-along,15.+along,abs(mod(t,55.)-27.5));
  float touchdown=1.-smoothstep(11.-along,11.+along,abs(mod(t,152.4)-11.));
  float mark=1.-smoothstep(1.13-blur,1.13+blur,abs(across-9.68));
  float grooves=abs(mod(t,6.11)-.074);
  float abrasion=smoothstep(.0,6.78,abs(across-4.741-.71*weather.r));
  vec3 concrete=texture(scratch,wp*.097).rgb;
  color=mix(concrete*.48,detail*1.25,.491)*vec3(.894,.966,1.017);
  color*=.737+.32*weather.g+.31*geology.g;
  color*=1.-.186*near_vis*(1.-smoothstep(.013,.064,grooves));
  if(UV2.y<1.5){
   strip=max(max(white,center*dash),mark*touchdown);
   color*=.542+.458*abrasion;
   color=mix(color,vec3(.784,.757,.711),strip*(.561+.327*fine));
   // Long tyre deposits, transverse paving joints and inset centre lights.
   // Filter at the pixel footprint so the seams disappear before they alias.
   float track=across+.19*sin(t*.018)+.11*weather.r;
   float rubber=texture(variation,vec2(track*.29,t*.013)).r;
   float skid=1.-smoothstep(.26,1.71,min(abs(track-5.51),abs(track-3.84)));
   skid*=.55+.45*sin(t*.051+11.*rubber);
   float pitch=abs(mod(t+3.055,6.11)-3.055);
   float joint=1.-smoothstep(.027-along,.027+along,pitch);
   float repair=.77+.23*sin(floor(t/6.11)*89.+.7);
   color*=1.-.46*skid*rubber-.40*joint*repair*(1.-smoothstep(.06,.44,along));
   color*=1.-.032*repair;
   float inset=length(vec2(across-.64,mod(t+7.5,15.)-7.5));
   float lens=1.-smoothstep(.10-blur,.10+blur,inset);
   float rim=1.-smoothstep(.19-blur,.19+blur,inset);
   color=mix(color,vec3(.079,.083,.086),rim*(1.-smoothstep(.24,1.2,blur)));
   float lamp=step(.42,verge)*step(verge,1.16)*step(59.6,mod(t,60.));
   EMISSION=vec3(1.,.927,.785)*(lamp+lens*(1.-smoothstep(.16,.69,along)))*(1.64+night*5.1);
  }else{
   float edge=abs(abs(verge-.765)-.271);
   float taxi=1.-smoothstep(.102-blur,.102+blur,min(across,edge));
   if(UV2.y>2.5)taxi=1.-smoothstep(.098-blur,.098+blur,across);
   color=mix(color,vec3(.844,.582,.029),taxi*(.811+.146*fine));
   float lamp=step(14.5,mod(t,15.))*step(across,.18);
   EMISSION=vec3(.014,1.,.483)*lamp*(.41+night*4.08);
  }
  float distance_fade=smoothstep(46.,179.,d);
  puddles*=1.-.874*distance_fade;
  r=.633+.238*cavity.g+.048*distance_fade;
 }
 if(kind==6){color=texture(grain,UV).rgb*pow(COLOR.rgb,vec3(2.2));}
 if(kind<3||kind==4||kind==8){
  color*=mix(1.,.745,wet)*mix(1.,.77,puddles)*(.837+.211*cavity.r);
  AO=clamp(cavity.r*1.18,.32,1.);
  r-=wet*.064;
 }
 // Water stays in the low, worn portions of the footway. Rock grains
 // above it keep a broad specular lobe, even after a heavy shower.
 float pool=0.;
 if((kind==0||kind==2||kind==4)&&d<78.){
  float hollows=texture(variation,wp*vec2(.208,.113)+weather.rg*.14).b;
  float cover=.472*hollows+.407*weather.g+.121*geology.r;
  pool=smoothstep(.524,.681,cover+.073*showers)*wet*(1.-smoothstep(36.,78.,d));
  pool*=1.-.89*casting_mask-.71*rail_drain;
  puddles=clamp(puddles+pool*(kind==2?.387:.471),.0,1.);
  color*=1.-.26*pool;
 }
 // The walk and carriageway already darken for wet aggregate. Limit
 // overlapping thin films on the porous high spots, keeping puddles,
 // ripples, real reflections and the specular rail head.
 if(kind==0||kind==2||kind==4){
  float porous=local_finish*(1.-smoothstep(.29,.75,pool))*(1.-m)*(1.-.84*strip);
  puddles*=1.-porous*(kind==2?.365:.17);
  color*=1.+porous*wet*(kind==2?.236:.111);
 }
 // In fair weather, retain damp aggregate without a uniform clear film.
 // Restore broad reflections under actual showers and in drain channels.
 float absorb=max(town*(1.-smoothstep(.06,.69,showers)),blue_dry);
 if(kind==0||kind==2){
  float pore=absorb*(1.-casting_mask);
  float soak=clamp(.23+.32*verge+.42*pool,.0,1.);
  puddles*=mix(1.,soak,pore);
  pool*=mix(1.,.44,pore);
  r=mix(r,.74+.08*cavity.g-.075*strip,pore);
 }
 if(kind==0||kind==2||kind==7||kind==4||kind==8){
  vec4 field=skyfield(world,amber);
  float distant=smoothstep(68.,166.,d);
  if(field.w>.0){
   if(kind==7){
    float urban=clamp(.92-COLOR.r*.86,0.,1.);
    float collective=clamp(.2+weather.g*.52+geology.r*.72,.0,1.);
    vec3 paving=mix(vec3(.212,.217,.206),vec3(.323,.289,.245),collective);
    vec3 brush=mix(vec3(.041,.096,.061),vec3(.148,.163,.091),collective);
    color=mix(color,mix(brush,paving,urban),.58*field.w*(1.-smoothstep(.16,.5,COLOR.b))*distant);
    color=mix(color,vec3(.235,.228,.211)*(.81+.57*weather.g),smoothstep(.01,.64,field.z)*.731*distant);
   }else if(kind==0||kind==2||kind==4){
    color=mix(color,vec3(.118,.128,.126)*(.774+.47*weather.g)*(1.-wet*.32),.621*distant*field.w);
   }
   float ground_key=mix(1.,field.x,distant*(1.-.82*night));
   color*=mix(vec3(.359,.461,.593),vec3(1.0),ground_key)*mix(.39,1.,field.y);
   EMISSION+=vec3(.019,.035,.051)*(1.-ground_key)*(1.-night);
  }
 }
 ALBEDO=clamp(color,vec3(.001),vec3(.93));
 // Preserve the mineral grain under the low sun. Keep the tight
 // specular lobe on the pools, leave the porous stone comparatively dry.
 float sunset=smoothstep(.52,.957,warmth)*(1.-.703*showers);
 float dry=kind==0||kind==4?.0:1.;
 float matte=.222+sunset*(.089+dry*.108+.038*(fine-.5));
 ROUGHNESS=clamp(r-puddles*(.72-.11*sunset),max(.083,matte-.32*pool),.96);
 // Water is dielectric: use Clearcoat for thin wet film instead of metallic tinting.
 METALLIC=clamp(m,0.,.98);
 float wet_coat=clamp(puddles*.82+wet*.18+pool*.25,.0,1.)*(1.-casting_mask*.7);
 float aerial=smoothstep(32.,194.,CAMERA_POSITION_WORLD.y-world.y);
 if(kind==0||kind==2){
  wet_coat*=1.-.72*absorb;
  ROUGHNESS=max(ROUGHNESS,(.62-.31*pool)*absorb*(1.-casting_mask));
 }
 CLEARCOAT=wet_coat*(1.-aerial);
 ROUGHNESS=mix(ROUGHNESS,max(ROUGHNESS,.78),aerial);
 CLEARCOAT_ROUGHNESS=clamp(.09+.28*(1.-puddles)+.06*sunset,.06,.45);
 SPECULAR=(1.-aerial*.73)*(.28+puddles*.14)*(1.-(.15+.18*dry)*sunset);
 if((kind==0||kind==1||kind==2||kind==4||kind==8) && near_vis>0.){
  vec3 wave=texture(bump,uv).xyz*2.-1.;
  if(kind==4)wave.xy*=1.-m*.973;
  vec2 off=vec2(.0);
  if(showers>.02 && d<32.){
   off=(ripples(wp*2.33,TIME*1.52)+ripples(wp*3.77+71.46,TIME*2.35))*.51*puddles*showers;
   off*=1.-smoothstep(21.,32.,d);
  }
  if(night>.09 && lamp_count>0 && d<48.) {
   vec2 warp=wave.xy*1.94+off*2.+(fine-.5)*.36;
   vec3 lamp=sheen(world,dist,warp,puddles);
   float vis=1.-smoothstep(29.,48.,d);
   EMISSION+=lamp*vis*(.056*wet+.31*puddles)*(.15+.85*night)*(fine+.33);
  }
  float dents=(.56-.46*puddles)*(1.-casting_mask*.891);
  vec2 slope=wave.xy*dents+off*.497+relief*.96+vec2(geology.b-.5,geology.r-.5)*.039;
  slope*=1.-.18*blue_dry;
  if(has_road&&from_main>.5){
   vec2 noise=slope*2.71+vec2(weather.b-.5,geology.g-.5)*.31;
   float intensity=min(1.,puddles*.99+.073*wet+.14*pool);
   EMISSION+=(1.-aerial)*runoff(world,dist,SCREEN_UV,noise,intensity,ROUGHNESS,.91);
  }
  vec3 nw=normalize((INV_VIEW_MATRIX*vec4(NORMAL,.0)).xyz);
  vec3 tu=cross(vec3(.0,.0,1.),nw);
  if(dot(tu,tu)<.0001)tu=vec3(1.,.0,.0);
  else tu=normalize(tu);
  vec3 tv=normalize(cross(nw,tu));
  vec3 n=normalize(nw+tu*slope.x+tv*slope.y);
  NORMAL=normalize(mix(NORMAL,normalize(mat3(VIEW_MATRIX)*n),near_vis*.917*(1.-(kind==4?m*.741:.0))));
 }
}
