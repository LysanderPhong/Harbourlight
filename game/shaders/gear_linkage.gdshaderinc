instance uniform vec4 drive=vec4(0.);
instance uniform vec4 control=vec4(0.);
instance uniform vec4 nose_leg=vec4(0.);
instance uniform vec4 truck=vec4(0.);
instance uniform float steer_angle=0.;

// Hinge lines in the surveyed chord/span UV channel. Do not move the
// stabiliser root, shared leading edge or navigation lights independently.
void surfaces(inout vec3 pos,inout vec3 norm,vec2 uv,int part,int family){
 if(part!=3 && part!=4 && part!=6) return;
 bool small=family==4 || family==5;
 float scale=small?.62:(family==8?1.19:1.);
 float side=sign(pos.x);
 float blend=smoothstep(.09,.24,uv.y)*(1.-smoothstep(.88,.996,uv.y));
 float a=0.;
 float reach=0.;
 if(part==3){
  float chord=8.55*scale*(1.-.69*uv.y);
  a=control.z*side*smoothstep(.70,.78,uv.y)*(1.-smoothstep(.91,.99,uv.y));
  reach=max(0.,uv.x-.716)*chord;
 }else if(part==4){
  a=control.x*blend;
  reach=max(0.,uv.x-.648)*scale*(5.27-3.18*uv.y);
 }else{
  float angle=control.y*blend;
  float arm=max(.0,uv.x-.66)*scale*(8.2-5.71*uv.y);
  pos.x+=arm*sin(angle);
  pos.z+=arm*(cos(angle)-1.);
  if(arm>.001)norm.xz=mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)))*norm.xz;
  return;
 }
 pos.y+=reach*sin(a);
 pos.z+=reach*(cos(a)-1.);
 if(reach>.001)norm.yz=mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*norm.yz;
}

// The mesh is in metres, +Z aft. One hinge per truck, in airframe space.
// Keep tyre, rim and strut rigid even at intermediate deployment.
void fold_gear(inout vec3 p, inout vec3 n, int family, float down) {
 bool nose=p.z<14.;
 if(family==5 && !nose) p.z+=4.26; // shared A320 undercarriage to A321 station

 bool body_truck=(family==7 && abs(p.x)<2.) || ((family==6 || family==8) && abs(p.x)<3.76);
 float u=clamp((1.-down-(nose?.09:0.))/(nose?.91:.96),0.,1.);
 float a=u*1.54;
 float pivot_y;
 if(nose) {
  pivot_y=family==0?2.99:family==1?2.78:family==2?2.43:family==3?2.29:family<=5?2.04:family==6?3.05:family==7?2.89:3.21;
 } else {
  pivot_y=family==0?4.54:family==1?4.38:family<=3?3.75:family<=5?2.78:family==6?4.58:family==7?4.08:5.52;
 }
 // Deflect only the tread close to the runway. The contact plane
 // stays at zero and there is no change to the rim, axle or hinge.
 if(p.y<.19 && down>.995){
  float force=(nose?mod(nose_leg.w,256.):floor(nose_leg.w/256.))/255.;
  float depth=nose?.082:(family==4 || family==5?.098:.124);
  float patch=1.-smoothstep(.0,depth,max(.0,p.y));
  p.y*=1.-.91*force*patch;
  n=normalize(mix(n,vec3(0.,-1.,0.),.55*patch*force*max(0.,-n.y)));
 }
 // Nose wheel fork swivels around the measured axle, independently of
 // the retraction hinge. Blend out on the fixed upper cylinder.
 if(nose && abs(steer_angle)>.0001){
  float axle=family==0?4.63:family==1?5.89:family==2?6.67:family==3?5.41:family<=5?5.07:family==6?7.75:family==7?6.67:4.97;
  float yaw=steer_angle*(1.-smoothstep(1.09,pivot_y,p.y));
  mat2 swivel=mat2(vec2(cos(yaw),-sin(yaw)),vec2(sin(yaw),cos(yaw)));
  p.xz=vec2(0.,axle)+swivel*(p.xz-vec2(0.,axle));
  n.xz=swivel*n.xz;
 }
 float blend=1.-smoothstep(nose?1.08:1.41,pivot_y,p.y);
 float lever=family==0?33.29:family==1?37.11:family==2?31.55:family==3?31.24:family==4?17.71:family==5?21.97:family==6?33.35:family==7?32.55:36.85;
 // Work in the tilted frame. Main axle centres stay level with the runway
 // until positive climb. Tyre radius is never scaled by the oleo stroke.
 if(!nose){
  float tilt=truck.x*blend;
  mat2 rock=mat2(vec2(cos(tilt),-sin(tilt)),vec2(sin(tilt),cos(tilt)));
  p.yz=vec2(0.,lever)+rock*(p.yz-vec2(0.,lever));
  n.yz=rock*n.yz;
 }
 p.y-=(nose?nose_leg.x:truck.y)*blend;
 if(down>=.99999) return;
 if(nose || body_truck) {
  float hub=nose?(family==0?5.05:family==1?6.31:family==2?7.09:family==3?5.83:family<=5?5.16:family==6?8.18:family==7?7.10:5.40):(family==6?33.35:family==7?33.04:36.85);
  float angle=nose?a:-a;
  mat2 rot=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
  vec2 h=vec2(pivot_y,hub);
  p.yz=h+rot*(p.yz-h);
  n.yz=rot*n.yz;
 } else {
  float hub=family==0?5.30:family==1?5.49:family==2?5.34:family==3?4.90:family<=5?3.795:family==6?5.50:family==7?5.34:6.23;
  float angle=-sign(p.x)*a;
  mat2 rot=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
  vec2 h=vec2(sign(p.x)*hub,pivot_y);
  p.xy=h+rot*(p.xy-h);
  n.xy=rot*n.xy;
 }
}

