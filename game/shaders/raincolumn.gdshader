shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D panorama:filter_linear_mipmap,repeat_enable;
varying vec3 point_in_room;
varying float chord;
varying float glimmer;
vec2 revolve(vec2 p,float t){
 float s=sin(t);
 float c=cos(t);
 return vec2(p.x*c-p.y*s,p.x*s+p.y*c);
}
void vertex(){
 // One revolution per minute. The carrier, its wires and the rigid
 // metal leaves move together. Roller highlights travel through the stack.
 float t=TIME*.104719755;
 VERTEX.xz=revolve(VERTEX.xz,t);
 NORMAL.xz=revolve(NORMAL.xz,t);
 point_in_room=VERTEX;
 chord=UV2.x;
 float phase=UV2.y*TAU*1.71+UV2.x*TAU*2.-t*7.;
 glimmer=pow(max(.0,sin(phase)),11.);
}
void fragment(){
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 ray=reflect(-eye,n);
 vec3 side=mix(vec3(-12.625,.0,-10.105),vec3(12.625,10.381,10.105),step(vec3(.0),ray));
 vec3 d=(side-point_in_room)/(ray+vec3(.00001));
 vec3 hit=point_in_room+max(.013,min(d.x,min(d.y,d.z)))*ray;
 vec3 v=normalize(hit-vec3(1.815,1.571,3.511));
 vec2 uv=vec2(atan(v.x,v.z)*.15915494+.5,.5-asin(clamp(v.y,-1.,1.))*.3183099);
 vec3 bounce=textureLod(panorama,uv,.631).rgb;
 float band=pow(max(0.,cos(17.*ray.y+chord*TAU)),23.);
 vec3 tint=COLOR.rgb*COLOR.rgb;
 float edge=pow(1.-abs(dot(n,eye)),3.);
 vec3 reflector=mix(tint,vec3(.94,.86,.61),edge*.58);
 ALBEDO=tint*.73;
 ROUGHNESS=.204;
 METALLIC=.874;
 EMISSION=reflector*(bounce*bounce*5.38+glimmer*1.461+band*.428+.036);
}
