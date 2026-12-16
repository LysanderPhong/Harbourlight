shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform sampler2D beyond:filter_linear,repeat_disable;
uniform sampler2D patina:filter_linear_mipmap,repeat_enable;
uniform sampler2D panorama:filter_linear_mipmap,repeat_enable;
uniform bool live=false;
uniform vec2 pane_range=vec2(-1.,1.);
uniform vec3 pane_extent=vec3(1.0,1.0,0.0);
uniform float night=.74;
uniform vec3 lower=vec3(-6.927,.0,-7.91);
uniform vec3 upper=vec3(6.927,3.969,7.91);
uniform vec3 eye=vec3(1.09,1.594,.436);
varying vec3 pos;
void vertex(){
 pos=VERTEX;
 // The city seen through this pane sits in a second viewport. The pane
 // is opaque for depth testing only, never for the indoor light.
 if(IN_SHADOW_PASS)VERTEX=vec3(0.);
}
vec3 room(vec3 p,vec3 r,float rough){
 vec3 side=mix(lower,upper,step(vec3(.0),r));
 vec3 delta=(side-p)/(r+vec3(.000021));
 vec3 hit=p+max(.04,min(delta.x,min(delta.y,delta.z)))*r;
 vec3 dir=normalize(hit-eye);
 vec2 uv=vec2(atan(dir.x,dir.z)*.15915494+.5,.5-asin(clamp(dir.y,-1.,1.))*.3183099);
 vec3 c=textureLod(panorama,uv,rough).rgb;
 return c*c*5.;
}
void fragment(){
 vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,.0)).xyz);
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,.0)).xyz);
 float kd=abs(dot(n,v));
 vec3 mark=texture(patina,pos.xy*vec2(.422,.274)).rgb-vec3(.5);
 float grease=abs(mark.x+mark.z*.321);
 // A single world-space window coordinate across split glass and door leaves.
 vec2 q=UV;
 if(abs(pane_extent.z)>.5){
  q=vec2((pane_range.y-pos.x*pane_extent.z)/(pane_range.y-pane_range.x),1.-.5*pos.y/pane_extent.y);
 }
 float f=.086+.745*pow(1.-kd,4.);
 vec3 beyond_color=vec3(.214,.276,.31)*(.76-.6*night);
 if(live){
  vec3 field=texture(beyond,q).rgb;
  beyond_color=pow(max(vec3(.0),field),vec3(2.13))*vec3(.904,.964,1.041);
  float evening=1.-smoothstep(.003,.176,abs(night-.22));
  if(evening>.01){
   float y=dot(beyond_color,vec3(.243,.683,.074));
   float sky=smoothstep(.073,.711,y);
   vec3 scatter=mix(vec3(.061,.042,.027),vec3(.451,.289,.121),sky);
   beyond_color=beyond_color*mix(vec3(1.06,1.014,.991),vec3(1.146,.967,.841),sky)+scatter*.538;
  }
 }
 vec3 reflected=room(pos,reflect(-v,n),.311+grease*2.);
 ALBEDO=mix(beyond_color,reflected,f+grease*.039)+vec3(.003,.007,.008)*(1.+grease);
}
