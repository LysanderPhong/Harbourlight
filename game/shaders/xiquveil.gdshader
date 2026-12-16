shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D silhouette:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D mist:filter_linear_mipmap,repeat_enable;
uniform float phase=.0;
uniform int act=0;
float sqr(float x){return x*x;}
float bird(vec2 p,float time_){
 float wing=abs(p.x)*.284+sin(p.x*7.)*.021;
 wing=wing*(1.+.823*sin(time_));
 float feather=(1.-smoothstep(.0,.18,abs(p.y-abs(p.x)*wing)));
 return feather*(1.-smoothstep(.26,1.,abs(p.x)));
}
void fragment(){
 vec2 q=UV;
 vec3 stencil=texture(silhouette,q).rgb;
 float pass=act==0?.483:act==1?.126:act==2?.876:.071;
 float t=phase;
 vec2 sky=q-vec2(.684,.311-.03*pass);
 sky.x*=2.519;
 float r=length(sky);
 float moon=1.-smoothstep(.115,.1163,r);
 float halo=exp2(-sqr(r)*43.);
 float grain=texture(mist,q*5.07).r;
 float cloud=texture(mist,q*vec2(1.44,3.779)+vec2(.0111*t,.039)).g;
 float wisp=texture(mist,q*vec2(.938,4.173)+vec2(-.007*t,.03)).r;
 vec3 horizon=mix(vec3(.313,.462,.498),vec3(.91,.584,.274),pass);
 vec3 zenith=mix(vec3(.014,.046,.106),vec3(.181,.106,.127),pass);
 vec3 ink=mix(vec3(.014,.041,.068),vec3(.073,.041,.034),pass);
 vec3 skycolor=mix(zenith,horizon,smoothstep(.0,.696,q.y+cloud*.113));
 skycolor+=vec3(.522,.336,.154)*halo+moon*vec3(1.88,1.754,1.161)*(1.221-grain*.328);
 skycolor+=vec3(.171,.122,.073)*smoothstep(.461,.793,wisp+.146*cloud);
 float veil=.479*exp2(-sqr((q.y+.084*cloud-.641)*8.5))+.144*wisp;
 vec3 c=mix(ink,skycolor,pow(stencil.r,1.611));
 float water=smoothstep(.86,.89,q.y);
 c+=vec3(.259,.207,.15)*water*pow(max(.0,cos(377.*q.y+4.8*t+wisp*4.)),7.)*exp2(-sqr((q.x+.08*wisp-.717)*6.));
 c=mix(c,horizon,veil*.436);
 c=mix(c,vec3(1.777,.599,.149),1.-stencil.g);
 c=mix(c,vec3(.889,.049,.023),1.-stencil.b);
 for(int j=0;j<6;j++){
  float i=float(j);
  vec2 flight=q-vec2(fract(.347+.032*t+i*.019)*1.34-.21,.273+.033*sin(.331*t+i)+.021*i);
  c=mix(c,ink,bird(flight*vec2(94.,68.),t*4.+i)*.966);
 }
 float edge=1.-smoothstep(.314,.678,abs(q.x-.5)+.49*sqr(q.y-.5));
 ALBEDO=c*(.639+.361*edge)*(.986+.026*grain);
}
