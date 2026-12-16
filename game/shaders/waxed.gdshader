shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D fibre:repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D stain:repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 axis;
void vertex(){
 local=VERTEX;
 axis=NORMAL;
}
void fragment(){
 // Millimetre-scale canvas weave in the bag frame, kept off the polished
 // hardware. Fade yarn explicitly below the display's sampling rate.
 vec3 n=abs(axis);
 vec2 plane=local.xy;
 if(n.x>n.z)plane=local.zy;
 if(n.y>max(n.x,n.z))plane=local.xz;
 vec2 uv=plane*vec2(917.42,881.16);
 float mip=max(length(fwidth(uv)),.001);
 vec3 color=pow(COLOR.rgb,vec3(2.18));
 float leather=smoothstep(.081,.264,COLOR.r-COLOR.g);
 float stain1=texture(stain,plane*4.81+local.z*.39).g;
 vec2 fuzz=texture(fibre,plane*11.233).rg-.49;
 float grain=sin(uv.x*6.2832)*cos(uv.y*6.2832);
 float fine=grain*(1.-smoothstep(.12,1.31,mip));
 float tag=step(.57,COLOR.r);
 float light=1.+.197*fine+.357*fuzz.x+.156*fuzz.y+.464*(stain1-.46);
 color*=light*(1.-.166*leather);
 float occlusion=smoothstep(-.081,.066,local.y);
 float welt=1.-smoothstep(.001,.014,abs(local.y-.008+.231*local.x));
 color*=clamp(.869+.169*occlusion-.24*welt,.33,1.);
 vec3 N=normalize(NORMAL);
 vec3 p1=dFdx(VERTEX),p2=dFdy(VERTEX);
 vec3 t1=cross(p2,N),t2=cross(N,p1);
 float d=dot(p1,t1);
 float bump=.00027*fuzz.x+.00014*fine*(1.-leather)+.00031*stain1;
 vec3 slope=sign(d)*(dFdx(bump)*t1+dFdy(bump)*t2);
 NORMAL=normalize(N-slope/max(abs(d),.000000049));
 ALBEDO=color;
 ROUGHNESS=clamp(.723-.301*leather+.124*fuzz.y,.33,.9);
 SPECULAR=.276+.139*leather;
 RIM=.093*(1.-leather);
 RIM_TINT=.74;
 AO=.83+.13*occlusion;
 AO_LIGHT_AFFECT=.17;
}
