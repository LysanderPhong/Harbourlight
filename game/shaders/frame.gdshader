shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float balance:hint_range(-1.,1.)=0.;
uniform float sky_grad:hint_range(0.,1.)=1.;
float luma(vec3 c){return dot(c,vec3(.2126,.7152,.0722));}
void fragment(){
 vec2 p=SCREEN_UV;
 vec2 dx=vec2(SCREEN_PIXEL_SIZE.x,0.);
 vec2 dy=vec2(0.,SCREEN_PIXEL_SIZE.y);
 vec3 c=textureLod(frame,p,0.).rgb;
 vec3 a=textureLod(frame,p+dx,0.).rgb;
 vec3 b=textureLod(frame,p-dx,0.).rgb;
 vec3 d=textureLod(frame,p+dy,0.).rgb;
 vec3 e=textureLod(frame,p-dy,0.).rgb;
 vec3 blur=.25*(a+b+d+e);
 float l=luma(c);
 // Gentle microcontrast recovery without double-sharpening over FSR2/TAA.
 vec3 edge=clamp(c-blur,vec3(-.055),vec3(.055));
 float contrast_gate=1.-smoothstep(.042,.28,abs(luma(blur)-l));
 c+=edge*(.04+.135*contrast_gate);
 float skin=smoothstep(.045,.16,c.r-c.g)*smoothstep(.015,.11,c.g-c.b)*(1.-smoothstep(.55,.88,c.r-c.b));
 float white=smoothstep(.66,.995,l);
 // Take04 trailer film toe + adaptive vibrance (richer colour than the muted trailer,
 // while keeping skin tones natural and pure solar highlights neutral).
 vec3 tone=vec3(.011,.020,.028)*(1.-smoothstep(.07,.43,l))*(1.-skin);
 float chroma=max(c.r,max(c.g,c.b))-min(c.r,min(c.g,c.b));
 float vib=(1.-smoothstep(.16,.68,chroma))*(1.-.72*skin)*(1.-.75*white);
 c=mix(vec3(l),c,1.022+.068*vib-.048*white);
 c+=tone+vec3(.005,.002,-.005)*white;
 // Optional F3/F4 white-balance trim.
 float protect=(1.-.48*smoothstep(.768,.998,l))*(1.-.34*skin);
 c*=vec3(1.)+balance*vec3(.124,.012,-.169)*protect;
 // Take04 curve04 midtone S-contrast and soft highlight shoulder roll-off.
 l=luma(c);
 float film_mid=4.*l*(1.-l);
 float cooler=(1.-smoothstep(.126,.53,l))*(1.-.84*skin);
 float gold=smoothstep(.28,.84,l)*smoothstep(-.04,.107,c.r-c.b);
 vec3 lift=vec3(-.007,.005,.013)*cooler*film_mid;
 lift+=vec3(.019,.004,-.014)*gold*(1.-.72*skin);
 c+=lift;
 c+=.058*(c-vec3(l))*film_mid*(1.-.76*skin);
 c+=.074*(l-.416)*film_mid;
 c=mix(c,vec3(.982)-.24*(vec3(1.)-c)*(vec3(1.)-c),smoothstep(vec3(.76),vec3(1.),c)*.24);
 // Take04 edge04 optical sky graduation + smooth cinema lens vignette.
 float r2=pow((p.x-.498)*1.68,2.)+pow((p.y-.51)*1.46,2.);
 float lens_falloff=1.-.064*pow(max(r2,.0),1.58);
 float top_nd=sky_grad*.054*pow(max(.0,1.-p.y/.47),2.)*(1.-.48*white);
 c*=clamp(lens_falloff-top_nd,.76,1.);
 float frame_jitter=fract(TIME*13.713)*52.982;
 float noise=fract(52.982*fract(dot(floor(FRAGCOORD.xy)+vec2(frame_jitter,frame_jitter*.73),vec2(.06711,.00584))));
 c+=(noise-.5)*(.0052-.0024*white);
 COLOR=vec4(max(c,vec3(.0)),1.);
}
