shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D sheet:source_color, filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 coord;
varying float key;
void vertex(){
 coord=VERTEX;
 key=abs(fract(sin(dot(NORMAL.xz+floor(VERTEX.xz*.136),vec2(2.743,61.327)))*419.552));
}
void fragment(){
 vec2 px=UV*vec2(2304.,2048.);
 bool drawing=px.y<440.;
 bool calendar=!drawing&&px.x<760.;
 vec2 home=drawing?vec2(1071.,4.):(calendar?vec2(4.,463.):vec2(764.,463.));
 vec2 paper=(px-home)/vec2(751.,422.);
 float tick=TIME*.557+key*31.;
 float slot=floor(tick);
 vec2 places=vec2(.5+.296*sin(slot*1.47),.483+.276*sin(slot*.943));
 float slide=smoothstep(.71,.99,fract(tick));
 vec2 to=vec2(.5+.296*sin((slot+1.)*1.47),.483+.276*sin((slot+1.)*.943));
 vec2 loc=mix(places,to,slide);
 vec2 local=paper-loc;
 vec3 tex=texture(sheet,UV).rgb;
 float detail=1.-smoothstep(.013,.058,length(fwidth(paper)));
 if(drawing){
  vec2 crossline=1.-smoothstep(vec2(.0004),vec2(.0018)+fwidth(paper),abs(local));
  tex+=vec3(.053,.224,.22)*max(crossline.x,crossline.y)*detail;
 }else{
  vec2 size=calendar?vec2(.061,.051):vec2(.064,.026);
  float rect=max(abs(local.x)-size.x,abs(local.y)-size.y);
  float cursor=1.-smoothstep(.001,.004+fwidth(paper.x),abs(rect));
  tex=mix(tex,vec3(.031,.314,.267),detail*cursor*.86);
 }
 // Small arrow and switchable selection, kept well above temporal aliasing.
 vec2 q=local*vec2(751.,422.);
 float shape=max(max(-q.x,-q.y),max(q.x-q.y*.644,q.y-13.8+.336*q.x));
 float arrow=1.-smoothstep(-.557,1.07+fwidth(q.x)*.28,shape);
 tex=mix(tex,drawing?vec3(.942):vec3(.01),arrow*detail);
 float v=clamp(dot(VIEW,NORMAL),.0,1.);
 float glow=.78+.223*pow(v,.651);
 ALBEDO=vec3(.018,.024,.031);
 EMISSION=(tex*UV2.x*glow+vec3(.007,.011,.016))*vec3(.881,.966,1.);
 SPECULAR=.136;
 ROUGHNESS=.279;
}

