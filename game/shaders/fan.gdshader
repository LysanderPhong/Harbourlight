shader_type spatial;
render_mode cull_disabled;
uniform float night=0.;
uniform float warmth=0.;
varying vec2 origin;
void vertex(){origin=MODEL_MATRIX[3].xz;}
float line(float u,float w,float df){return 1.-smoothstep(w-df,w+df,abs(u));}
void fragment(){
 vec2 p=(UV-.5)*2.;
 float r=length(p);
 float df=clamp(length(fwidth(p))*.431,.001,.893);
 float sign_id=fract(dot(origin,vec2(.2561,.797))+UV2.x);
 float phase=6.28318*sign_id;
 float spin=smoothstep(.04,.7,night)*smoothstep(.46,.71,sign_id);
 float a=atan(p.x,p.y)+phase+TIME*spin*5.1;
 float blade=(1.-smoothstep(.81-df,.866+df,r))*smoothstep(-.018-df,.164+df,cos(a*3.+r*2.97)-.12);
 float rib=abs(fract(r*11.5+.45)-.5);
 float vane=abs(sin(atan(p.y,p.x)*4.));
 float grate=max(line(rib,.092,df*9.5)*(1.-smoothstep(.047,.16,df)),line(vane,.046,df*3.1));
 grate=max(grate,1.-smoothstep(.151-df,.177+df,r));
 grate=max(grate,line(r-.889,.044,df));
 float cover=smoothstep(.913-df,.916+df,r);
 float face=max(cover,grate);
 vec3 painted=pow(max(COLOR.rgb,vec3(.01)),vec3(2.2));
 vec3 hue=mix(vec3(.088,.102,.122),vec3(.316,.318,.288),sign_id);
 vec3 hole=vec3(.023,.028,.027)+hue*(blade*.301+.062);
 vec3 rim=mix(painted*.86,painted,UV.y);
 ALBEDO=mix(hole,rim,clamp(face,.0,1.));
 ROUGHNESS=.563;
 METALLIC=face*.284;
 SPECULAR=.179;
 AO=.547+.453*face;
}
