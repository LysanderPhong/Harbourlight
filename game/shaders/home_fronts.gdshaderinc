// HK02's UV2.x identifies a building, not an individual window. Assign
// a district kit and a local variation once per wall, not per pixel of road.
int neighbourhood(vec2 centre,int series){
 int district=4;
 if(centre.x< -8600. && centre.y< -13750.)district=0;
 else if(centre.x< -17000. && centre.y> -4080.)district=2;
 else if(centre.x< -13700.)district=3;
 else if(centre.y< -6970. && centre.x<6800.)district=1;
 int variant=series%8;
 return (district+(variant==0?1:(variant==5?3:(variant==3?2:0))))%5;
}
void estate_wall(vec2 st0,vec2 bw,int family,int series,float rn,float age,float grit,float strength,float distance_to_wall,float facing,float night0,inout vec3 base_color,inout vec3 glow,inout float rough,inout float metal){
 // A pair of windows over a tiled sill, stairwell slot, screen to the
 // service balcony, weather hoods and unpainted concrete are distinct.
 vec3 wash=vec3(.658,.577,.437);
 vec3 terracotta=vec3(.481,.169,.099);
 vec3 clay=vec3(.482,.293,.158);
 vec3 accent=terracotta;
 float split=mod(floor(st0.x),family==0?3.:family==2?6.:5.);
 float stair=1.-step(.5,split);
 float thin=.296;
 float apron=.339;
 float stripe=.0;
 float rails=.0;
 float ledge=.04;
 float louvers=.0;
 float bank=.0;
 float frame=.0;
 float aged=series%3==0?.28:.064;
 if(family==0){
  // Yuen Long: old sand-coloured ceramic tiles, recessed galleries and
  // oxide spandrels alternating with pale open window bays.
  accent=series%2==0?terracotta:vec3(.161,.342,.31);
  stripe=max(rolled_width(st0.y-.089,.163,bw.y),.78*stair);
  rails=1.-stair;
  ledge=.109;
  thin=.237+.214*stair;
  aged+=.083;
 }else if(family==1){
  // Sha Tin: twin green stair shafts, taller windows, narrow service fins.
  wash=vec3(.634,.684,.606);
  accent=series%2==0?vec3(.116,.311,.276):vec3(.151,.273,.372);
  stripe=max(stair,.79*rolled_width(st0.x*.2-.668,.082,.2*bw.x));
  thin=.276+.332*stair;
  apron=.337+.217*stair;
  louvers=stair;
  frame=rolled_width(st0.y-.644,.032,bw.y);
 }else if(family==2){
  // Tung Chung: alternating pairs of sea-glass bays and warm limestone fins.
  wash=vec3(.667,.668,.615);
  accent=series%2==0?vec3(.159,.262,.296):vec3(.298,.359,.357);
  bank=step(1.5,split)*step(split,3.5);
  stripe=max(bank,.449*rolled_width(st0.y-.029,.177,bw.y));
  thin=.156+.149*stair;
  apron=.253+.107*bank;
  rails=bank;
  ledge=.151;
  frame=max(rolled_width(st0.x-.297,.021,bw.x),rolled_width(st0.x-.703,.021,bw.x));
 }else if(family==3){
  // Tuen Mun: warm aggregate, paired terracotta piers and a return at
  // every third slab. Deep ventilation grilles occupy the service spine.
  wash=vec3(.623,.501,.38);
  accent=series%2==0?vec3(.395,.166,.096):vec3(.309,.241,.154);
  stripe=max(rolled_width(st0.y/3.-.019,.122,bw.y/3.),step(2.5,split));
  thin=.395+.13*stair;
  apron=.373;
  louvers=stair;
  frame=rolled_width(st0.y-.522,.029,bw.y);
 }else{
  // Eastern estates: pale render, dark slate returns and inset bronze bays.
  wash=vec3(.649,.635,.58);
  accent=series%2==0?vec3(.192,.251,.269):clay;
  stripe=max(.869*rolled_width(st0.y,.277,bw.y),stair);
  thin=.229+.211*stair;
  apron=.297;
  rails=step(2.5,split);
  ledge=.08;
 }
 float exterior=rolled_width(st0.x,thin,bw.x);
 float belt=rolled_width(st0.y-.014,apron,bw.y);
 float reveal=max(exterior,belt);
 float y=apron*.5+.014;
 float sill=rolled_width(st0.y-y-.019,.047,bw.y);
 float edge=rolled_width(st0.y+apron*.5+.021,ledge,bw.y);
 float lintel=rolled_width(st0.y+apron*.5-.014,.037,bw.y);
 float detail=1.-smoothstep(.113,.407,max(bw.x,bw.y));
 float incline=rolled_width(st0.x+facing*.082,thin+.061,bw.x);
 float shade=1.-.451*edge-.214*stair-.263*incline;
 float reveal_tone=1.-.156*rolled_width(st0.y-.024,.022,bw.y);
 vec3 finish=mix(wash,accent,stripe*.879);
 finish*=mix(.759,1.029,rn)*(.922+.146*grit-age*aged)*reveal_tone;
 finish*=1.-.144*stair-.319*edge;
 vec3 hardware=vec3(.135,.151,.147);
 if(distance_to_wall<295.){
  float nearby_mix=1.-smoothstep(117.,295.,distance_to_wall);
  float vent=rolled_width(st0.x-.575,.279,bw.x)*rolled_width(st0.y-.093,.157,bw.y);
  float slats=rolled_width(st0.y*24.,.55,bw.y*24.);
  vec3 condenser=mix(vec3(.14,.152,.147),vec3(.317,.324,.317),slats);
  finish=mix(finish,condenser,nearby_mix*.825*vent*step(.473,age));
  float filter0=rolled_width(st0.x*12.,.23,bw.x*12.);
  float balusters=max(rolled_width(st0.y-y-.297,.021,bw.y),filter0*rolled_width(st0.y-y-.155,.291,bw.y));
  frame=max(frame,nearby_mix*balusters*rails);
  frame=max(frame,louvers*slats*nearby_mix*.774);
 }
 float hardware_mask=max(frame,rolled_width(st0.x-.5,.021,bw.x));
 float skin=clamp(strength*reveal,.0,1.);
 base_color=mix(base_color*mix(1.,.72*shade,strength),finish,skin);
 glow=mix(glow*mix(1.,shade,strength),finish*vec3(.071,.082,.095)*(1.-.937*night0),skin);
 float frame_mix=clamp((1.-reveal)*hardware_mask*strength*detail,.0,1.);
 base_color=mix(base_color,hardware,frame_mix);
 glow*=1.-frame_mix*.847;
 base_color+=wash*.405*max(sill,lintel*.41)*strength*(1.-exterior)*detail;
 rough=mix(rough,.759,skin);
 metal*=1.-skin;
}

