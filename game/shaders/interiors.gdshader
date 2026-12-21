shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// World-scaled finishes keep aggregate, joint spacing and grain continuous
// across the precast pieces, floor plates, columns and soffits.
uniform sampler2D grain_n:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D satin:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain_a:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D vein:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D board:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 room=vec4(0.);
uniform vec4 station_side=vec4(0.);
uniform sampler2D rt_light:filter_linear,repeat_disable;
uniform sampler2D texel_map:filter_nearest,repeat_disable;
uniform bool use_gather=false;
varying flat int face;
varying vec3 vertex_pos;
varying flat vec4 chart;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D terrazzo:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D oak:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D plaster:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D hall:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D reflection_buffer:source_color,filter_linear,repeat_disable;
uniform float shine=0.;
uniform float reflect_y=-170.;
uniform float deck=0.;
uniform vec4 lights=vec4(5.5,4.2,4.8,0.);
uniform vec3 bounce=vec3(.58,.68,.76);
varying vec3 p;
varying vec3 n;
varying vec3 edges;
varying vec3 size;
varying flat vec4 form;
varying flat vec4 dye;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 if(UV2.x>3.5){
  float radius=min(.058,min(size.x,min(size.y,size.z))*(abs(INSTANCE_CUSTOM.x-7.)<.5?.361:.194));
  vec3 axis=sign(VERTEX);
  vec3 rem=clamp((abs(VERTEX)-.34)/.16,vec3(.0),vec3(1.));
  vec3 normal=normalize(rem*axis);
  VERTEX=axis*(size*.5-vec3(radius))/size+normal*radius/size;
  p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
  n=normalize(mat3(MODEL_MATRIX)*(normal/size));
 }
 edges=(vec3(.5)+abs(NORMAL)*2.-VERTEX)*size;
 form=INSTANCE_CUSTOM;
 vertex_pos=VERTEX;
 face=abs(NORMAL.y)>.99?(NORMAL.y>0.?3:2):(form.y<.0?6:(abs(NORMAL.x)>.99?(NORMAL.x>0.?1:0):(NORMAL.z>0.?5:4)));
 chart=vec4(0.);
 if(use_gather){
  int id0=int(form.z+.5)*8+face;
  chart=texelFetch(texel_map,ivec2(id0%512,id0/512),0);
 }
 dye=COLOR;
}
float grout(vec2 st,float w){
 vec2 s=abs(fract(st+.5)-.5);
 vec2 band=max(vec2(.00001),fwidth(st)*.7);
 return max(1.-smoothstep(w-band.x,w+band.x,s.x),1.-smoothstep(w-band.y,w+band.y,s.y))*clamp(.022/max(band.x,band.y),.0,1.);
}
// Brushing follows the long face of each fitting. Filter to pixel size
// before perturbing the highlights so distant rails do not sparkle.
vec3 steel_finish(vec2 footprint,vec2 grain){
 vec2 g=grain*2.-1.;
 float fade=1.-smoothstep(.00055,.0045,footprint.y);
 float brush_fade=1.-smoothstep(.005,.022,footprint.y);
 return vec3(.005*g.y*brush_fade,(.041*g.x+.013*g.y)*fade+.008*g.x*brush_fade,
             .045*abs(g.x)*fade+.023*g.y*brush_fade);
}
void fragment(){
 if(CAMERA_VISIBLE_LAYERS==131103u && p.y<reflect_y-.025){discard;}
 if(station_side.x>.01){
  float dh=p.y-station_side.y;
  if(abs(abs(p.x)-station_side.x)<.234 && p.z>station_side.z+.214 && p.z<station_side.w-.214 && dh>1.881 && dh<3.926){discard;}
 }
 vec3 axis=abs(n);
 vec2 uv=axis.y>.51?p.xz:(axis.x>.65?p.zy:p.xy);
 vec3 base=dye.rgb;
 float r=abs(form.y);
 float m=abs(form.x-5.)<.4?.741:.0;
 float e=form.w;
 float id=form.x;
 vec3 light=vec3(0.);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
 vec3 refl=reflect(-eye,n);
 vec2 polar=vec2(atan(refl.x,refl.z)*.15915494+.5,acos(clamp(refl.y,-1.,1.))*.31830988);
 float fres=pow(1.-clamp(dot(n,eye),.0,1.),4.);
 vec2 scaled=uv*.393;
 float grit=texture(plaster,scaled).g;
 float occl=1.;
 vec2 grad=vec2(0.);
 vec2 seed=floor(uv*vec2(.874));
 float cut_pattern=fract(sin(dot(seed,vec2(3.986,7.958)))*837.7451);
 vec2 bump=(texture(grain_n,uv*.462).xy-.5);
 float rough=texture(grain_a,uv*.462).g;
 vec2 footprint=max(fwidth(uv),vec2(.000001));
 // Face-aligned mapping. Fixed to the mesh, including rotated planks and metal extrusions.
 vec3 at=(vertex_pos+.5)*size;
 vec2 face_uv=face<2?at.zy:(face<4?at.xz:at.xy);
 vec2 dims=face<2?size.zy:(face<4?size.xz:size.xy);
 if(face==6){
  dims.x=1.57079633*(size.x+size.z);
  face_uv.x=(atan(vertex_pos.z,vertex_pos.x)*.159154943+.5)*dims.x;
 }
 vec2 along=dims.x>=dims.y?face_uv:face_uv.yx;
 vec2 fsize=max(fwidth(along),vec2(.000001));
 vec2 tc=uv*vec2(.874);
 vec2 rim=abs(fract(tc)-.5);
 vec2 roll=sign(fract(tc)-.5)*smoothstep(vec2(.485),vec2(.499),rim)*(1.-smoothstep(vec2(.003),vec2(.034),fwidth(tc)));
 if(id>.5 && id<1.5){
  // Marble and book-matched cut stone.
  vec2 slab=vec2(1.46,2.74);
  vec2 tile=uv/slab;
  vec3 grain=texture(stone,vec2(abs(fract(tile.x*.5)-.5),tile.y)*vec2(2.,.81)).rgb;
  base*=clamp(grain*1.44+.12,vec3(.22),vec3(1.21))*(1.-.6*grout(tile,.0016));
  r+=.051*grain.r+.051*(rough-.523);
  float v0=texture(vein,uv*.16).r;
  base*=.848+v0*.238;
  vec3 surface_marks=texture(satin,uv*.232).rgb;
  r+=.025*(surface_marks.g-.5)+.017*surface_marks.b;
  vec2 lip0=sign(fract(tile)-.5)*smoothstep(vec2(.493),vec2(.4995),abs(fract(tile)-.5));
  r+=.076*grout(tile,.004);
  grad=bump*.026+lip0*.032*(1.-smoothstep(.004,.022,max(footprint.x,footprint.y)));
 }else if(id>1.5 && id<2.5){
  vec3 aggregate=texture(terrazzo,scaled).rgb;
  base*=clamp(aggregate*1.9+.42,vec3(.38),vec3(1.17))*(1.-.47*grout(uv*.874,.002));
  vec3 spot=texture(vein,uv*.331+cut_pattern*.26).rgb;
  base*=.858+.174*spot+.102*cut_pattern;
  r+=.08*(.42-aggregate.r)+.227*(rough-.54)+.048*cut_pattern;
  vec3 patina0=texture(satin,uv*.216).rgb;
  r+=.045*(patina0.g-.5)+.029*patina0.b;
  grad=bump*.043+roll*.076;
  base*=1.018-.074*patina0.b+.075*(patina0.g-.5);
 }else if(id>2.5 && id<3.5){
  // Different flitches of the same species. The relief comes from
  // the actual wood fibres, without borrowing a stone normal.
  float plank=float(form.z)*.75487767;
  vec2 cut=along+fract(vec2(plank,plank*.557))*vec2(3.3,1.9);
  vec2 scale0=vec2(.303,.692);
  vec2 tex=cut*scale0;
  vec3 timber=texture(oak,tex).rgb;
  vec3 tint=texture(board,cut*vec2(.216,.507)).rgb;
  float pore=timber.g;
  float height_delta=texture(oak,tex+vec2(.0,.001953125)).g-pore;
  float close=1.-smoothstep(.002,.014,fsize.y);
  base*=clamp(timber*2.97+vec3(.286,.267,.252),vec3(.26),vec3(1.27));
  base*=tint*.657+vec3(.68,.72,.767);
  if(axis.y>.94 && min(dims.x,dims.y)>1.5){
   base*=1.-.28*grout(along*vec2(.331,2.74),.003);
  }
  float fibre=clamp(height_delta*1.22,-.11,.11)*close;
  grad=(dims.x>=dims.y?vec2(.0,fibre):vec2(fibre,.0));
  r+=.05+.108*(.24-pore)+.044*abs(fibre);
 }else if(id>3.5 && id<4.5){
  vec2 tile=uv*vec2(38.,38.);
  float t=fract(sin(dot(floor(tile),vec2(2.53,13.24)))*4317.);
  float old=clamp(length(fwidth(tile)),.0,1.);
  vec2 seam=abs(fract(tile)-.5);
  float bond=smoothstep(.413-.22*old,.498+.172*old,max(seam.x,seam.y));
  float cut=(1.-old)*bond;
  base*=.89+.224*t-.57*cut;
  base=mix(base,vec3(.17,.154,.135),.14*cut);
  r=.142+.086*t+.327*cut;
  vec2 glint=vec2(.5)-fract(sin(floor(tile)*mat2(vec2(6.21,8.3),vec2(19.65,2.3)))*5721.);
  vec3 ray=normalize(refl+vec3(glint*.039,.0));
  vec3 panel=p+ray*clamp((deck+3.268-p.y)/max(.08,ray.y),.0,9.);
  float ceiling_strip=(1.-smoothstep(.12,.29,abs(abs(panel.x)-3.8)))*(1.-smoothstep(.91,1.5,abs(mod(panel.z+1.55,3.11)-1.55)));
  light+=vec3(1.,.989,.922)*.201*ceiling_strip*smoothstep(.1,.416,ray.y)*(1.-cut);
  grad=sign(fract(tile)-.5)*smoothstep(vec2(.386),vec2(.476),abs(fract(tile)-.5))*.166*(1.-smoothstep(.06,.436,length(fwidth(tile))));
 }else if(id>4.5 && id<5.5){
  vec3 steel=texture(satin,along*vec2(.19,3.14)).rgb;
  vec3 brush=steel_finish(fsize,steel.rg);
  vec3 wear=texture(satin,along*vec2(.64,.407)).rgb;
  base*=.946+.094*steel.r+.025*wear.g;
  r+=.027+brush.z+.055*(wear.g-.49)+.016*wear.b;
  grad=dims.x>=dims.y?brush.xy:brush.yx;
 }else if(id>5.5 && id<6.5){
  base*=.67+.54*grit;
  grad=(texture(plaster,uv*vec2(.827,1.12)).gr-.5)*.035;
  base*=1.-.37*grout(uv/vec2(1.32,.663),.0023);
 }else if(id>6.5 && id<7.5){
  if(room.w>.5 && room.w<1.5 && abs(p.y-deck)<.044 && n.y>.87 && p.x>152.){
   // Patterned carpet in the holdrooms. Keep the concourse clear stone.
   vec2 lane=vec2(uv.x*.707-uv.y*.707,uv.x*.707+uv.y*.707);
   vec2 warp=lane*vec2(6.38,.704);
   warp.y+=fract(sin(floor(warp.x)*3.14974)*715.11);
   vec2 block=floor(warp);
   float seed0=fract(sin(dot(block,vec2(16.773,83.554)))*355.47);
   float band=smoothstep(.11,.86,seed0);
   vec3 sliver=mix(vec3(.039,.058,.094),vec3(.178,.208,.293),band);
   sliver=mix(sliver,vec3(.279,.177,.126),.69*step(.917,seed0));
   float tip=smoothstep(.001,.231,fract(warp.y))*(1.-smoothstep(.819,.996,fract(warp.y)));
   vec3 weave0=mix(vec3(.078,.071,.101),sliver,.475+.525*tip);
   base=mix(weave0,vec3(.102,.115,.173),smoothstep(.22,1.18,length(fwidth(warp))));
   r=.961;
  }
  vec3 thread=texture(satin,uv*vec2(.47,1.326)).rgb;
  float fibre=texture(terrazzo,uv*2.78).r;
  base*=.793+.168*thread.r+.27*thread.g;
  vec2 hz=uv*vec2(181.,244.);
  float weave=sin(6.283*hz.x)*sin(6.283*hz.y)*(1.-smoothstep(.23,1.03,length(fwidth(hz))));
  base*=(.598+fibre*1.363+weave*.133);
  light+=base*vec3(.15,.17,.21)*pow(1.-abs(dot(eye,n)),2.);
  grad=(thread.gr-.5)*.093+vec2(.016,-.016)*weave;
 }else if(id>7.5 && id<8.5){
  // Directional warning paths and studs.
  vec2 c=fract(uv*19.)-.5;
  float dots=1.-smoothstep(.187,.33,length(c));
  base*=.76+.4*dots;
  r-=dots*.18;
 }else if(id>8.5 && id<9.5){
  vec2 glide=uv*vec2(.54,1.39);
  base*=.66+.47*texture(plaster,glide).g;
  base*=1.-.79*grout(uv/vec2(1.28,.362),.008);
 }else if(e<.01){
  base*=.951+grit*.085;
 }
 if(axis.y<.2 && id<7.){
  float foot=max(.0,p.y-deck);
  occl*=.79+.21*smoothstep(.0,.45,foot);
 }
 if((m>.06 || r<.39) && e<.02 && shine<=.0){
  vec3 env=textureLod(hall,polar,1.93+3.77*r).rgb;
  light+=env*mix(vec3(.84),base,m)*(m*.673+.013+fres*.099);
  if(axis.y>.97 && refl.y>.02 && id<3.){
   // Broad, interrupted ceiling lights in a polished floor. The projected
   // position changes with the eye, including first-person and photo mode.
   vec2 a=p.xz+refl.xz*lights.z/max(.075,refl.y);
   vec2 lattice=a/lights.xy;
   vec2 blur=min(vec2(.375),vec2(.018,.027)+.052*r/refl.y+fwidth(lattice)*.32);
   vec2 gaps=abs(fract(lattice+.5)-.5);
   vec2 mirror=vec2(1.)-smoothstep(vec2(.038,.321)-blur,vec2(.038,.321)+blur,gaps);
   light+=bounce*(mirror.x*mirror.y*(.023+.107*fres)+.007)*smoothstep(.045,.16,refl.y)*lights.w*(1.-.51*grit);
  }
 }
 vec3 local=abs(edges-size*.5)-size*.5;
 vec3 proximity=min(edges,abs(size-edges));
 float lip=min(proximity.x,min(proximity.y,proximity.z));
 float fine=1.-smoothstep(.0,.009,lip);
 light+=vec3(.024)*fine*min(1.,.018/max(fwidth(lip),.001))*(.24+m);
 if(shine>.0 && n.y>.94 && id<6. && abs(p.y-reflect_y)<.08){
  vec2 uv1=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
  float distance_factor=clamp(.9-eye.y*1.45,.0,1.);
  vec2 jitter=texture(plaster,p.xz*.19).rg-vec2(.334);
  vec2 radius=vec2(.00112,.00263)*(.85+distance_factor)*(.24+r*2.44+rough*.37);
  vec2 rad=max(radius,vec2(.47)/vec2(textureSize(reflection_buffer,0)));
  uv1+=grad*vec2(.027,.046);
  uv1+=clamp(jitter*1.22-.07,vec2(-.72),vec2(.72))*rad;
  vec2 border=min(uv1,1.-uv1);
  float inside=smoothstep(.0,.014,min(border.x,border.y));
  uv1=clamp(uv1,rad*2.1,1.-rad*2.1);
  vec3 mirror=texture(reflection_buffer,uv1).rgb*.251;
  for(int i=0;i<10;i++){
   float t=float(i)*2.39996;
   vec2 shift=vec2(cos(t),sin(t))*rad*sqrt(float(i)+1.)*.676;
   mirror+=texture(reflection_buffer,uv1+shift).rgb*.0749;
  }
  float w=shine*(.29+fres*1.17+.26*distance_factor)*clamp(1.19-.45*grit,.51,1.);
  float polish=1.-smoothstep(.28,.63,r);
  w*=mix(.65,1.,polish)*(1.-.521*grout(p.xz*.874,.003));
  w=min(.68,w);
  vec3 horizon=textureLod(hall,polar,3.1).rgb;
  mirror=mix(horizon*.52,mirror,inside);
  light+=mirror*w*(.911+.17*base);
  base*=1.-.71*w;
  r+=.13;
 }
 // Object-space irradiance charts, integrated using the static interior.
 // R diffuse sky. G sun after one diffuse bounce. B area and fixture light.
 // Alpha hemispherical accessibility. Direct shadows remain fully dynamic.
 float visibility=1.;
 if(use_gather && chart.w>0. && e<.59){
  vec2 tc0=face<2?vertex_pos.zy:(face<4?vertex_pos.xz:vertex_pos.xy);
  if(face==6)tc0=vec2(atan(vertex_pos.z,vertex_pos.x)*.159154943,vertex_pos.y);
  vec2 st=clamp(tc0+.5,vec2(.0),vec2(1.));
  if(chart.z<0.)st=st.yx;
  vec4 mapped=textureLod(rt_light,chart.xy+abs(chart.zw)*st,0.);
  vec4 g=mapped*mapped;
  visibility=clamp(pow(g.a,1.438),.052,1.);
  float day=1.-room.y;
  float late=1.-smoothstep(.0,.955,abs(room.z-1.));
  vec3 sky=mix(vec3(.274,.422,.547),vec3(.71,.665,.534),late)*(.047+.886*day);
  vec3 sun=mix(vec3(.967,.829,.662),vec3(1.161,.621,.261),late)*day;
  vec3 lamp=vec3(.996,.831,.62);
  vec3 energy=g.r*sky+g.g*sun*(1.484-.47*room.x)+g.b*lamp*1.354;
  if(room.x>.5)energy*=.78;
  if(room.w>.5 && room.w<2.5 && late>.5){
   // Cool occluded sky, amber re-entry on sunlit stone and warm local fixtures.
   // The L5 baggage hall is fully under the departures slab.
   float lower=room.w<1.5?1.-smoothstep(deck-2.21,deck-.33,p.y):0.;
   vec3 vault=vec3(.334,.511,.765);
   vec3 bounce_sun=vec3(1.698,.841,.273);
   vec3 fittings=mix(vec3(1.,.842,.678),vec3(.973,.94,.882),lower);
   vec3 airy=room.w<1.5?vec3(.917):vec3(.819);
   energy=(g.r*vault+g.g*bounce_sun*1.231)*airy+g.b*fittings*(.947+lower*.307);
   if(lower>.1)energy+=vec3(.023,.033,.038)*lower;

  }
  if(room.w>2.5 && room.w<3.5){
   // Tube light diffusers and cool skylight have distinct colour temperatures.
   vec3 fill=g.r*vec3(.276,.394,.519)*day;
   vec3 fluorescent=vec3(.942,.964,.982);
   vec3 tungsten=vec3(1.05,.879,.673);
   vec3 fixture=mix(fluorescent,tungsten,.29+.22*rough);
   energy=fill+g.b*fixture*.984+g.g*vec3(.707,.498,.252)*day;
   visibility=clamp(pow(visibility,1.181),.077,1.);
  }
  // Soft sky fill on occupied upper floors and a warm secondary bounce
  // from the joinery. Keep luminaires and printed screens out of this pass.
  if(room.w>3.5 || room.w<.5){
   vec3 wall_sky=vec3(.051,.073,.104)*(.5+.5*n.y)*day;
   vec3 spill=vec3(.112,.069,.031)*(1.-smoothstep(.0,2.4,abs(p.y-deck)));
   energy+=wall_sky*(.3+g.r)+spill*(.17+g.b)*late;
  }
  light*=mix(.303,1.,visibility);
  light+=base*min(vec3(.926),energy)*mix(.18,1.,visibility)*(1.-m*.763);
  occl*=mix(.228,.988,visibility);
  AO=mix(.14,1.,visibility);
  AO_LIGHT_AFFECT=.219;
 }
 vec3 tangent=axis.y>.51?vec3(1.,0.,0.):(axis.x>.65?vec3(0.,0.,1.):vec3(1.,0.,0.));
 vec3 bitan=axis.y>.51?vec3(0.,0.,1.):vec3(0.,1.,0.);
 if((id>2.5 && id<3.5)||(id>4.5 && id<5.5)){
  vec3 tx=face<2?vec3(.0,.0,1.):vec3(1.,.0,.0);
  vec3 ty=(face>=2 && face<4)?vec3(.0,.0,1.):vec3(.0,1.,.0);
  if(face==6)tx=vec3(-vertex_pos.z,.0,vertex_pos.x);
  tangent=normalize(mat3(MODEL_MATRIX)*tx);
  bitan=normalize(mat3(MODEL_MATRIX)*ty);
 }
 vec3 relief=normalize(n+grad.x*tangent+grad.y*bitan);
 NORMAL=normalize((VIEW_MATRIX*vec4(relief,0.)).xyz);
 // Keep luminaires bright. Give printed sign panels and the illuminated
 // layers of LCDs a matte black level and a direction-dependent cover.
 float screen=(1.-smoothstep(1.23,1.52,e))*smoothstep(.08,.34,e)*step(abs(n.y),.08)*step(min(size.x,size.z),.155);
 if(screen>.01){
  e*=mix(1.,.72-.158*fres,screen);
  r=mix(r,.276,screen);
  light+=textureLod(hall,polar,3.2).rgb*(.038+.112*fres)*screen;
 }
 ALBEDO=base*occl*max(.0,1.-min(e,.782));
 EMISSION=light+base*e;
 METALLIC=clamp(m,.0,.96);
 ROUGHNESS=clamp(r,.116,.97);
 SPECULAR=.41;
}
