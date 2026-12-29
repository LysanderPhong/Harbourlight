shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D lettering : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet : source_color,filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D poster : source_color,filter_linear_mipmap_anisotropic, repeat_disable;
uniform float night=0.;
varying flat vec4 slot;
varying flat float face;
void vertex(){
 slot=floor(INSTANCE_CUSTOM*vec4(9.,60.,16.,6.));
 face=UV2.x;
}
float inkround(vec2 p,vec2 corner,float rad){
 vec2 a=abs(p)-corner+vec2(rad);
 float d=length(max(a,vec2(.0)))+min(max(a.x,a.y),.0)-rad;
 float line=clamp(fwidth(d)*.59,.003,.057);
 return 1.-smoothstep(-line,line,d);
}
void fragment(){
 vec2 uv=clamp(UV,vec2(.003,.012),vec2(.997,.988));
 vec3 rgb=vec3(.0);
 vec3 glow=vec3(.0);
 float rough=.328;
 if(face<.5){
  float ink=texture(lettering,(slot.xy+uv)/vec2(9.,60.)).r;
  float coverage=smoothstep(.5-clamp(fwidth(ink)*.603,.029,.401),.5+clamp(fwidth(ink)*.603,.029,.401),ink);
  vec3 pale=vec3(.972,.959,.826);
  if(slot.y>=60.)coverage=0.;
  rgb=mix(vec3(.0082,.027,.034),pale,coverage);
  glow=pale*coverage*(.137+.737*night);
 }else if(face>3.5){
  // Pictogram. Markers at head height match the small drum on the pole.
  vec2 p=uv-.5;
  float outline=inkround(p,vec2(.406,.391),.104);
  float window=inkround(p-vec2(.0,-.068),vec2(.354,.167),.027);
  float mark=inkround(p-vec2(.0,-.311),vec2(.174,.017),.012);
  float foot=inkround(vec2(abs(p.x)-.275,p.y-.387),vec2(.057,.073),.036);
  float lens=inkround(vec2(abs(p.x)-.285,p.y-.248),vec2(.056,.047),.044);
  float k=clamp(max(outline,foot)-window-mark-lens,.0,1.);
  if(k<.355)discard;
  rgb=vec3(.999,.918,.766)*smoothstep(.196,.663,k);
  glow=rgb*(.091+night*.292);
 }else if(face>1.5 && face<2.5){
  vec2 label=(vec2(mod(slot.a,3.),floor(slot.a/3.))+uv)/vec2(3.,2.);
  rgb=texture(poster,label).rgb;
  float rim=smoothstep(.009,.108,min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y)));
  glow=rgb*(.242+night*.71)*(.84+.16*rim);
  rough=.393;
 }else{
  vec2 addr=(vec2(mod(slot.b,4.),floor(slot.b/4.))+((face>2.5)?vec2(.015,.013)+uv*vec2(.35,.141):uv))*.25;
  rgb=texture(sheet,addr).rgb;
  if(face>2.5){
   float paint=min(rgb.b,min(rgb.r,rgb.g));
   if(paint<.22)discard;
   rgb=vec3(1.,.947,.837)*smoothstep(.141,.6,paint);
  }
  glow=rgb*(face>2.5?.173+night*.514:.065+night*.247);
  rough=.471;
 }
 ALBEDO=rgb;
 EMISSION=glow;
 METALLIC=.021;
 ROUGHNESS=rough;
 SPECULAR=.32;
}
