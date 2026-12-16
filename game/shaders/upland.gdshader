shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
#include "res://shaders/skyfield.gdshaderinc"
#include "res://shaders/sunline.gdshaderinc"
uniform sampler2D variation : filter_linear_mipmap, repeat_enable;
uniform sampler2D broadleaf : filter_linear_mipmap, repeat_disable;
uniform float amber=0.;
uniform float night=0.;
uniform float showers=.0;
uniform vec3 solar=vec3(-.85,.39,.33);
varying vec3 world;
varying vec3 slope;
varying vec3 across;
varying vec3 species;
varying vec2 bin;
varying float height;
varying float mature;
void vertex(){
 vec3 centre=MODEL_MATRIX[3].xyz;
 float d=distance(centre,CAMERA_POSITION_WORLD);

 float id=fract(dot(centre,vec3(.76323,.773,.3124)));
 float h=VERTEX.y;
 // Keep roots fixed in world space, even while walking through a grove.
 VERTEX.x+=.0077*h*sin(.27*TIME+centre.z*.061+id*6.);
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 slope=INSTANCE_CUSTOM.xyz;
 across=normalize(mat3(MODEL_MATRIX)*vec3(cos(UV2.y),.0,-sin(UV2.y)));
 species=vec3(id,fract(dot(centre.xz,vec2(.1234,.9325))),INSTANCE_CUSTOM.w);
 float tile=mod(floor(16.*id)+UV2.x,16.);
 bin=vec2(mod(tile,4.),floor(tile*.25));
 height=h;
 mature=smoothstep(370.,1660.,d);
}
void fragment(){
 vec2 coord=.25*(bin+mix(vec2(.022),vec2(.978),UV));
 // The coarsest mip is per clump. A larger footprint must not cross a
 // species boundary when looking nearly parallel to a spray of leaves.
 vec2 dx=dFdx(coord);
 vec2 dy=dFdy(coord);
 float scale=max(length(dx),length(dy));
 float lod=clamp(log2(max(.001,scale*512.))-.486,.0,4.34);
 vec4 field=textureLod(broadleaf,coord,lod);
 ALPHA=field.a;
 ALPHA_SCISSOR_THRESHOLD=mix(.422,.278,mature)+.079*smoothstep(3.2,4.3,lod);
 vec3 r=normalize(across);
 vec2 projected=field.rg*2.-1.;
 vec3 v=normalize(CAMERA_POSITION_WORLD-world);
 vec3 normal=normalize(mix(slope,vec3(.0,1.,.0),.217)+r*(projected.x*.74)+vec3(.0,projected.y*.351,.0)+v*.26);
 NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
 vec3 forest=texture(variation,world.xz*.0027).rgb;
 vec2 tick=world.xz+world.y*vec2(.514,.235);
 vec3 lobe=texture(variation,tick*.022+species.xy*.16).rgb;
 vec3 tips=texture(variation,tick*.081).rgb;
 float light=clamp(.136+height*.421+field.b*.353+lobe.g*.249+(tips.g-.5)*.261,.093,1.24);
 float tone=clamp(species.y*.168+.787*forest.r+species.x*.121+.392-.918*species.z+(lobe.b-.48)*.31,.0,1.);
 vec3 leaf=mix(vec3(.022,.047,.046),vec3(.107,.119,.057),tone);
 float micro=(field.b*.886+.464)*(.787+.418*tips.b);
 leaf*=light*(.871+.251*species.x)*micro;
 float clear=amber>.1?in_light(world+vec3(.0,1.92,.0)):1.;
 float cut=smoothstep(-.25,.74,dot(slope,solar));
 float lit=max(.0,dot(normal,solar));
 float scattering=clear*(.48+.52*cut)*(.156+.844*amber);
 vec3 highlight=vec3(.067,.072,.029)*light*pow(lit,2.54)*scattering*micro;
 ALBEDO=(leaf*mix(.591,.943,clear)+highlight)*(1.-.134*showers);
 EMISSION=(leaf*(.184+.196*clear)+highlight*.46)*(1.-.897*night);
 ROUGHNESS=.983;
 vec4 field0=skyfield(world+vec3(0.,6.,0.),amber);
 ALBEDO*=mix(.461,1.,field0.x);
 EMISSION*=mix(.59,1.,field0.x);
}
