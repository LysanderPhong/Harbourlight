shader_type spatial;
render_mode cull_disabled, blend_mix;
uniform sampler2D sunset : source_color, filter_linear_mipmap, repeat_enable;
uniform float night=0.;
varying vec3 body;
varying vec3 wn;
varying flat int model;
void vertex(){
 body=VERTEX;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 model=int(UV2.y+.5);
}
float sat(float f){return clamp(f,.0,1.);}
float edge(float r,float a){return 1.-smoothstep(-a,a,r);}
float band(float d,float c,float w){return edge(abs(d)-c,w);}
float rectangle(vec2 p,vec2 r,float k){
 vec2 d=abs(p)-r+k;
 return min(.0,max(d.x,d.y))+length(max(d,vec2(.0)))-k;
}

#include "windscreen_neo.gdshaderinc"
void fragment(){
 float x=abs(body.x);
 float y=body.y;
 float z=body.z;
 float a=abs(UV.x);
 float aa=.0001;
 float deck=model==0?5.865:model==1?5.708:model==2?5.076:5.081;
  float ac=model==0?1.166:model==1?1.056:model==2?1.112:1.146;
  float at=model==0?.412:model==1?.412:model==2?.63:.519;
  float base=deck+at+.083*cos(a*3.19)+.104*smoothstep(.77,.991,a);
  float top=base+(model==0?.811:model==1?.661:model==2?.729:.78)+.073*sin(a*3.38)-.047*a;
  float rear=model==0?3.949:model==1?3.125:model==2?3.308:3.477;
  rear+=.124*(top-y-.215);
  float hf=(top-base)*.5;
  vec2 k=vec2(z-rear+1.34,y-(base+top)*.5);
  float mask=rectangle(k,vec2(1.34,hf),model==0?.321:model==3?.174:.042);
  mask=max(mask,(a-ac)*1.57);
  if(model>=4){
   vec2 pane=neo_panes(body,a,model);
   if(pane.x>.012||pane.y<-.016)discard;
  }else if(z<5.574){
   float frame=edge(mask-(model==0?.064:.047),aa);
   float panel=1.-band(x,.043,aa);
   float mullion=model==3?.606:model==0?.704:.574;
   panel*=1.-band((a-mullion)*1.878-.071*(y-base),model==0?.038:.044,aa);
   if(model!=3)panel*=1.-band(z-(model==0?3.247:model==1?2.418:2.589)+.186*(y-base),.036,aa);

   if(mask>.009 || panel<.3)discard;
  }else discard;
 vec3 n=normalize(wn);
 vec3 e=normalize(CAMERA_POSITION_WORLD-(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
 vec3 r=reflect(-e,n);
 vec3 sky=textureLod(sunset,vec2(atan(r.x,r.z)*.15915494+.5,acos(clamp(r.y,-1.,1.))*.31830988),1.5).rgb;
 float f=pow(1.-abs(dot(n,e)),3.);
 ALBEDO=vec3(.016,.06,.082);
 METALLIC=.35;
 SPECULAR=.62;
 ROUGHNESS=.104;
 EMISSION=(.56+f*.82)*sky*(1.-.86*night);
 ALPHA=(model>=4?.351:.29)+.54*f;
}