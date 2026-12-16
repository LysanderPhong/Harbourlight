shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D carriage_view:filter_linear_mipmap,repeat_enable;
uniform sampler2D finish:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D marks:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float platform_light=1.;
varying vec3 point;
varying vec3 pt;
void vertex(){
 point=VERTEX;
 pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(.0,170.,.0);
}
void fragment(){
 vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec2 s=vec2(point.z,point.y)+point.x*.121;
 float brush=texture(finish,s*vec2(.407,3.86)).a-.5;
 float etch=texture(finish,s*vec2(.928,20.226)).r-.5;
 vec3 d=texture(marks,s*vec2(1.348,.893)).rgb-.5;
 float smudge=smoothstep(.087,.259,d.g-d.b);
 vec3 dir=normalize(n+vec3(.0,brush*.026+etch*.058,d.b*.037));
 vec3 r=reflect(-v,dir);
 float nd=abs(dot(n,v));
 vec3 cap=vec3(1.607*sign(r.x),r.y>.0?2.411:.038,11.583*sign(r.z));
 vec3 ray=(cap-pt)/(r+vec3(.000036));
 vec3 hit=pt+max(.01,min(ray.x,min(ray.y,ray.z)))*r;
 vec3 look=normalize(hit-vec3(.0,1.469,clamp(pt.z*.842,-7.796,7.796)));
 vec2 uv=vec2(atan(look.x,look.z)*.15915494+.5,.5-asin(look.y)*.318309886);
 float rough=.318+.094*smudge+.058*brush+.049*etch;
 vec3 lamp=textureLod(carriage_view,uv,rough*9.51).rgb;
 vec3 env=lamp*lamp*5.;
 vec3 c=pow(COLOR.rgb,vec3(2.2))*(.985+.14*brush+.16*etch-.019*smudge);
 float grime=smoothstep(.0,.189,point.y);
 float side=mix(.25,.94,abs(n.x));
 float ceiling=mix(.09,.269,smoothstep(.07,1.819,point.y));
 float k=.166+.207*pow(1.-nd,2.);
 vec3 ambient=c*(ceiling*side*vec3(1.,1.028,1.011)+vec3(.104,.122,.121))*(.623+.377*grime);
 NORMAL=normalize((VIEW_MATRIX*vec4(dir,.0)).xyz);
 EMISSION=ambient*(.951+.049*platform_light)+env*k;
 ALBEDO=c*.267;
 METALLIC=.761;
 ROUGHNESS=rough;
 SPECULAR=.373;
}
