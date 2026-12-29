shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform float night;
varying flat vec2 item;
varying vec3 world;
varying vec3 face;
void vertex(){
 item=INSTANCE_CUSTOM.xy;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float joint(float v,float w){
 float dd=max(.0002,fwidth(v));
 return (1.-smoothstep(w,w+dd,abs(fract(v+.5)-.5)))*(1.-smoothstep(.19,.9,dd));
}
void fragment(){
 vec3 paint=COLOR.rgb;
 vec3 n=normalize(face);
 vec3 view=normalize(CAMERA_POSITION_WORLD-world);
 vec2 metre=vec2(abs(n.x)>.5?world.z:world.x,abs(n.y)>.5?world.z:world.y);
 ALBEDO=paint;
 ROUGHNESS=.71;
 if(item.x<.5){
  float cut=max(joint(metre.x/.145,.012),joint(metre.y/.076,.023));
  float wash=sin(metre.x*.88+sin(metre.y*.34))*sin(metre.y*1.78);
  ALBEDO*=1.-.179*cut+.034*wash;
 }else if(item.x<1.5){
  vec2 grid=metre/vec2(.96,.38);
  grid.x+=.5*floor(grid.y);
  float cut=max(joint(grid.x,.009),joint(grid.y,.017));
  ALBEDO*=.95+.071*sin(dot(floor(grid),vec2(13.4,4.33)))-.41*cut;
 }else if(item.x<2.5){
  METALLIC=.57;
  ROUGHNESS=.39;
 }else if(item.x<3.5){
  // Separate the balcony rails, mineral glass and the curtain behind it.
  float r=item.y;
  float cosine=clamp(dot(n,view),.06,1.);
  vec2 off=vec2(dot(view,vec3(n.z,0.,-n.x)),-view.y)/cosine;
  vec2 q=UV-.083*off;
  float frame=max(joint(UV.x*3.,.022),joint((UV.y-.238),.018));
  float drape=1.-smoothstep(.106+r*.25,.123+r*.25,min(q.x,1.-q.x));
  vec3 lining=mix(vec3(.068,.094,.086),vec3(.31,.266,.19)*(.76+.22*cos(99.*q.x)),drape);
  vec3 sky=mix(vec3(.074,.113,.119),vec3(.37,.478,.557),smoothstep(-.44,.37,reflect(-view,n).y));
  float shine=.24+.61*pow(1.-cosine,3.);
  float occupied=step(.49,r)*night;
  ALBEDO=mix(mix(lining,sky,shine),vec3(.06,.077,.085),frame);
  EMISSION=(1.-frame)*(1.-shine)*occupied*mix(vec3(.69,.399,.157),vec3(.25,.261,.23),step(.858,r))*(.94-.58*drape)*(.46+.47*UV.y);
  METALLIC=.28;
  ROUGHNESS=.222;
 }else if(item.x<4.5){
  EMISSION=paint*(.54+1.21*night);
 }else{
  float blade=joint(world.y/.077,.3);
  ALBEDO*=.34+.66*blade;
  METALLIC=.33;
 }
}