// The glazed street level was a continuous mirror from one corner to
// the next. Split the existing panes with a tile knee wall, stair grille
// and a head rail. The entrance and sloping foundation remain untouched.
void home_podium(float u,float v,float span,vec2 df,int family,int code,float strength,float grime,float darkness,inout vec3 paint,inout vec3 glow,inout float rough,inout float metal){
 float x=u-span*.5;
 float chosen=float(code%5);
 float service_width=2.73;
 float bay=(abs(x)-1.81)/service_width;
 float bay0=floor(bay);
 float reach=smoothstep(1.817,1.891+df.x,abs(x));
 float pier=rolled_width(bay,.171,2.*df.x/service_width);
 float access=step(.5,mod(bay0+chosen,4.))*step(mod(bay0+chosen,4.),1.5);
 float sill=(1.-smoothstep(.753-df.y,.826+df.y,v));
 float top=smoothstep(3.009-df.y,3.089+df.y,v);
 float brow=band(v-3.497,.169,df.y);
 float border=band(v-3.226,.038,df.y);
 float lightwell=band(v-1.902,.961,df.y);
 float screen=reach*lightwell*access;
 float metalwork=rolled_width(v/.112,.614,df.y*17.86);
 float base=reach*max(pier,max(top,sill));
 float shell=max(max(base,brow),screen);
 vec3 tile=mix(vec3(.398,.352,.281),vec3(.544,.533,.497),chosen*.24);
 vec3 inlay=family==0?vec3(.318,.142,.086):(family==1?vec3(.081,.203,.161):family==2?vec3(.114,.189,.207):family==3?vec3(.35,.236,.164):vec3(.124,.156,.191));
 float joint=max(rolled_width(u/.587,.012,df.x*3.4),rolled_width(v/.312,.023,df.y*6.41));
 vec3 stone=tile*(.912+.127*grime-.24*joint);
 stone=mix(stone,inlay,max(brow,reach*border));
 stone=mix(stone,mix(vec3(.032,.042,.044),vec3(.144,.161,.151),metalwork),screen*(1.-pier));
 float trim=reach*max(band(v-.836,.041,df.y),band(v-2.994,.043,df.y));
 stone=mix(stone,tile*.513,trim);
 float mix_in=strength*max(shell,trim)*smoothstep(.181,.289,v);
 float inset=reach*lightwell*(1.-base);
 float blinds=inset*rolled_width(v/.269,.075,df.y*7.435);
 paint=mix(paint,stone,mix_in);
 glow=mix(glow*(1.-.335*inset*strength-.149*blinds),stone*.089*(1.-.771*darkness),mix_in);
 rough=mix(rough,.677-.246*screen,mix_in);
 metal=mix(metal,screen*.337,mix_in);
}
