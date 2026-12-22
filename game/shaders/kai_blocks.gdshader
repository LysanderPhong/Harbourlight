shader_type spatial;
uniform float night=0.;
varying flat vec4 dims;
varying flat float roof;
void vertex(){
 vec3 s=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
 dims=vec4(abs(NORMAL.x)>.5?s.z:s.x,s.y,INSTANCE_CUSTOM.xy);
 roof=abs(NORMAL.y);
}
float rand1(vec2 p){return fract(sin(dot(p,vec2(41.21,17.51)))*8271.83);}
void fragment(){
 vec2 v=vec2(UV.x,1.-UV.y)*round(dims.xy/vec2(2.9,3.04));
 vec2 f=fract(v);
 vec2 a=abs(f-.5);
 float flat_id=rand1(floor(v)+dims.z);
 float weather=rand1(vec2(floor(v.x),dims.z));
 float wall=.38+weather*.055-.04*step(f.y,.076);
 vec3 color=mix(vec3(1.,.87,.68),vec3(.67,.8,.81),dims.w)*wall;
 vec3 glow=vec3(0.);
 if(roof>.5){
  vec2 p=min(UV,1.-UV);
  color=vec3(.267,.256,.232)*(.6+.36*dims.w+.36*step(min(p.x,p.y),.037));
 }else{
  float glass=(1.-smoothstep(.379,.41,a.x))*(1.-smoothstep(.303,.334,a.y));
  vec3 pane=mix(vec3(.037,.066,.077),vec3(.116,.17,.185),flat_id);
  pane*=.56+.44*step(f.y,.72);
  float ac=step(.57,flat_id)*step(.61,f.x)*step(f.x,.95)*step(.034,f.y)*step(f.y,.21);
  color=mix(color,pane,glass);
  color=mix(color,vec3(.38,.405,.385),glass*step(a.x,.018)+ac*.82);
  color*=1.-.4*step(f.y,.12);
  float detail=1.-smoothstep(.53,1.35,length(fwidth(v)));
  color=mix(vec3(.22,.22,.194),color,detail);
  vec2 back=f-.21*VIEW.xy/max(.35,dot(NORMAL,VIEW));
  float inset=smoothstep(-.03,.23,min(min(back.x,1.-back.x),min(back.y,1.-back.y)));
  float unit=rand1(floor(v*vec2(.5,1.))+dims.w);
  float occ=smoothstep(.6,.73,.67*unit+.33*flat_id);
  float pool=mix(.19,.77,inset)*mix(.37,1.,weather);
  glow=mix(vec3(.64,.81,1.),vec3(1.,.643,.303),unit*.5+weather*.5)*night*occ*mix(.042,glass*pool,detail);
 }
 ALBEDO=color;
 EMISSION=glow;
 SPECULAR=.09;
 ROUGHNESS=.86;
}
