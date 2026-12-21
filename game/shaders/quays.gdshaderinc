// Finite wall plates in the current city. At low street elevations this
// catches even a clipped lintel on the opposite side of an actual alley.
// Stored in a single linear 8-bit texture. 15x15 m cells, 4096 pixels per row.
// One header per cell: 21 bits for its first plate, 11 bits for its count.
// All world-space endpoints are rounded to the same 1/256 metre lattice.
uniform sampler2D quays : filter_nearest, repeat_disable;
uniform bool use_quays=false;
vec4 line_bytes(int i){
 return floor(texelFetch(quays,ivec2(i&4095,i>>12),0)*255.+.5);
}
vec2 wall_point(int i){
 vec4 h=line_bytes(i);
 return h.xz+h.yw*256.;
}
float cross_2d(vec2 a,vec2 b){
 return a.x*b.y-a.y*b.x;
}
// Traverse cells in order. T is in world metres. Looking within a cell is
// restricted to the segment of the ray it contains. In particular a long
// side of a tower cannot win in front of a nearer building in the next cell.
vec4 return_wall_hit(vec3 start,vec3 ray,float limit,out float advance,out vec2 frame,out vec2 floor_data){
 vec2 grid_origin=vec2(-6912.,-4864.);
 ivec2 coord=ivec2(floor((start.xz-grid_origin)/15.));
 vec2 uv0=grid_origin+vec2(coord)*15.;
 vec2 travel=ray.xz;
 vec2 positive=step(vec2(.0),travel);
 vec2 direction=2.*positive-1.;
 vec2 rate=1./max(abs(travel),vec2(.0000001));
 vec2 face_gap=abs(uv0+15.*positive-start.xz)*rate;
 vec2 period=15.*rate;
 int best=-1;
 vec2 nearest=vec2(1.,.0);
 vec2 top_bottom=vec2(.0);
 float distance_m=limit;
 float walked=.0;
 int budget=level>1?28:17;
 for(int cell=0;cell<28;cell++){
  if(cell>=budget||coord.x<0||coord.y<0||coord.x>=1024||coord.y>=576)break;
  if(walked>limit||start.y+walked*ray.y>556.)break;
  float farthest=min(min(face_gap.x,face_gap.y)+.013,limit);
  vec4 header=line_bytes(coord.y*1024+coord.x);
  int n=int(header.w)*8+(int(header.z)>>5);
  if(n>0){
   int index=589824+4*(int(header.x)+int(header.y)*256+65536*(int(header.z)&31));
   vec2 offset=uv0+7.5-start.xz;
   for(int j=0;j<192;j++){
    if(j>=n)break;
    int m=index+j*4;
    vec2 a=(wall_point(m)-32768.)*(1./256.);
    vec2 b=(wall_point(m+1)-32768.)*(1./256.);
    vec2 e=b-a;
    float denom=cross_2d(travel,e);
    if(denom<.00001)continue;
    vec2 q=offset+a;
    float dist=cross_2d(q,e)/denom;
    if(dist<max(.107,walked-.019)||dist>=min(distance_m,farthest))continue;
    float along=cross_2d(q,travel);
    if(along<-.00057||along>denom+.00057)continue;
    vec2 sides=(wall_point(m+2)-2048.)*(1./96.);
    float y=start.y+ray.y*dist;
    if(y<sides.x-.0073||y>sides.y+.0073)continue;
    best=m;
    nearest=e;
    top_bottom=sides;
    distance_m=dist;
   }
   if(best>=0)break;
  }
  if(face_gap.x<face_gap.y){
   walked=face_gap.x;
   face_gap.x+=period.x;
   coord.x+=int(direction.x);
   uv0.x+=15.*direction.x;
  }else{
   walked=face_gap.y;
   face_gap.y+=period.y;
   coord.y+=int(direction.y);
   uv0.y+=15.*direction.y;
  }
 }
 advance=distance_m;
 frame=nearest;
 floor_data=top_bottom;
 if(best<0)return vec4(.0,.0,-1.,.0);
 return line_bytes(best+3);
}
vec3 optical_street(vec3 world,vec3 norm,vec3 view,float dist,vec2 screen,vec2 bend,float rn,out vec2 marker){
 marker=vec2(.0);
 bool first=level>=1&&on_plane(side0,world,norm);
 bool second=level>=1&&on_plane(side1,world,norm);
 vec3 live=vec3(.0);
 float share=.0;
 if(first||second){
  vec2 s=clamp(vec2(1.-screen.x,screen.y)+bend,vec2(.0007),vec2(.9993));
  live=first?cover_plate(street0,s):cover_plate(street1,s);
  share=(first?live_weight.x:live_weight.y)*plate_fade(s,dist);
  if(share>.99991){marker=vec2(1.,.0);return live;}
 }
 vec3 right=vec3(norm.z,.0,-norm.x);
 vec3 r=reflect(-view,normalize(norm+bend.x*right+vec3(.0,bend.y,.0)));
 if(!use_quays||level<=0){
  return mix(skyline(world,norm,r,dist,rn),live,share);
 }
 vec3 sky_dir=normalize(vec3(r.x+.00001,max(.00001,r.y),r.z));
 float blur=clamp(log2(1.+dist*.021),.63,4.89);
 vec3 sky=mirror_sky(sky_dir,blur);
 if(amber>.01)sky=golden_sky(sky_dir,showers);
 float range=268.+147.*float(level>1);
 // In the far skyline haze obscures the secondary image. At grazing angles
 // the high reflection strength still keeps the shape of the real sky.
 range*=1.-.74*smoothstep(722.,2650.,dist);
 vec3 ground=mix(vec3(.123,.129,.125),vec3(.012,.018,.029),night);
 vec3 origin=world+norm*.029;
 vec2 beam;vec2 levels;float travel;
 if(r.y<-.0001)range=min(range,max(.25,(world.y+.6)/-r.y));
 vec4 data=return_wall_hit(origin,r,range,travel,beam,levels);
 vec3 result=mix(ground,sky,smoothstep(-.065,.019,r.y+world.y*.00035));
 if(data.z>-.5){
  int rgb565=int(data.x)+int(data.y)*256;
  vec3 color=vec3(float(rgb565&31)/31.,float((rgb565>>5)&63)/63.,float((rgb565>>11)&31)/31.);
  vec3 body=color*color;
  float style=data.z;
  float seed=data.w/255.;
  vec3 point=origin+r*travel;
  vec2 axis=normalize(beam);
  vec3 opposite=vec3(-axis.y,.0,axis.x);
  float cosine=clamp(-dot(r,opposite),.0,1.);
  float above=smoothstep(5.,99.,point.y);
  float sunlight=clamp(dot(opposite,solar),.0,1.)*(1.-night);
  if(amber>.01&&sunlight>.021)sunlight*=in_light(point+opposite*4.19+vec3(.0,1.22,.0));
  vec3 bounce=mix(vec3(.241,.296,.344),vec3(.019,.028,.032),night)*(.526+.752*above);
  vec3 direct=mix(vec3(.986,.948,.823),vec3(1.179,.852,.513),warmth);
  vec3 panel=body*(bounce+direct*sunlight*.741);
  if(style<42.){
   bool office=(style>=4.&&style<=7.)||style>=10.;
   float H=point.y-max(.0,levels.x+.373);
   float pitch=office?1.41+.57*seed:2.38+.75*seed;
   float floor_y=office?3.832:3.09;
   vec2 wall_position=vec2(dot(point.xz,axis),H-(office?6.64:4.14));
   vec2 measures=vec2(pitch,floor_y);
   vec2 unit=wall_position/measures;
   vec2 cell=floor(unit);
   vec2 offset=.5-abs(fract(unit)-.5);
   float footprint=(dist+travel)*.000691;
   vec2 aa=max(vec2(.004),vec2(footprint/max(.34,cosine),footprint)/measures);
   vec2 opening=smoothstep((office?vec2(.025,.052):vec2(.124,.142))-aa,(office?vec2(.025,.052):vec2(.124,.142))+aa,offset);
   float pane=opening.x*opening.y;
   pane=mix(pane,office?.78:.47,smoothstep(.211,.71,max(aa.x,aa.y)));
   float transom=.33+.67*smoothstep(.097-aa.y,.204+aa.y,fract(unit.y));
   float suite=hash12(floor(cell*vec2(office?.25:.5,1.))+floor(seed*133.));
   float blind=hash12(vec2(floor(seed*511.),cell.y+417.));
   float room=hash12(cell+floor(seed*2077.));
   vec3 lamp=mix(vec3(1.,.517,.263),vec3(.739,.834,1.),suite);
   float lit=smoothstep(.58,.788,suite*.572+.323*blind+.106*room);
   float light=lit*(.017+.718*night)*(.57+.36*blind+.249*room);
   if(H<5.97&&levels.x<4.)light+=.038+.09*night;
   vec3 reflected=reflect(r,opposite);
   vec3 second=mirror_sky(reflected,blur+1.1);
   if(amber>.01)second=mix(vec3(.137,.219,.257),vec3(.549,.567,.531),clamp(dot(reflected,solar)*.577+.44,.0,1.));
   float solar_disc=pow(clamp(dot(solar,reflected),.0,1.),262.);
   vec3 sheen=second*(.108+.253*above+.221*pow(1.-cosine,4.));
   sheen+=direct*sunlight*(.063+.811*solar_disc);
   sheen*=mix(vec3(.702,.871,.982),color,.448)*(.843+.14*room+.077*blind);
   vec3 glass=sheen+lamp*light+body*.019;
   float sh=transom;
   if(style==24.){
    vec2 tile=fract(vec2(wall_position.x/2.66,wall_position.y/3.625))-.5;
    pane=1.-smoothstep(.314-aa.x,.326+aa.x,length(tile));
   }
   if(style==36.||style==14.)sh*=.47+.53*smoothstep(.221-aa.y,.294+aa.y,fract(unit.y));
   panel=mix(panel,glass,sh*pane);
  }else if(style==60.)panel+=vec3(.107,.07,.042)*(.473+.76*night);
  float mist=1.-exp2(-travel*(.00078+.0011*showers));
  vec3 color_air=mix(bounce,sky*.55,.489);
  float far=1.-smoothstep(range*.821,range,travel);
  result=mix(result,mix(panel,color_air,mist),far);
  marker=vec2(far,travel);
 }else if(r.y<-.01){
  float t=min(320.,(world.y+.15)/-r.y);
  vec2 floor_pos=world.xz+t*r.xz;
  float grain=textureLod(weather,floor_pos*.083,blur).r;
  vec4 land=textureLod(relief,(floor_pos+vec2(6912.,4864.))/vec2(15360.,8640.),.0);
  float glint=smoothstep(.775,.927,grain)*(.197+.472*showers);
  result=mix(ground*(.57+grain*.571)+sky*(.031+glint),sky,smoothstep(.01,.19,r.y)+.382*smoothstep(170.,480.,t));
  if(land.a>.081)result*=vec3(.516,.731,.549);
 }
 marker.x=mix(marker.x,1.,share);
 return mix(result,live,share);
}
