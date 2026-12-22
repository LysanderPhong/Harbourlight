shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform float night=0.;
uniform float warmth=.0;
uniform float amber=.0;
uniform vec3 solar=vec3(-.941372,.227841,.248611);
uniform vec4 side0=vec4(0.,1.,0.,-3000.);
uniform vec4 side1=vec4(0.,1.,0.,-3000.);
varying vec3 wp;
varying vec3 wn;
varying vec3 tint;
varying vec2 info;
varying flat vec4 clipper;
float hsh(vec2 p){
 vec3 a=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 a+=dot(a,a.yzx+33.33);return fract((a.x+a.y)*a.z);
}
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 tint=pow(COLOR.rgb,vec3(2.2));
 info=UV2;
 uint bits=CAMERA_VISIBLE_LAYERS;
 clipper=(bits&32u)!=0u?side0:((bits&64u)!=0u?side1:vec4(.0,1.,.0,-3000.));
}
void fragment(){
 if(dot(wp,clipper.xyz)-clipper.w<.054){discard;}
 vec3 dir=normalize(CAMERA_POSITION_WORLD-wp);
 vec3 refl=reflect(-dir,wn);
 float kind=floor(info.x+.0001);
 float rn=fract(info.x);
 bool commercial=(kind>=4.&&kind<=7.)||kind>=10.;
 float bay=commercial?6.64:4.14;
 float floor_h=commercial?3.832:3.09;
 float v=UV.y;
 bool street=v<bay;
 vec2 st=vec2(UV.x/(commercial?1.41+rn*.57:2.5+rn*.77),street?v/bay:(v-bay)/floor_h);
 vec2 px=fract(st);
 vec2 edge=min(px,1.-px);
 vec2 df=clamp(fwidth(st)*.53,vec2(.002),vec2(.374));
 vec2 divide=(commercial||street)?vec2(.022,.016):vec2(.126,.171);
 vec2 window=smoothstep(divide-df,divide+df,edge);
 float mask=window.x*window.y;
 vec2 k=floor(st)+floor(rn*1023.);
 float row=hsh(vec2(floor(st.y),rn));
 float w=hsh(k);
 float space=hsh(vec2(floor(st.x*.2),k.y));
 vec3 cold=mix(vec3(.24,.42,.68),vec3(.04,.088,.143),night);
 vec3 glass=cold*(.23+.64*smoothstep(-.28,.74,refl.y+wp.y*.002))*(.62+.45*w);
 if(amber>.01){
  float span=length(CAMERA_POSITION_WORLD-wp);
  float distance_fog=1.-exp2(-.00068*span);
  float key=smoothstep(.0,.61,dot(wn,solar));
  float toward=smoothstep(.15,.986,dot(-dir,solar));
  float pane_light=.65+.24*w+.16*row;
  vec3 haze=mix(vec3(.197,.241,.267),vec3(.542,.425,.257),toward);
  vec3 shade=vec3(.062,.112,.133)*(.53+.51*smoothstep(-.15,.91,refl.y+wp.y*.001));
  float glint=pow(max(.0,dot(refl,solar)),47.);
  shade+=vec3(.166,.131,.075)*key+.48*vec3(1.,.766,.521)*glint;
  glass=mix(shade*pane_light,haze,.49*distance_fog);
 }
 vec3 colour=mix(vec3(1.,.57,.28),vec3(.63,.81,1.),space*row*1.36);
 float open=(commercial?step(.61,space*.62+row*.38):step(.744,w))*(.27+.47*w);
 float light=street?.366+rn*.13:open;
 float inner=1.-smoothstep(.0,.116,abs(px.y-.765));
 float slat=smoothstep(.094,.21,px.y)*(1.-smoothstep(.79,.91,px.y));
 vec3 wall=tint*(commercial?.41:.76);
 ALBEDO=mix(wall,tint*.041,mask);
 METALLIC=.094;
 ROUGHNESS=mix(.66,.35,mask);
 SPECULAR=.21;
 EMISSION=(glass*.77+colour*light*(.063+night*.45)*(.11+slat*.36+inner*.87)*(.53+.56*w))*mask;
}
