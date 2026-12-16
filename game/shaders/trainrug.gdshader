shader_type spatial;
uniform sampler2D weave:filter_linear_mipmap,repeat_enable;
uniform bool rich=true;
uniform bool mtr=false;
varying vec3 point;
void vertex(){point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 q){return fract(sin(dot(q,vec2(53.146,23.796)))*31984.3);}
void fragment(){
 vec2 p=point.xz;
 vec2 apt=p*vec2(1.44,1.653);
 float h=hash(floor(apt));
 vec2 q=fract(apt)-.5;
 vec3 color=rich?vec3(.229,.175,.129):vec3(.073,.116,.146);
 if(mtr&&rich){
  vec2 u=q*vec2(1.,1.281);
  float r=length(u+vec2(.126,.044));
  float a=atan(u.x+.126,u.y+.044);
  float swirls=sin(33.28*r+a*2.08);
  float mask=smoothstep(.31,.673,swirls)*(1.-smoothstep(.392,.506,r));
  color=mix(vec3(.362,.327,.268),vec3(.172,.13,.092),mask*.811);
  float flower=cos(6.*atan(u.x,u.y))-.877;
  color*=.904+.119*step(flower,.0);
 }else{
  vec2 strip=abs(p);
  color*=.771+.294*step(.069,fract(strip.x*37.));
  color*=.882+.21*floor(mod((strip.y+.127)*9.28,2.));
 }
 float noise=texture(weave,p*1.578).x;
 color*=.741+.57*noise;
 float y=smoothstep(.0,.88,abs(p.x));
 ALBEDO=color*(.884-.569*y);
 ROUGHNESS=.956;
 SPECULAR=.214;
}
