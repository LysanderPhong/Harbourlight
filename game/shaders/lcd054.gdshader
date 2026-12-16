shader_type spatial;
render_mode cull_back,specular_schlick_ggx;
uniform sampler2D data_sheet:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D reflection:source_color,filter_linear_mipmap,repeat_enable;
uniform vec4 tile;
uniform vec2 resolution;
uniform sampler2D numerals:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
instance uniform float desk_number=0.;
uniform float reflectivity=1.;
uniform float timetable=0.;
uniform float lang=0.;
uniform float intensity=1.;
varying vec3 p;
varying vec3 n;
varying vec3 tangent;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 tangent=normalize(MODEL_MATRIX[0].xyz);
}
void fragment(){
 vec2 px=UV*resolution;
 vec2 pad=min(px,resolution-px);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
 vec3 ray=reflect(-eye,n);
 float facing=clamp(dot(n,eye),.0,1.);
 float fres=pow(1.-facing,3.);
 float aa=max(.002,length(fwidth(px))*.4);
 float edge=min(pad.x,pad.y);
 float inset=resolution.y*.025;
 float mask=smoothstep(inset-aa,inset+aa,edge);
 vec2 data_uv=clamp((px-inset)/(resolution-2.*inset),vec2(.003),vec2(.997));
 vec2 st=tile.xy+tile.zw*data_uv;
 if(timetable>.5)st.y+=lang*.5;
 vec3 pixel=texture(data_sheet,st).rgb;
 if(desk_number>.5){
  vec2 glyph=(data_uv-vec2(.805,.534))*vec2(11.5,2.79);
  float digit=glyph.x<1.?floor(desk_number*.1):mod(desk_number,10.);
  vec2 addr=vec2((digit+clamp(glyph.x-step(1.,glyph.x),.01,.99))*.1,clamp(glyph.y,.007,.993));
  vec3 num=textureGrad(numerals,addr,dFdx(glyph)*vec2(.1,1.),dFdy(glyph)*vec2(.1,1.)).rgb;
  if(glyph.x>=0.&&glyph.y>=0.&&glyph.x<2.&&glyph.y<1.)pixel+=num;
 }
 // LCD aperture grille fades out before subpixel pitch aliases.
 vec2 cell=fract(px)-.5;
 float near_grid=1.-smoothstep(.12,.62,aa);
 pixel*=1.-near_grid*.29*smoothstep(.35,.48,max(abs(cell.x),abs(cell.y)));
 pixel*=.73+.27*smoothstep(inset,inset+7.,edge);
 vec3 lcd=pow(pixel,vec3(.937))*vec3(.96,1.067,1.16);
 lcd+=vec3(.002,.007,.018);
 vec2 rc=vec2(atan(ray.x,ray.z)*.15915494+.5,acos(clamp(ray.y,-1.,1.))*.31830988);
 vec3 glass=textureLod(reflection,rc,1.63).rgb;
 float lateral=dot(ray,tangent);
 // Reflect the skylights overhead and the vertical aluminium frames on the apron side.
 float h=ray.y+.125*lateral+.013*sin(lateral*6.);
 float spec=exp(-abs(h-.325)*158.)+.43*exp(-abs(h-.272)*175.);
 float ceiling=exp(-abs(h-.36)*13.);
 float windows=smoothstep(.176,.298,abs(lateral))*(1.-smoothstep(.632,.91,abs(lateral)));
 float mullions=smoothstep(.014,.059,abs(fract(lateral*6.7)-.5));
 vec3 glare=(glass*.46+vec3(.69,.831,1.)*windows*mullions*.147+vec3(1.,.93,.81)*(.61*spec+.082*ceiling))*(.7+1.741*fres);
 float lip=1.-smoothstep(.0,aa+1.4,abs(edge-inset+2.2));
 ALBEDO=mix(vec3(.026,.028,.031),vec3(.008,.012,.018),mask);
 EMISSION=mask*(lcd*(1.93-.69*fres)*intensity+glare*reflectivity)+.066*lip;
 float diode=1.-smoothstep(1.6,2.5+aa,length(px-vec2(resolution.x-19.,resolution.y-inset*.49)));
 EMISSION+=vec3(.051,1.,.367)*diode;
 METALLIC=.12+.42*(1.-mask);
 ROUGHNESS=mix(.338,.162,mask);
 SPECULAR=.48;
 CLEARCOAT=.61;
 CLEARCOAT_ROUGHNESS=.148;
}
