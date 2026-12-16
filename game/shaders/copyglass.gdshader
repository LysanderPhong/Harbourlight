shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;
uniform sampler2D sheet : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
void fragment(){
 vec2 px=UV*2432.;
 float variant=mod(round(UV2.y),6.);
 float offset=max(.0,variant-1.);
 vec2 home=variant<.5?vec2(1351.5,4.5):vec2(4.5+760.*mod(offset,3.),591.5+431.*floor(offset/3.));
 vec2 p=px-home;
 vec3 colour=texture(sheet,UV).rgb;
 float frame=TIME+.723*UV2.y;
 vec2 edge=max(vec2(1.),fwidth(px)*.699);
 float detail=1.-smoothstep(7.,19.,length(edge));
 if(mod(variant,2.)>.5){
  // Reveal a line at a time under the insertion point. The manuscript
  // stays in print when the writer pauses to re-read it.
  float tick=mod(frame*5.641,94.);
  float chars=floor(min(63.,tick));
  float line_idx=floor(chars/21.);
  float start_y=148.+(3.+line_idx)*24.;
  vec2 here=vec2(212.+mod(chars,21.)*15.,start_y);
  vec2 av=abs(p-here);
  float caret=(1.-smoothstep(.9,edge.x+1.,av.x))*(1.-smoothstep(7.,9.+edge.y,av.y));
  float region=smoothstep(210.,213.,p.x)*(1.-smoothstep(597.,601.,p.x));
  region*=smoothstep(start_y-11.,start_y-8.,p.y)*(1.-smoothstep(364.,368.,p.y));
  float pending=smoothstep(max(here.x-1.,212.),max(here.x+1.,214.),p.x);
  pending=max(pending,smoothstep(start_y+6.,start_y+12.,p.y));
  if(variant<4.&&tick<59.){
   colour=mix(colour,vec3(.922,.863,.811),region*pending);
   colour*=1.-.981*caret*detail*step(.331,fract(TIME*1.454));
  }else{
   float y=148.+24.*mod(floor(frame*.651),9.);
   colour=mix(colour,vec3(.188,.387,.589),.238*(1.-smoothstep(9.,13.,abs(p.y-y)))*smoothstep(206.,210.,p.x)*(1.-smoothstep(611.,619.,p.x)));
  }
 }else{
  vec2 point=vec2(295.,218.)+vec2(155.*sin(frame*.484),71.*sin(frame*.332));
  vec2 dist=abs(p-point);
  vec2 axis=1.-smoothstep(vec2(.426),edge+1.,dist);
  float crosshair=length(axis)*(1.-smoothstep(6.,15.,length(dist)));
  colour+=vec3(.397,.386,.302)*crosshair*detail;
 }
 float incidence=clamp(dot(NORMAL,VIEW),.0,1.);
 ALBEDO=vec3(.021,.024,.026);
 EMISSION=colour*UV2.x*(.721+.221*sqrt(incidence))+vec3(.004,.007,.009);
 ROUGHNESS=.376;
 SPECULAR=.087;
}
