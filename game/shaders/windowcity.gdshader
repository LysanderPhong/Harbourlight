shader_type spatial;
render_mode cull_back;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D panorama:source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 sky_color:source_color=vec3(.72,.84,.91);
uniform vec3 key:source_color=vec3(1.,.884,.72);
uniform float night=.0;
uniform float speed=0.;
uniform float movement=.0;
uniform float wrap=360.;
uniform float low_z=-183.;
varying vec4 seed;
varying vec3 p;
varying vec3 local;
varying vec3 n;
varying vec3 grade;
float hash(vec2 p0){
 vec3 r=fract(vec3(p0.xyx)*vec3(.1031,.1030,.0973));
 r+=dot(r,r.yzx+33.33);
 return fract((r.x+r.y)*r.z);
}
void vertex(){
 vec3 point=MODEL_MATRIX[3].xyz;
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float motion=mod(point.z-low_z+movement,wrap)+low_z-point.z;
 VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(.0,.0,motion);
 p.z+=motion;
 local=p-point-vec3(.0,.0,motion);
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 seed=INSTANCE_CUSTOM;
 grade=COLOR.rgb;
}
void fragment(){
 float k=seed.x;
 vec3 col=grade;
 vec3 base=col;
 vec2 uv=abs(n.x)>.62?local.zy:local.xy;
 vec2 gp=uv+seed.y;
 vec3 white=vec3(1.,.927,.723);
 float rough=.766;
 vec3 emission=vec3(.0);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
 vec3 reflect0=reflect(-eye,n);
 vec2 proj=vec2(atan(reflect0.x,reflect0.z)*.159155+.5,acos(clamp(reflect0.y,-1.,1.))*.31831);
 if(k<.5){
  vec2 cells=gp/vec2(2.682,3.097);
  vec2 tile=abs(fract(cells)-.5);
  vec2 grad=clamp(fwidth(cells)*.442,vec2(.013),vec2(.179));
  float q=hash(floor(cells)+seed.y);
  vec2 frame=vec2(1.)-smoothstep(vec2(.387,.312)-grad,vec2(.387,.312)+grad,tile);
  float window=frame.x*frame.y*(1.-step(.76,abs(n.y)));
  float t=hash(floor(cells*vec2(.5,.25)));
  col*=.822+t*.187;
  float dirt=texture(grain,uv*vec2(.076,.041)).r;
  col*=.731+dirt*.639;
  vec3 glass=textureLod(panorama,proj,2.447).rgb;
  vec2 mullion=abs(fract(cells*vec2(3.,2.)+.5)-.5);
  float band=1.-smoothstep(.014,.039+grad.x,mullion.x);
  float finger=1.-smoothstep(.013,.036+grad.y,mullion.y);
  window*=1.-.81*max(band,finger);
  float shadow=smoothstep(.11,.362,fract(cells.y*.5));
  col*=.775+.225*shadow;
  col=mix(col,vec3(.198,.288,.339)*(.178+.57*q),window);
  emission=glass*.367*window*(.221+.886*q);
  float strip=1.-smoothstep(.026,.13+grad.y,abs(fract(cells.y)-.72));
  float unit=hash(floor(cells*vec2(.33,1.))+seed.y);
  emission*=1.-night*.66;
  emission+=window*smoothstep(.51,.65,q*.58+unit*.42)*night*mix(white,vec3(.436,.773,1.),t)*(.13+.36*strip)*(.44+.6*unit);
  rough=mix(.84,.207,window);
 }else if(k<1.5){
  col*=.711+.814*texture(grain,uv*.059).r;
 }else if(k<2.5){
  col*=.631+.639*texture(grain,uv*.281).r;
  if(seed.z>.01)emission+=col*seed.z;
 }else{
  vec2 water=p.xz*vec2(.019,.137);
  water.y-=movement*.137;
  float ripples=texture(grain,water).r;
  proj+=vec2(.021,.091)*(ripples-.5);
  emission=textureLod(panorama,proj,3.1).rgb*.864;
  col*=.576+ripples*.384;
  rough=.23;
 }
 vec3 sun=normalize(vec3(-.431,.756,.34));
 float height=clamp((p.y+187.)*.024,.0,1.);
 float sh=clamp(dot(n,sun),.0,1.);
 vec3 lit=col*(sky_color*(.438+.31*height)+key*(.39+sh*1.27)*(.31+.691*height))*(1.-night*.946);
 float dist=length(p.xz-CAMERA_POSITION_WORLD.xz);
 float haze=smoothstep(45.,218.,dist)*.563;
 vec3 fogcol=sky_color*mix(1.246,.086,night);
 ALBEDO=col*.142;
 EMISSION=mix(lit+emission,fogcol,haze);
 ROUGHNESS=rough;
}
