uniform sampler2D image_road:filter_linear,repeat_disable;
uniform bool has_road=false;
uniform vec4 slab=vec4(.0,1.,.0,-999.);
varying flat float from_main;
float plain_noise(vec2 p){
 vec3 x=fract(p.xyx*vec3(.1031,.103,.0993));
 x+=dot(x,x.yzx+33.33);
 return fract((x.x+x.y)*x.z);
}
vec3 runoff(vec3 p,vec3 eye,vec2 screen,vec2 noise,float density,float rough,float tint){
 float d=length(eye);
 float off_plane=dot(p,slab.xyz)-slab.w;
 float dist_fade=(1.-smoothstep(.141,.749,abs(off_plane)))*(1.-smoothstep(41.,119.,d));
 if(density<.016||dist_fade<.008||eye.y<.026)return vec3(.0);
 float grazing=1.-clamp(dot(eye,slab.xyz)/max(.07,d),.0,1.);
 float fresnel=.123+.73*pow(grazing,3.36);
 float smooth_film=1.-smoothstep(.13,.78,rough);
 vec2 u=vec2(screen.x,1.-screen.y);
 vec2 wave=clamp(noise,vec2(-.93),vec2(.93))*(.028-.021*smooth_film);
 u+=wave*vec2(.399,1.21);
 float width=.0033+.039*(1.-smooth_film)+.009*min(1.,d*.053);
 vec3 c=textureLod(image_road,u,0.).rgb*.338;
 vec2 t=vec2(.041,.326)*width;
 c+=textureLod(image_road,u+t,0.).rgb*.201;
 c+=textureLod(image_road,u-t,0.).rgb*.201;
 t=vec2(-.073,.73)*width;
 c+=textureLod(image_road,u+t,0.).rgb*.13;
 c+=textureLod(image_road,u-t,0.).rgb*.13;
 c=pow(max(c,vec3(0.)),vec3(2.14));
 c*=1.+.86*smoothstep(vec3(.249),vec3(.816),c);
 float lit=min(1.,dot(c,vec3(.254,.653,.093))*3.2);
 vec3 shade=mix(vec3(.74,.891,1.),vec3(1.),lit);
 float power=density*dist_fade*fresnel*(.294+.421*smooth_film+.467*lit);
 return min(c,vec3(1.28))*shade*power*tint;
}
