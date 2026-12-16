shader_type spatial;
render_mode cull_disabled;
uniform sampler2D noise_sheet:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rib_sheet:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ticket_print:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
varying flat vec4 style;
varying flat float material_kind;
varying vec3 surface_point;
varying float cavity;
varying vec3 tint;
varying vec3 base_normal;
void vertex(){
 style=INSTANCE_CUSTOM;
 material_kind=UV2.x;
 surface_point=VERTEX;
 cavity=UV2.y;
 tint=COLOR.rgb;
 base_normal=NORMAL;
}
float aa_line(float dist,float w){
 float aa=clamp(fwidth(dist)*.57,.001,.121);
 return 1.-smoothstep(w-aa,w+aa,abs(dist));
}
float circ(vec2 q,float r){
 float aa=clamp(fwidth(length(q)),.001,.082);
 return 1.-smoothstep(r-aa,r+aa,length(q));
}
float round_box(vec2 p,vec2 b,float r){
 vec2 d=abs(p)-b+r;
 return min(max(d.x,d.y),.0)+length(max(d,vec2(.0)))-r;
}
void fragment(){
 int id=int(material_kind+.4);
 vec3 c=tint;
 vec3 q=surface_point;
 vec2 uv=q.xy;
 if(abs(base_normal.y)>.638)uv=q.xz;
 else if(abs(base_normal.x)>.64)uv=q.zy;
 float r=.376;
 float m=.014;
 float visibility=clamp((q.y+.096)*.722,.0,1.);
 float falloff=mix(.447,1.,smoothstep(.16,1.296,q.y));
 float dist=length(VERTEX);
 float grain=texture(noise_sheet,uv*vec2(4.47,5.97)).x;
 vec3 bump=texture(rib_sheet,uv*vec2(13.72,16.192)).rgb;
 vec3 emit=vec3(.0);
 float mask=1.;
 vec3 normal=normalize(FRONT_FACING?NORMAL:-NORMAL);
 float f=pow(1.-abs(dot(normal,VIEW)),3.);
 if(id==1||id==2||id==9){
  if(id<3)c*=style.rgb;
  vec2 thread=uv*vec2(187.,217.);
  vec2 width=fwidth(thread);
  vec2 lace=uv*vec2(61.,102.);
  lace.x+=.5*floor(lace.y);
  vec2 zig=fract(lace)-.5;
  vec2 cell=fract(thread)-.5;
  float ink=sin(thread.x*6.28318)*sin(thread.y*3.14159);
  float accent=aa_line(zig.y-abs(zig.x)*1.14+.214,.103);
  float fade=1.-smoothstep(.271,1.087,length(fwidth(uv)*71.));
  float sharp=1.-smoothstep(.388,1.761,length(width));
  float wave=(.383+grain)*.942;
  c*=.934+.198*(grain-.37)+(ink*sharp*.192+.156*(accent-.29)*fade+.422*(bump.x-.509))*(id==9?.391:1.);
  if(id==1){
   float seam=aa_line(abs(q.x)-.161,.0018)*smoothstep(.609,.749,q.y)*(1.-smoothstep(.985,1.054,q.y));
   c*=1.-.232*seam;
  }
  c*=id==9?.746:.935;
  r=.811;
  emit+=c*f*.269;
  emit+=vec3(.032,.026,.021)*f;
  RIM=.131;
  RIM_TINT=.64;
 }else if(id==3){
  r=.329+(grain-.427)*.221;
  m=.81;
  emit+=vec3(.043,.052,.054)*(.427+f*1.131);
 }else if(id==4){
  r=.448+grain*.158;
  c*=.814+grain*.38;
 }else if(id==5){
  vec2 t=UV*vec2(17.,7.);
  vec2 v=vec2(t.x+t.y,t.x-t.y);
  vec2 cell=fract(v)-.5;
  float aa=clamp(length(fwidth(v))*.321,.006,.179);
  float thread=1.-smoothstep(.036-aa,.08+aa,min(abs(cell.x),abs(cell.y)));
  if(thread<.317)discard;
  c*=.72+grain*.69;
  r=.91;
 }else if(id==6){
  vec2 ticket_uv=vec2(UV.x,.992-UV.y)*vec2(.25,.5)+vec2(.25*floor(style.a*3.991),.0);
  c=texture(ticket_print,ticket_uv).rgb;
  r=.74;
 }else if(id==7){
  vec2 t=UV-.5;
  float edge=round_box(t,vec2(.485,.473),.127);
  if(edge>.0)discard;
  float key=circ((fract(UV*vec2(3.,1.))-.5)*vec2(1.,1.32),.339);
  c=mix(vec3(.014,.021,.029),vec3(.09,.102,.102),key);
  vec2 p=vec2(fract(UV.x*3.),UV.y)-.5;
  float spot=circ(p,.11)*step(.63,UV.x);
  float cross=aa_line(p.y,.024)*step(abs(p.x),.143)+aa_line(p.x,.018)*step(abs(p.y),.128)*step(.31,UV.x);
  float aa=clamp(cross+spot,.0,1.);
  emit+=aa*vec3(.167,.765,.841);
  r=.426;
 }else if(id==8){
  c*=.816+grain*.435;r=.719;
 }else if(id==11){
  vec2 t=UV-.5;
  vec2 p=vec2(t.x*2.75,t.y);
  float ink=circ(p+vec2(.997,.0),.25);
  ink+=aa_line(t.y+.169,.023)*step(abs(t.x-.049),.312);
  vec2 text0=fract(vec2((UV.x-.161)*9.,UV.y))-.5;
  ink+=step(.21,UV.x)*step(UV.x,.881)*step(abs(t.y-.062),.131)*step(abs(text0.x),.285);
  if(ink<.117)discard;
 }else if(id==12){
  vec2 p=(UV-.5)*2.;
  float d=length(p);
  if(d>.971)discard;
  float paths=aa_line(p.x,.061)*step(abs(p.y),.759);
  paths+=aa_line(length(vec2(p.x,abs(p.y)-.721))-.528,.059)*step(abs(p.y),.714);
  c=mix(vec3(.216,.02,.047),vec3(.943,.837,.631),clamp(paths,.0,1.));
  c=mix(c,vec3(.721,.593,.321),aa_line(d-.889,.043));
 }else if(id==0){
  c*=.792+.107*grain;
  float ledge=smoothstep(.851,1.111,q.y)*(1.-smoothstep(1.13,1.277,q.y));
  c*=1.-.184*ledge;
  float latch=length((q.xy-vec2(.0,1.018))*vec2(.903,1.421));
  c*=1.-.321*(1.-smoothstep(.024,.139,latch));
  r=.348+.112*grain;
 }
 if(id==1||id==2||id==8||id==9||id==4){
  NORMAL_MAP=vec3(.5+(bump.r-.5)*.682,.5+(bump.g-.5)*.682,1.);
  NORMAL_MAP_DEPTH=.179;
 }
 float ao=smoothstep(.297,.641,q.y)*.423+.577;
 ALBEDO=c*cavity*falloff;
 EMISSION=emit+c*vec3(.108,.093,.081)*falloff;
 AO=cavity*ao;
 AO_LIGHT_AFFECT=.451;
 METALLIC=m;
 SPECULAR=(id==1||id==8)?.201:.42;
 ROUGHNESS=r;
 NORMAL=normal;
}
