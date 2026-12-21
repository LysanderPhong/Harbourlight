shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 crust : source_color;
uniform float style;
varying vec3 local_pos;
float hash21(vec2 p) {
 vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
 h+=dot(h,h.yzx+33.33);
 return fract((h.x+h.y)*h.z);
}
float grain(vec2 p) {
 vec2 f=fract(p);
 f=f*f*(3.0-2.0*f);
 vec2 k=floor(p);
 return mix(mix(hash21(k),hash21(k+vec2(1,0)),f.x),mix(hash21(k+vec2(0,1)),hash21(k+vec2(1,1)),f.x),f.y);
}
void vertex() {local_pos=VERTEX;}
void fragment(){
 vec2 xy=local_pos.xz+vec2(.42,-.35)*local_pos.y;
 float broad=grain(xy*49.);
 float toast=grain(xy*155.);
 float pore=grain(xy*680.);
 float resolve=1.-smoothstep(.0006,.003,length(fwidth(xy)));
 float cracks=0.;
 vec3 food=crust.rgb;
 if(style<.5) {
  // A baked sugar cap with irregular cracks along the cell boundaries.
  vec2 st=xy*28.+vec2(broad,toast)*.16;
  vec2 ij=floor(st);
  vec2 f=fract(st);
  vec2 best=vec2(4.);
  for(int j=-1;j<2;j++){
   for(int k=-1;k<2;k++){
    vec2 b=vec2(float(k),float(j));
    vec2 c=b+.18+.64*vec2(hash21(ij+b),hash21(ij+b+34.))-f;
    float d=dot(c,c);
    best=vec2(min(best.x,d),min(best.y,max(d,best.x)));
   }
  }
  float cap=smoothstep(.061,.092,local_pos.y+.006*toast);
  float aa=clamp(length(fwidth(st)),.005,.08);
  cracks=1.-smoothstep(.019,.049+aa,best.y-best.x);
  food=mix(vec3(.38,.093,.018),vec3(.89,.483,.126),cap*(1.-cracks*.89)*(.6+.52*broad));
 } else if(style>1.5) {
  food=mix(food,vec3(.285,.061,.005),smoothstep(.62,.87,broad*.45+toast*.55)*.87);
 }
 float flecks=(pore-.5)*resolve;
 ALBEDO=food*(.675+.34*broad+.27*toast+flecks*.54);
 ROUGHNESS=.69-.14*toast+.09*flecks;
 float height=(flecks*.11+.18*toast-.31*cracks);
 vec2 slope=vec2(dFdx(height),dFdy(height));
 NORMAL=normalize(NORMAL-vec3(slope.x,-slope.y,0.)*resolve);
}