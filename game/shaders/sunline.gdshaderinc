// The swept elevation field stores the altitude of the last blocker and
// distance to it, at the altitude and azimuth of the 18:21 summer sun.
uniform sampler2D occlusion : filter_linear, repeat_disable;
float in_light(vec3 p) {
 vec2 uv=(p.xz+vec2(6912.,4864.))/vec2(15360.,8640.);
 if(min(uv.x,uv.y)<.0||max(uv.x,uv.y)>1.)return 1.;
 vec2 field=textureLod(occlusion,uv,.0).rg;
 float shade=field.r*field.r*640.;
 float halfwidth=.83+field.g*field.g*10.91;
 float open=smoothstep(-halfwidth,halfwidth,p.y-shade);
 return mix(1.,open,smoothstep(.02,1.97,shade));
}
