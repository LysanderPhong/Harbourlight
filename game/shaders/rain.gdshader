shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;
uniform float downpour=.0;
uniform float darkness=.6;
uniform float clock=0.;
uniform float floor_y=.0;
varying float v;
void vertex() {
 vec3 view=CAMERA_POSITION_WORLD;
 float strength=INSTANCE_CUSTOM.w;
 vec3 vento=vec3(1.73+downpour*1.31,-11.65-(4.72+downpour*2.)*strength,1.14);
 vec3 ext=vec3(29.,18.,29.);
 vec3 delta=(fract((INSTANCE_CUSTOM.xyz-.5)+((vento*clock-view)/ext))-.5)*ext;
 vec3 p=view+delta;
 float meters=length(delta);
 p.y+=VERTEX.y*(.128+.214*strength+.084*downpour);
 p.xz+=VERTEX.y*vec2(-.042,-.024)*(.69+strength*.73);
 p+=INV_VIEW_MATRIX[0].xyz*VERTEX.x*(.009+.0016*meters);
 v=(.056+strength*.161)*(.49+.565*downpour)*smoothstep(.85,2.82,meters)*(1.-smoothstep(8.,15.,meters))*step(floor_y+.046,p.y);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
 vec2 xy=abs(UV-.5)*2.;
 float streak=(1.-smoothstep(.1,1.,xy.x))*(1.-xy.y*xy.y);
 ALBEDO=mix(vec3(.97,.985,1.),vec3(.46,.61,.81),darkness*.74);
 ALPHA=v*streak;
}
