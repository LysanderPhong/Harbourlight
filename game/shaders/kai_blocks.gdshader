shader_type spatial;
#include "res://shaders/night_room.gdshaderinc"
uniform float night=0.;
varying flat vec4 dims;
varying flat float roof;
varying vec2 wall_uv;
varying vec3 eye;
void vertex(){
 vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 vec3 normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 vec3 right=vec3(NORMAL.z,0.,-NORMAL.x);
 vec3 across=normalize((MODEL_MATRIX*vec4(right+vec3(.0,abs(NORMAL.y),.0),.0)).xyz);
 vec3 delta=CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 eye=vec3(dot(delta,across),delta.y,dot(delta,normal));
 // BoxMesh packs six faces into a 3x2 atlas. Measure a single face instead.
 wall_uv=vec2(dot(VERTEX,right),VERTEX.y)+.5;
 dims=vec4(abs(NORMAL.x)>.5?s.z:s.x,s.y,INSTANCE_CUSTOM.x+dot(NORMAL,vec3(13.,.0,17.)),INSTANCE_CUSTOM.y);
 roof=abs(NORMAL.y);
}
float rand1(vec2 p){return fract(sin(dot(p,vec2(41.21,17.51)))*8271.83);}
void fragment(){
 float bays=max(2.,round(dims.x/2.91));
 vec2 size=vec2(dims.x/bays,3.04);
 vec2 v=(wall_uv*dims.xy-vec2(.0,1.21))/size;
 vec2 f=fract(v);
 vec2 a=abs(f-.5);
 vec2 id=floor(v);
 float flat_id=rand1(id+dims.z);
 float weather=rand1(vec2(id.x,dims.z));
 float wall=.34+weather*.046-.04*step(f.y,.076);
 vec3 color=mix(vec3(1.,.824,.65),vec3(.58,.69,.72),dims.w)*wall;
 vec3 glow=vec3(0.);
 vec2 footprint=fwidth(v);
 float px=max(footprint.x,footprint.y);
 float detail=1.-smoothstep(.34,1.16,px);
 if(roof>.5){
  vec2 p=min(UV,1.-UV);
  color=vec3(.22,.219,.211)*(.6+.36*dims.w+.36*step(min(p.x,p.y),.037));
 }else{
  vec2 aa=clamp(footprint*.47,vec2(.003),vec2(.21));
  vec2 opening=1.-smoothstep(vec2(.438,.367)-aa,vec2(.438,.367)+aa,abs(f-vec2(.5,.54)));
  float frame=1.-smoothstep(.009,.015+aa.x,a.x);
  float rail=1.-smoothstep(.008,.014+aa.y,abs(f.y-.67));
  float glass=opening.x*opening.y*(1.-max(frame,rail)*detail);
  float ac=room_rect(f-vec2(.735,.153),vec2(.145,.077),aa.x)*step(.36,weather)*(1.-glass);
  vec3 pane=mix(vec3(.022,.036,.055),vec3(.072,.103,.121),flat_id);
  color=mix(color,pane*(1.-.71*night),glass);
  color=mix(color,vec3(.324,.348,.336),ac*.91);
  color*=1.-.34*step(f.y,.095);
  color=mix(vec3(.133,.147,.152),color,detail)*(1.-.52*night);
  float unit=rand1(floor(v*vec2(.5,1.))+dims.z);
  float family=rand1(vec2(dims.z,3.12));
  float occ=smoothstep(.406,.551,.42*unit+.58*flat_id+.125*(family-.5));
  vec3 tint=mix(vec3(1.,.543,.267),vec3(1.,.856,.628),weather);
  tint=mix(tint,vec3(.675,.829,1.),smoothstep(.67,.82,unit));
  vec3 light=tint*.151;
  if(night>.08 && detail>.01 && glass>.001 && (occ>.001 || px<.4)){
   light=room_light(f*size,size,-eye.xy/max(eye.z,.16*length(eye)),3.75,weather,flat_id,tint,false,px*3.);
  }
  float falloff=smoothstep(.032,.49,eye.z/max(.1,length(eye)));
  float curtain=smoothstep(.69,.95,weather)*smoothstep(.59,.74,flat_id);
  light=mix(light,tint*(.122+.031*cos(29.*f.x)),curtain*.69);
  glow=mix(tint*.075*mix(.45,occ,detail),light*glass*mix(vec3(.066,.094,.161),vec3(1.),occ),detail)*night*falloff*(.876+.784*flat_id);
 }
 ALBEDO=color;
 EMISSION=glow;
 SPECULAR=.13;
 ROUGHNESS=.69;
}
