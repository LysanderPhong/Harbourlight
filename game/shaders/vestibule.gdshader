shader_type spatial;
render_mode unshaded, fog_disabled;
// A short optical continuation of the stair shaft. The ray starts in
// the player's local eye, so side walls and treads move with the view.
uniform vec3 tile : source_color = vec3(.09,.16,.2);
uniform vec3 band : source_color = vec3(.9,.6,.1);
uniform float half_width=2.04;
uniform float lintel=2.61;
uniform float dimmer=.78;
uniform float pitch0 = .456;
varying vec3 ray;
varying vec3 local;
void vertex() {
 local=VERTEX;
 ray=VERTEX-(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
float seam(float f, float t) {
 float u=abs(fract(f+.5)-.5);
 return 1.-smoothstep(t,t+clamp(fwidth(f)*.72,.001,.16),u);
}
void fragment() {
 vec3 o=vec3(local.x,local.y+lintel*.5,0.);
 vec3 d=normalize(vec3(ray.x,ray.y,-ray.z));
 // At the street landing the descent begins just behind the tactile strip.
 d.y+=d.z*pitch0;
 vec3 inv=1./max(abs(d),vec3(.0001));
 vec3 bound=(mix(vec3(-half_width,0.,-55.),vec3(half_width,lintel,12.4),step(vec3(0.),d))-o)*sign(d)*inv;
 float r=max(0.,min(min(bound.x,bound.y),bound.z));
 vec3 q=o+d*r;
 float x=abs(q.x);
 float z=q.z;
 float a=abs(q.y-.90);
 vec3 c=tile;
 vec3 steel=vec3(.35,.395,.42);
 float fl=clamp(.46+.21*cos(z*2.74)+.1*cos(z*5.),.23,.99);
 if(r==bound.x){
  float grid=max(seam(z*9.,.03),seam(q.y*9.,.03));
  c=c*(1.-.27*grid)+vec3(.022)*fl;
  if(q.y>1.41 && q.y<1.57)c=band*.8;
  if(q.y<.25||q.y>lintel-.178)c=steel*.49;
  if(a<.047)c=steel*(1.-18.*a)+fl*.065;
  c*=.62+fl;
 }else if(q.y>lintel-.01){
  float j=seam(z*2.67,.081);
  c=steel*(1.-.72*j)*(.72+fl);
  if(abs(x-half_width*.65)<.081)c=vec3(.88,.916,.97)*(2.4-2.*seam(z*.543,.02));
 }else if(q.y<.01){
  float step0=fract(z*3.31);
  c=steel*(.421+.123*fl-.178*seam(z*3.31,.084));
  if(step0<.104)c=vec3(.889,.56,.098);
  if(x>half_width-.134)c*=.28;
 }else{
  c=steel*.84;
  if(q.y>1.4&&q.y<1.6)c=band;
 }
 ALBEDO=c*dimmer*(.965-.051*min(12.,z));
}