// A separate speed and azimuth for the nose wheels: they are stationary
// through main-wheel contact, and spin up only after de-rotation.
vec3 tyre_finish(vec2 uv,float station){
 bool front=station<14.;
 float phase=front?nose_leg.y:truck.z;
 float blur=front?nose_leg.z:truck.w;
 float groove=smoothstep(.54,.96,cos(93.*uv.y));
 float stripe=pow(max(.0,cos(uv.x-phase)),74.)*(1.-blur);
 return vec3(.037,.039,.041)*(.98-.44*groove+.73*stripe);
}

// The fixed wing carries a sliding trailing panel, not the spoiler itself.
float wing_chord(int family,float y){
 float root=family==8?15.7:family==6?13.3:(family==4||family==5)?5.74:10.8;
 return root*(1.-.81*y);
}
// Slide the fairings with the panels using the surveyed trailing edge.
// Limit this to the aft wing so the engine mounts remain rigid.
void follow_track(inout vec3 p,int m,float lift){
 float x=abs(p.x);
 float span=m==8?39.9:m==4||m==5?17.9:m==0||m==1||m==6?32.4:30.15;
 float y=x/span;
 float edge=m==0?36.+max(.0,x-13.)*.45:
  m==1?39.55+max(.0,x-11.)*.43:
  m==2?33.5+max(.0,x-12.)*.393:
  m==3?34.2+max(.0,x-11.)*.426:
  m==4||m==5?(m==4?17.1:21.43)+x*.291:
  m==6?36.68+(x-6.)*.354+max(.0,x-12.)*.195:
  m==7?33.6+max(.0,x-8.)*.37:38.6+max(.0,x-10.)*.412;
 float chord=wing_chord(m,y);
 float u=clamp(.31+(p.z-edge+.31)/chord,.0,.38);
 float weight=smoothstep(.095,.18,y)*(1.-smoothstep(.682,.765,y));
 float a=(.21*lift+.346*smoothstep(.33,1.,lift))*weight;
 float slide=smoothstep(.0,.123,u)*smoothstep(.0,.78,lift)*weight;
 p.y-=chord*(u*sin(a)+slide*.029);
 p.z+=chord*(u*(cos(a)-1.)+slide*.073);
}
void high_lift_panel(inout vec3 p,inout vec3 n,vec2 uv,int family,float lift){
 float y=uv.y;
 float weight=smoothstep(.095,.18,y)*(1.-smoothstep(.682,.765,y));
 float chord=wing_chord(family,y);
 float hinge=.69;
 float travel=smoothstep(.0,.78,lift)*weight;
 float angle=(.21*lift+.346*smoothstep(.33,1.,lift))*weight;
 float arm=max(.0,uv.x-hinge)*chord;
 float slide=smoothstep(hinge,.813,uv.x)*travel;
 p.y-=arm*sin(angle)+slide*chord*.015;
 p.z+=arm*(cos(angle)-1.)+slide*chord*.073;
 float slat=weight*(1.-smoothstep(.01,.149,uv.x))*lift;
 p.y-=slat*chord*.029;
 p.z-=slat*chord*.032;
 float tilt=angle*smoothstep(.686,.759,uv.x)-slat*.21;
 n.yz=mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)))*n.yz;
}
