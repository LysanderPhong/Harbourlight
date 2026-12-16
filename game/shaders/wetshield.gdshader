shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled,shadows_disabled,blend_mix;
// UVs are windscreen coordinates in metres. Invert each sinusoidal sweep
// twice, once for each edge of the stroke, to get a per-pixel wetting time.
uniform sampler2D scene : hint_screen_texture,repeat_disable,filter_linear;
uniform sampler2D caps : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D flow : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec4 radial[2];
uniform vec2 arc[2];
uniform float rain=1.;
uniform float age=.0;
uniform float clock=.0;
uniform float interval=1.34;
uniform float period=2.1;
uniform float slip=.0;
uniform float night=.0;
vec2 pass_time(vec2 coord,vec4 radial_data,vec2 angles){
 vec2 d=coord-radial_data.xy;
 float r=length(d);
 float a=atan(d.y,-d.x);
 float f=(a-angles.x)/(angles.y-angles.x);
 float edge=min(min(radial_data.w-r,r-radial_data.z),min(a-angles.x,angles.y-a)*r);
 float u=acos(clamp(1.-2.*f,-1.,1.))*.159154943;
 float outbound=u*interval;
 float inbound=interval-outbound;
 float last=age>=inbound?inbound:(age>=outbound?outbound:inbound-period);
 float dt=max(.0,age-last);
 float layer=smoothstep(-.0045,.0015,edge);
 float regrowth=.74*smoothstep(.031,1.48-rain*.58,dt)+.26*smoothstep(.27,2.27,dt);
 float washed=layer*(1.-regrowth);
 float blade_edge=1.-smoothstep(.001,.004,abs(edge));
 float residual=(.5+.31*sin(r*905.)+.15*sin(r*473.))*smoothstep(.047,.17,dt);
 return vec2(washed,washed*residual+blade_edge*.73);
}
void fragment(){
 vec2 p=UV;
 vec2 cleaned=vec2(.0);
 bool sides=UV2.x>.5;
 if(!sides){
  vec2 left=pass_time(p,radial[0],arc[0]);
  vec2 right=pass_time(p,radial[1],arc[1]);
  cleaned=left.x>=right.x?left:right;
 }
 // Fixed microbeads sit alongside sparse, elongated drops sliding down
 // the pane. Ground speed changes the direction of the moving film.
 vec2 film_flow=texture(flow,vec2(p.x*.962,p.y*.772)).rg-.5;
 vec2 uv=vec2(p.x,-p.y);
 if(sides)uv.x*=UV2.y;
 vec3 bead=texture(caps,uv*2.647+film_flow*.043).rgb;
 vec2 slide=vec2(uv.x*(sides?1.939:2.12),uv.y*1.16);
 slide.x+=film_flow.x*.062-(sides?UV2.y*.311*slip:.012*slip);
 slide.y+=film_flow.y*.059-clock*.059+slip*.032;
 vec3 stream=texture(caps,slide).rgb;
 float wet=smoothstep(.34,.93,rain);
 float moving=stream.b*smoothstep(.39,.691,stream.b+film_flow.x*.31)*(.37+.63*wet);
 float retained=bead.b*(.31+.69*smoothstep(.29-rain*.307,.676,bead.b));
 float deposited=max(moving,retained);
 float seen=clamp((.347+.653*rain)*deposited*(1.-.981*cleaned.x)+cleaned.y*.034,.0,1.);
 vec2 slope=(moving>retained?stream.rg:bead.rg)-.5;
 slope+=cleaned.y*film_flow*.081;
 float rim=smoothstep(.186,.457,length(slope));
 vec2 sample_at=clamp(SCREEN_UV+slope*vec2(.014,.021)*(.468+.532*seen),vec2(.0015),vec2(.9985));
 vec3 source=textureLod(scene,sample_at,.0).rgb;
 float line=pow(max(.0,-slope.y*1.97),3.)*(.24+.76*rim);
 vec3 glow=vec3(.777,.891,1.)*(.032+.18*rim+.677*line)*(.817-.657*night);
 ALBEDO=source*vec3(.89,.954,.98)*(.62+rim*.319)+glow;
 ALPHA=clamp(seen*1.647+cleaned.y*.021,.0,.927);
}
