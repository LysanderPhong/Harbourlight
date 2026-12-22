shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Coordinates are physical distances along the ribs and the longitudinal spine.
varying flat int finish;
void vertex() {
 finish=int(UV2.x+.5);
}
float joint(float a,float width){
 float span=max(.0002,fwidth(a));
 float d=abs(fract(a+.5)-.5);
 return (1.-smoothstep(width-span*.49,width+span*.49,d))*(1.-smoothstep(.22,.86,span));
}
void fragment(){
 if(dot(NORMAL,VIEW)<0.) NORMAL=-NORMAL;
 vec2 p=UV;
 float edge=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
 float rib=joint(p.x/1.08,.022);
 float seam=joint(p.y/6.5,.005);
 float sun=sin(1.62*p.x+.15*p.y);
 vec3 enamel=vec3(.82,.836,.792);
 vec3 light=vec3(1.,.65,.30);
 ROUGHNESS=.36;
 METALLIC=.18;
 if(finish==0){
  // Standing seams and staggered pale aluminium sheets.
  ALBEDO=enamel*(.96-.24*rib-.22*seam+.029*sun);
  METALLIC=.33;
  ROUGHNESS=.32+.078*sun;
 }else if(finish==1){
  float cut=joint(p.x*4.,.068);
  float grain=sin(84.*p.x+.31*sin(2.*p.y)+.84*sun);
  ALBEDO=vec3(.58,.247,.067)*(.85+.12*sun+.046*grain-.48*cut-.19*seam);
  EMISSION=ALBEDO*.28;
  ROUGHNESS=.48;
 }else if(finish==2){
  // Shaded glass spandrels with a reflected horizon and recessed transoms.
  vec3 r=reflect(-VIEW,NORMAL);
  float h=(INV_VIEW_MATRIX*vec4(r,0.)).y;
  float pane=floor(p.x/3.25);
  float tint=.82+.17*sin(pane*16.38);
  float sky=smoothstep(-.13,.21,h+.022*sin(3.9*pane));
  float grid=max(joint(p.x/3.25,.026),joint(p.y/3.48,.016));
  vec3 glass=mix(vec3(.025,.061,.08),vec3(.115,.291,.349),sky)*tint;
  float band=joint((p.y-.62)/3.48,.033);
  ALBEDO=mix(glass,vec3(.043,.069,.082),grid);
  ROUGHNESS=.145+.33*grid;
  METALLIC=.48;
  EMISSION=(1.-grid)*(vec3(.036,.085,.099)*(.68+edge)+light*.32*band*(.46+.5*sin(pane*.94)));
 }else if(finish==3){
  ALBEDO=vec3(.124,.205,.233);
  METALLIC=.6;
  ROUGHNESS=.25;
 }else if(finish==4){
  ALBEDO=vec3(.77,.43,.152);
  METALLIC=.55;
  EMISSION=light*.086;
 }else if(finish==5){
  ALBEDO=light;
  EMISSION=light*2.65;
 }else if(finish==6){
  float grid=max(joint(p.y/3.25,.023),joint(p.x/1.93,.021));
  ALBEDO=mix(vec3(.039,.179,.219),enamel,grid*.68);
  EMISSION=vec3(.026,.093,.124);
  METALLIC=.64;
  ROUGHNESS=.174;
 }else if(finish==7){
  float grid=max(joint(p.y/3.25,.021),joint(p.x/1.93,.024));
  ALBEDO=mix(vec3(.54,.79,.88),vec3(.123,.22,.24),grid);
  EMISSION=ALBEDO*(1.02-grid*.94);
 }else{
  ALBEDO=enamel;
  EMISSION=vec3(.113,.116,.11);
 }
}
