shader_type canvas_item;
render_mode unshaded,blend_disabled;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;
uniform float balance:hint_range(-1.,1.)=0.;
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
 // Recuperate microcontrast without outlining distant lights.
 vec3 edge=clamp(c-blur,vec3(-.077),vec3(.077));
 float contrast_gate=1.-smoothstep(.047,.32,abs(luma(blur)-l));
 c+=edge*(.084+.282*contrast_gate);
 vec2 q=(p-.5)*vec2(1.03,1.14);
 float vig=smoothstep(.07,.77,length(q));
 float skin=smoothstep(.023,.127,c.r-c.g)*smoothstep(.0,.095,c.g-c.b);
 float white=smoothstep(.63,.99,l);
 vec3 tone=vec3(.011,.021,.029)*(1.-smoothstep(.075,.44,l))*(1.-skin);
 c=mix(vec3(l),c,1.-.142*(1.-skin)*(.49+white));
 c+=tone+vec3(.006,.002,-.006)*white;
 // An optional small white-balance trim. Keep the core of the sun and
 // specular highlights near neutral and soften the correction on skin.
 float protect=(1.-.48*smoothstep(.768,.998,l))*(1.-.34*skin);
 c*=vec3(1.)+balance*vec3(.124,.012,-.169)*protect;
 // The shoulder stays neutral on white shirts and bright signs. Skin is kept
 // out of the cooler reflected fill in the blacks. All work is before HUD.
 float film_mid=4.*l*(1.-l);
 float cooler=(1.-smoothstep(.126,.54,l))*(1.-.84*skin);
 float gold=smoothstep(.29,.83,l)*smoothstep(-.04,.107,c.r-c.b);
 vec3 lift=vec3(-.008,.005,.014)*cooler*film_mid;
 lift+=vec3(.018,.003,-.014)*gold*(1.-.72*skin);
 c+=lift;
 c+=.053*(c-vec3(l))*film_mid*(1.-.78*skin);
 c+=.065*(l-.427)*film_mid;
 c*=1.-.108*vig;
 float noise=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))));
 c+=(noise-.5)*(.007-.003*white);
 COLOR=vec4(max(c,vec3(.0)),1.);
}
