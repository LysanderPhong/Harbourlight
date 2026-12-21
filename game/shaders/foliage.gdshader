shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D leaves:source_color,filter_linear_mipmap,repeat_disable;
uniform float night=0.;
uniform float showers=.0;
varying vec3 sh;
varying float fade;
varying float sun;
varying float aloft;
#include "res://shaders/branchfold.gdshaderinc"
void vertex(){
 vec3 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 vec3 anchor=MODEL_MATRIX[3].xyz;
 float phase=.53*anchor.x+.3*anchor.z;
 float flutter=sin(1.76*TIME+phase+pos.x*.743)+.37*cos(TIME*3.78+pos.z*1.689+phase*2.);
 float drift=sin(phase*.593+.937*TIME+pos.z*.31);
 float tip=(1.-UV.y)*smoothstep(.08,.81,VERTEX.y);
 float wind=.78+showers*.751;
 VERTEX.x+=(.012*drift*max(.0,VERTEX.y-1.)+.034*tip*flutter)*wind;
 VERTEX.y+=.021*sin(TIME*3.09+phase+VERTEX.z)*tip*wind;
 VERTEX.z+=.022*drift*tip*wind;
 VERTEX=branch_fold(VERTEX,MODEL_MATRIX);
 float salt=fract(sin(dot(anchor.xz,vec2(13.124,28.7)))*282.34);
 sh=pow(COLOR.rgb,vec3(1.61))*mix(vec3(.836,.926,1.04),vec3(1.04,.943,.768),salt);
 sun=1.-smoothstep(.4,3.14,length(VERTEX.xz));
 aloft=smoothstep(.1,7.,VERTEX.y);
 fade=smoothstep(29.,197.,distance(CAMERA_POSITION_WORLD,pos));
 // Point branch normals out of the volume to avoid alternating bright and dark cards.
 vec3 sphere=normalize(vec3(VERTEX.x*.624,VERTEX.y*.454-.737,VERTEX.z*.624));
 vec3 original=NORMAL;
 if(dot(original,sphere)<.0)original=-original;
 NORMAL=normalize(mix(original,sphere,.778));
}
void fragment(){
 vec2 index=vec2(mod(floor(UV2.x+.01),2.),floor((UV2.x+.01)*.5));
 float margin=mix(.006,.029,fade);
 vec4 c=texture(leaves,.5*(index+clamp(UV,margin,1.-margin)),mix(-.281,.17,fade));
 vec3 pigment=c.rgb*sh*(.869+.237*aloft)*(1.-.373*sun);
 pigment=mix(pigment,vec3(dot(pigment,vec3(.25,.651,.099))),.224);
 pigment*=vec3(.813,.813,.898)*(1.-.122*night);
 ALBEDO=pigment*vec3(.803,.835,.916)*(1.-.153*showers);
 ALPHA=c.a;
 ALPHA_SCISSOR_THRESHOLD=.389-.17*fade;
 ROUGHNESS=.723-.16*showers;
 SPECULAR=.163+.119*showers;
 EMISSION=pigment*vec3(.92,1.,1.)*(.078-.042*night);
 BACKLIGHT=pigment*vec3(.29,.381,.242)*(.66+.45*aloft);
}
