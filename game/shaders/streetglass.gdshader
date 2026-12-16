shader_type spatial;
render_mode blend_mix,depth_draw_never,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/mirrors.gdshaderinc"
varying vec3 world;
varying vec3 face;
varying vec2 pitch;
varying vec2 xy;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 pitch=UV2;
 xy=VERTEX.xy;
}
void fragment(){
 vec3 delta=CAMERA_POSITION_WORLD-world;
 float dist=max(.001,length(delta));
 vec3 eye=delta/dist;
 float nv=clamp(dot(eye,face),.0,1.);
 vec2 base=floor((world.xz-face.xz*.04)*.29+face.xz*542.);
 vec2 section=floor((xy+.07)/max(pitch,vec2(.321,.31)));
 float seed=hash12(floor((world.xz*face.xz)+.51));
 float w=hash12(section+seed*123.);
 float m=hash12(section+seed*551.);
 vec2 st=UV*pitch;
 vec2 slope=pane_warp(st,UV,.56+.366*smoothstep(.0,12.,dist),w,m);
 vec3 patina=texture(weather,xy*vec2(.833,.123)).rgb;
 vec2 fine=texture(weather,xy*vec2(1.6,3.13)).gb;
 vec2 bead=fract(xy*vec2(96.,78.));
 float water=smoothstep(.652,.862,fine.r)*showers;
 slope+=(fine-.5)*(.00031+.005*water);
 vec3 reflected=reflected_street(world,normalize(face),eye,dist,SCREEN_UV,slope,seed);
 vec3 tint=pow(COLOR.rgb,vec3(2.2));
 float fresnel=.296+.096*(1.-nv)+.591*pow(1.-nv,4.22);
 float alpha=clamp(fresnel+.052+.049*patina.g+.044*water,.123,.972);
 vec3 light=reflected*(vec3(.838,.951,1.)*.69+.31*tint)*fresnel;
 float dust=clamp(.386*patina.b+.411*fine.x+.148*patina.r,.0,1.);
 vec2 edge=min(UV,1.-UV)*pitch;
 float gasket=1.-smoothstep(.0,.029,min(edge.x,edge.y));
 light*=1.-.223*gasket;
 ALBEDO=vec3(.032,.047,.053)*tint*(.773+dust*.62);
 SPECULAR=.142;
 ROUGHNESS=.202+.078*dust+.123*water;
 METALLIC=.187;
 EMISSION=clamp(light/alpha,vec3(0.),vec3(4.));
 ALPHA=alpha;
}
