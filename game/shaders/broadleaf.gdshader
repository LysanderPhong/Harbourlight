shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
uniform sampler2D wind : filter_linear_mipmap,repeat_enable;
uniform float night=.0;
uniform float warmth=.0;
uniform float showers=.0;
void vertex(){
 // Weight wind towards the blade tip. The stem socket stays stationary.
 float t=UV.x;
 float p=TIME*.917+UV2.x*1.261;
 float f=sin(p)+.28*sin(p*2.632+VERTEX.y*1.544);
 float q=cos(p*.93+1.313)+sin(p*.438)*.54;
 VERTEX+=vec3(f*.031,q*.022,f*.011)*t*t*(1.+.63*showers);
}
void fragment(){
 vec3 colour=pow(max(vec3(.001),COLOR.rgb),vec3(2.2));
 vec2 uv=vec2(UV.x,UV.y*2.-1.);
 float side=abs(uv.y);
 float seed=UV2.x*.068;
 float freckles=texture(wind,vec2(uv.x*.315,uv.y*.087)+seed).g;
 float weather=texture(wind,uv*vec2(1.121,.428)+vec2(seed,.225)).r;
 float fibre=uv.x-(.096+.071*uv.x)*side-.086*uv.y*uv.y+.0056*freckles;
 float fine=abs(fract(fibre*37.8)-.5);
 float support=(1.-smoothstep(.017,.058,side))*(1.-.787*uv.x);
 float lines=(1.-smoothstep(.034,.153,fine))*(.945-.46*uv.x);
 float ridges=sin(fibre*237.504);
 float margin=smoothstep(.875,.994,side);
 vec3 blade=colour*(.726+.388*freckles+.219*weather+.087*ridges);
 blade*=vec3(.894,1.068,.933);
 blade=mix(blade,vec3(.307,.351,.083),.59*support+.11*lines+.223*margin);
 float lobe=1.-smoothstep(.2,.85,uv.x);
 vec3 n=normalize(NORMAL);
 if(!FRONT_FACING)n=-n;
 n=normalize(n+vec3(.027*ridges,.07*uv.y,.022*ridges));
 NORMAL=n;
 ALBEDO=blade*(1.-.183*showers);
 BACKLIGHT=blade*vec3(.872,.889,.609)*(.961-.439*night);
 ROUGHNESS=.403+.16*weather-.149*showers;
 SPECULAR=.232;
 EMISSION=blade*(.044+.081*warmth)*(1.-night*.914)*(.942-.261*lobe);
}
