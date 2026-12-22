shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/skyfield.gdshaderinc"
uniform sampler2D detail : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float night=0.0;
uniform float warmth=0.;
uniform int style=0;
uniform float rough=.65;
uniform float metal=0.0;
uniform vec3 tint : source_color=vec3(1.);
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec3 c=pow(clamp(COLOR.rgb,vec3(.0001),vec3(1.)),vec3(2.2))*tint;
 float r=rough;float m=metal;
 vec3 e=vec3(0.);
 if(style==1){
  c*=.34+texture(detail,UV).rgb*1.9;
  if(districts_centre.x> -100.){
   vec4 field=skyfield(world,step(.9,warmth));
   vec2 dim=world.xz*.0762;
   vec2 seams=abs(fract(dim)-.5);
   float tile=1.-smoothstep(.456,.497,max(seams.x,seams.y));
   float rainwash=texture(detail,world.xz*.01562).r;
   vec3 slate=vec3(.183,.194,.189)*(.64+rainwash*1.62)*(.953+.054*tile);
   c=mix(c,slate,.813*field.w);
   c*=1.-(1.-field.x)*.51*(1.-night);
  }
 }
 if(style==2){
  float nd=1.-max(0.,dot(NORMAL,VIEW));
  float f=nd*nd;
  c=mix(c,vec3(.39,.55,.64),f*.65)*.62;
  e+=vec3(.05,.09,.13)*(.52+.56*f)*(1.-.75*night);
 }
 if(style==3){
  float strength=UV2.y+(1.-UV2.y)*night;
  if(warmth>.981 && UV2.y<.12)strength*=.316;
  e=c*max(.0,UV2.x)*strength;
 }
 if(style==4 || style==5){
  vec2 cells=(style==4)?vec2(4,16):vec2(8,4);
  float id=floor(UV2.x+.1);
  vec2 t=vec2(mod(id,cells.x),floor(id/cells.x));
  vec2 coord=(t+clamp(UV,vec2(.009),vec2(.991)))/cells;
  c*=texture(detail,coord).rgb;
  e=c*(night*1.82+.144)*max(.15,UV2.y);
 }
 if(style==6){
  c*=texture(detail,UV).rgb*1.31;
 }
 if(style==7){
  e=c*max(.0,UV2.x);
 }
 if(style==8){
  e=c*(.52+night*1.68);
 }
 if(style==12){
  float grain=texture(detail,vec2(world.x*.37+world.z*.25,world.y*.461+world.z*.06)).g;
  c*=.88+grain*.28;
  e+=c*.10;
 }
 if(style==11){
  e=c*max(0.,UV2.x)*(.05+night*.85);
  c*=.114;
 }
 if(style==13) {
  vec2 p=vec2(world.z*sign(world.x),world.y+170.);
  float speed=mod(TIME*12.,63.);
  float u=p.x+speed*sign(world.x);
  float stripe=abs(fract(u*.11)-.43);
  float beam=1.-smoothstep(.0,.052,stripe);
  float bar=1.-smoothstep(.0,.13,abs(p.y-1.785));
  float strip=1.-smoothstep(.0,.04,abs(p.y-1.403));
  float wire=1.-smoothstep(.01,.032,abs(p.y-1.574));
  float nd=1.-max(.0,dot(NORMAL,VIEW));
  c=vec3(.007,.015,.021)*(.72+beam*1.28+wire*.49);
  e=vec3(.062,.095,.109)*(nd*.36+strip*.17+wire*.07+.08);
  e+=vec3(1.,.61,.257)*(beam*bar*1.43+beam*.036+strip*.068);
  e+=vec3(.30,.71,1.)*smoothstep(.69,.85,fract(.046*u))*(.016+strip*.68);
 }
 if(style==14) {
  vec2 xy=vec2(world.x+world.z,-world.y)*21.;
  float hash=fract(sin(dot(floor(xy),vec2(18.13,4.71)))*24766.89);
  vec2 edge=abs(fract(xy)-.5);
  float seam=smoothstep(.447,.498,max(edge.x,edge.y))*(1.-smoothstep(.38,.95,length(fwidth(xy))));
  c*=(.76+hash*.31)*(1.-seam*.57);
  r+=.16*seam;
 }
 if(style==17){
  vec3 side=mat3(INV_VIEW_MATRIX)*NORMAL;
  float edge=clamp(.69+.279*side.y+.066*side.z-.175*side.x,.23,1.);
  float reach=smoothstep(82.,348.,world.y);
  float ribbon=UV2.x;
  float sunlit=mix(.072,.282,warmth)*(.632+.369*reach);
  float reflection=(.29+.71*edge)*sunlit*(1.-night*.74);
  vec3 fluorescent=mix(vec3(.738,.871,1.),vec3(1.,.714,.42),.37+.4*warmth);
  e=c*mix(vec3(.936,.971,1.),vec3(1.,.951,.831),warmth)*reflection;
  e+=fluorescent*ribbon*(.016+.012*warmth+night*1.468);
  c*=.572;
 }
 if(style==16){
  vec3 col=c;
  vec3 wind=texture(detail,vec2(world.x+world.z*.278,world.y*.651)*.477).rgb;
  float wear=.84+wind.g*.36+wind.r*.128;
  vec3 side=mat3(INV_VIEW_MATRIX)*NORMAL;
  float top=clamp(.632+.491*side.y,.0,1.);
  float fill=night>.5?.039:mix(.024,.306,warmth);
  float face=smoothstep(-.83,.07,world.y)*(.817+.262*top);
  e+=col*vec3(1.027,.967,.877)*fill*mix(.586,1.,face)*wear;
  e+=vec3(.013,.019,.026)*face*(1.-night*.847);
  c=col*wear*(1.-.21*warmth);
 }
 if(style==15) {
  float nd=1.-max(0.,dot(NORMAL,VIEW));
  c*=.31+.27*nd;
  e=vec3(.048,.087,.10)*(.23+nd*.214);
  float band=world.y+170.;
  e+=vec3(.079,.109,.106)*(1.-smoothstep(.0,.041,abs(band-2.483)));
 }
 if(style==18){
  float seed=UV2.y;
  float fres=pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
  vec2 uv=UV;
  vec3 eye=normalize(CAMERA_POSITION_WORLD-world);
  vec3 nw=(INV_VIEW_MATRIX*vec4(NORMAL,.0)).xyz;
  vec2 ray=vec2(dot(eye,cross(vec3(0.,1.,0.),nw)),eye.y)/max(.42,abs(dot(eye,nw)));
  vec2 interior=uv-ray*.148;
  float wall=step(.018,interior.x)*step(interior.x,.982)*step(.08,interior.y)*step(interior.y,.902);
  float pendant=1.-smoothstep(.006,.028,abs(interior.y-.827));
  float grid=step(.111,fract(interior.x*4.));
  float shelf=1.-smoothstep(.015,.039,abs(fract(interior.y*5.)-.5));
  float glow=step(.134,fract(interior.x*(seed*4.+15.)));
  float boxes=smoothstep(.26,.287,interior.y)*(1.-smoothstep(.58,.602,interior.y));
  vec3 warm=mix(vec3(.95,.564,.263),vec3(.98,.812,.59),seed);
  float unit_mask=.281+.719*step(.279,seed);
  vec3 inside=warm*(.02+.055*max(.0,interior.y)+pendant*1.343*grid+boxes*glow*(.148+shelf*.624))*unit_mask;
  if(UV2.x<1.19)inside*=.39;
  c=c*.343+vec3(.027,.049,.074)*fres;
  e=inside*wall*(1.-.83*fres)+vec3(.01,.018,.027);
 }
 if(style==9){
  c*=texture(detail,UV).rgb;
  e=c*(.54+night*.75)*(UV2.x>0. ? UV2.x : 1.0);
 }
 if(any(isnan(c))||any(isinf(c))){c=vec3(.215);}
 if(any(isnan(e))||any(isinf(e))){e=vec3(0.);}
 if(style>=13)SPECULAR=.195;
 if(style==1){float aerial=smoothstep(40.,215.,CAMERA_POSITION_WORLD.y-world.y);r=max(r,.8*aerial);m*=1.-.86*aerial;e*=1.-.53*aerial;}
 ALBEDO=clamp(c,vec3(.0001),vec3(1.));METALLIC=m;ROUGHNESS=r;EMISSION=clamp(e,vec3(0.),vec3(5.));
 CLEARCOAT=0.;CLEARCOAT_ROUGHNESS=.45;
 if(style==10){
  CLEARCOAT=.9;CLEARCOAT_ROUGHNESS=.14;
 }
}
