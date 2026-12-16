shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D wash:filter_linear_mipmap,repeat_enable;
uniform float finish=0.;
uniform float warmth=.0;
uniform float night=.0;
uniform vec3 solar=vec3(-.941,.228,.249);
varying vec3 world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 v=mat3(INV_VIEW_MATRIX)*VIEW;
 vec3 r=reflect(-v,n);
 vec3 colour=pow(max(vec3(.0001),COLOR.rgb),vec3(2.2));
 float sep=length(VERTEX);
 float local=1.-smoothstep(2.,27.,sep);
 vec2 grain_axes=vec2(world.x*.766+world.z*.623,world.y*.927+world.z*.318);
 float scratches=texture(wash,grain_axes*vec2(.577,12.31)).g;
 float salt=texture(wash,grain_axes*.693).r;
 float grain=.831+.233*salt+local*.155*(scratches-.5);
 float gloss=1.-clamp(abs(dot(v,n)),.0,1.);
 float fres=gloss*gloss*(.68+.32*gloss);
 float silk=mix(.44,.891,finish);
 float sunset=smoothstep(.90,.98,warmth);
 // Reflected cloud bands on satin stainless steel. A brushed surface has
 // a soft roll-off before it reaches the peak intensity of a sun disc.
 float sky=smoothstep(-.15,.211,r.y);
 float cool=smoothstep(.017,.83,r.y);
 vec3 marine=mix(vec3(.046,.067,.083),vec3(.397,.428,.415),sky);
 marine=mix(marine,vec3(.244,.321,.372),cool);
 float lobe=pow(max(.0,dot(r,solar)),19.);
 float glint=pow(max(.0,dot(r,solar)),71.);
 float rail_colour=.167+.833*finish;
 vec3 radiance=marine*(.23+.194*fres);
 radiance+=vec3(1.,.742,.402)*(.142*lobe+.114*glint)*sunset;
 radiance*=rail_colour*grain;
 float lower=1.-sky;
 ALBEDO=colour*grain*mix(.889,.39,sunset);
 EMISSION=radiance*mix(.341,1.,sunset)*(1.-.695*night);
 METALLIC=mix(silk,mix(.038,.144,finish),sunset);
 SPECULAR=mix(.29,.037,sunset);
 ROUGHNESS=clamp(.584-grain*.154+(.151-.093*finish)*sunset+(salt-.45)*.079,.284,.73);
}
