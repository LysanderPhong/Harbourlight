shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform vec4 side0=vec4(0.,1.,0.,-3000.);
uniform vec4 side1=vec4(0.,1.,0.,-3000.);
varying vec3 world;
varying flat vec4 clipper;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 uint bits=CAMERA_VISIBLE_LAYERS;
 bool auxiliary=(bits&8u)!=0u&&(bits&2u)==0u;
 clipper=auxiliary&&((bits&32u)!=0u)?side0:(auxiliary&&((bits&64u)!=0u)?side1:vec4(.0,1.,.0,-3000.));
}
uniform float night=0.;
uniform float warmth=0.;
void fragment(){
 if(dot(world,clipper.xyz)-clipper.w<.049)discard;
 float kind=UV2.x;
 float seed=UV2.y;
 vec2 f=abs(fract(UV*vec2(.621,.381)+.5)-.5);
 float pane=smoothstep(.011,.037,f.x)*smoothstep(.011,.028,f.y);
 vec3 amber=mix(vec3(1.,.52,.201),vec3(.592,.814,1.),.1*seed);
 float frame=step(.36,UV.y)*step(UV.y,kind==1.?5.16:3.343)*pane;
 float lit=smoothstep(.0,.36,UV.y)*exp2(-1.71*abs(UV.y-2.882));
 ALBEDO=vec3(.076,.085,.091);
 EMISSION=kind>=.0?amber*(.222+.728*night)*(.084+lit*.281)*frame:vec3(.022,.024,.037);
 ROUGHNESS=.583;
 SPECULAR=.233;
}
