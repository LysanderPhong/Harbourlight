shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Enamel chip masks, mineral bloom and water runs use elevation in metres.
// Wear is stationary with the shopfront, including reflections.
uniform sampler2D detail:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mineral:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform int style=0;
uniform float night=.0;
uniform float wet=.0;
varying vec3 p;
varying vec3 face;
varying flat vec2 seed;
void vertex(){
 p=VERTEX;
 face=NORMAL;
 seed=fract(MODEL_MATRIX[3].xz*vec2(.2917,.6763));
}
void fragment(){
 vec3 n=abs(face);
 vec3 ink=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 vec2 uv=vec2(p.x+n.x*p.z,p.y+n.y*p.z)+seed*3.674;
 vec2 grain=texture(detail,uv*vec2(.608,.464)).gb;
 float line=texture(detail,uv*vec2(.443,.038)).r;
 float dust=texture(detail,uv*vec2(1.791,.137)+.01*grain).b;
 float fleck=texture(detail,uv*2.683).b;
 float weep=smoothstep(.497,.901,line*.556+dust*.444);
 float abrasion=clamp(.31*grain.x+.37*dust+.32*fleck,.0,1.);
 float foot=1.-smoothstep(.026,.422,p.y);
 float base=.318;
 float rough=.481;
 float spec=.239;
 vec3 e=vec3(.0);
 vec3 c=ink;
 float g=1.-.38*weep;
 float water=wet*(.652+.347*n.y);
 float rad=1.-clamp(dot(VIEW,NORMAL),0.,1.);
 if(style==0){
  // Light from acrylic faces is fairly even. The sides are separate metal channels.
  float local=.935+.047*grain.y+.064*grain.x;
  c=ink*.134;
  e=ink*max(.0,UV2.x)*mix(UV2.y,1.,night)*local;
  rough=.477;
  spec=.087;
  base=.0;
 }else if(style==1){
  // Anodised aluminium and thin brass, with tarnish and runs.
  float bloom=smoothstep(.545,.782,abrasion+foot*.07);
  c*=g*(.747+.492*grain.x-.227*bloom);
  c=mix(c,c*vec3(.64,.86,.91),bloom*.641);
  float brushed=texture(detail,uv*vec2(.062,3.874)).g;
  c*=.812+.334*brushed;
  rough=.323+.213*bloom+.118*grain.y-water*.121;
  base=.674-bloom*.311;
  spec=.291;
  e=c*(.035+.088*pow(rad,2.));
 }else if(style==2){
  // Woven canopy. Exposure to sunlight affects the upper slope and the roll first.
  float faded=(.117+.441*grain.x+.291*line)*(.221+.779*n.y);
  float seam=abs(fract(p.x*3.523)-.5);
  float fold=1.-smoothstep(.0,.107,seam);
  vec2 threads=uv*vec2(152.,94.);
  float weave=cos(threads.x*6.2831853)*cos(threads.y*6.2831853);
  weave*=1.-smoothstep(.084,.753,length(fwidth(threads)));
  c=mix(c,vec3(.578,.51,.386),.112*faded);
  c*=g*(.748+.293*grain.r+.154*fleck+.062*weave-.116*fold);
  c*=.816+.177*smoothstep(2.47,2.762,p.y);
  base=.0;
  rough=.708-water*.25;
  spec=.178;
  e=c*(.031+night*.093);
 }else if(style==3){
  vec3 chipping=texture(mineral,uv*.837).rgb;
  float darken=(1.-smoothstep(.131,.592,grain.x))*.21;
  c*=vec3(.721,.81,.98)*(.603+chipping*4.81);
  c*=g*(.876+.211*fleck-darken);
  base=.047;
  rough=.533-.284*water+.19*(grain.r-.528);
  spec=.19;
 }else if(style==4){
  // Fired enamel. Surface damage is mainly near the pavement.
  float chip=smoothstep(.652,.711,.401*fleck+.228*grain.x+.371*dust+foot*.068);
  c=mix(ink,vec3(.175,.129,.085),chip*(.32+.621*foot));
  c*=g*(.873+.203*grain.y);
  base=.198+.332*chip;
  rough=.312+.372*chip+.104*dust-.092*water;
  spec=.224;
  CLEARCOAT=.419-.358*chip;
  CLEARCOAT_ROUGHNESS=.281+.34*chip;
 }else if(style==6){
  // Ceramic mosaic. Stabilise the grout once the tile falls below two pixels.
  vec2 square=vec2(p.x+n.x*p.z,p.y+n.y*p.z)*vec2(18.282,19.472);
  vec2 sz=max(fwidth(square),vec2(.0001));
  vec2 lip=abs(fract(square+.5)-.5);
  vec2 crack=1.-smoothstep(vec2(.026)-sz*.55,vec2(.026)+sz*.55,lip);
  float focus=1.-smoothstep(.224,.974,max(sz.x,sz.y));
  float grout=mix(.092,max(crack.x,crack.y),focus);
  float value=texture(detail,(floor(square)+seed*31.)*.00417).b;
  float worn=smoothstep(.381,.747,.664*line+.336*grain.r);
  c*=.782+.381*grain.x+.446*(value-.5)*focus;
  c*=1.-worn*(.186+.267*foot)-.203*weep;
  c=mix(c,vec3(.078,.069,.057),.711*grout);
  base=.017;
  spec=.28;
  rough=.358+.232*worn+.218*grout-.129*water;
  CLEARCOAT=.32*(1.-grout);
  CLEARCOAT_ROUGHNESS=.302;
 }else{
  float stain=smoothstep(.419,.729,dust*.287+line*.536+fleck*.177);
  float rust=smoothstep(.567,.729,abrasion+.085*stain);
  c*=.697+.251*grain.r+.22*fleck;
  c=mix(c,c*vec3(.693,.461,.293),stain*.69);
  c=mix(c,vec3(.167,.063,.029),rust*.818);
  base=.461-.367*rust;
  rough=.41+.193*stain+.081*rust-.106*water;
  spec=.283;
 }
 c*=1.-foot*(.123+.267*weep);
 ALBEDO=clamp(c,vec3(.001),vec3(.943));
 EMISSION=e;
 ROUGHNESS=clamp(rough,.168,.917);
 METALLIC=base;
 SPECULAR=spec;
}
