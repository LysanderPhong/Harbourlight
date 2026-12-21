shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D eye_atlas : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float hazel=1.;
instance uniform vec4 fixation : instance_index(5) = vec4(0.0);
float sqr(float x){return x*x;}
void fragment(){
 bool right=UV.x>UV.y;
 vec2 centre=right?vec2(.705,.297):vec2(.291,.707);
 // Calibrated to the left and right cornea UV derivatives in bind space.
 vec2 aim=fixation.xy;
 aim.x+=right?fixation.z:-fixation.z;
 vec2 local=UV-centre-vec2(right?.005:-.005,.004)-aim;
 local.y+=(right?-.115:.115)*aim.x;
 float d=length(local);
 float span=clamp(fwidth(d),.001,.036);
 vec2 shifted=centre+local*(1.001-.083*exp2(-d*d*194.));
 vec3 pigment=texture(eye_atlas,shifted).rgb;
 float width=.117-.019*hazel;
 float iris=1.-smoothstep(width-.003-span,width+.003+span,d);
 float pupil=1.-smoothstep(.041-span,.048+span,d+.004*hazel+fixation.w);
 float limbus=(1.-smoothstep(.006,.026+span,abs(d-width+.01)));
 float cradle=clamp((local.y+.078)*6.5,.0,1.);
 float rim=smoothstep(.08,.251,abs(local.x));
 vec3 ivory=mix(vec3(.605,.534,.509),vec3(.353,.221,.183),rim)*pigment;
 float flecks=dot(pigment,vec3(.192,.699,.109));
 vec3 grey=vec3(.371,.438,.446)*flecks;
 grey+=vec3(.203,.13,.042)*flecks*exp2(-sqr((d-.054)*36.));
 vec3 color=mix(grey,pigment*vec3(.359,.54,.476),hazel);
 color=mix(color,vec3(.114,.059,.026)*(.471+flecks),.551*hazel);
 color*=.922-.381*limbus;
 color=mix(color,vec3(.003,.002,.002),pupil*.97);
 ivory=mix(ivory,max(ivory,vec3(.477,.444,.382)),hazel*.874);
 vec3 cornea=mix(ivory,color,iris);
 vec3 n=normalize(NORMAL);
 if(dot(n,VIEW)<.0)n=-n;
 vec3 normal=normalize(n+vec3(local.x,-local.y,.0)*iris*.51);
 float visible=1.-smoothstep(1.2,4.9,length(VERTEX));
 // Two soft waterfront highlights on the cornea. The island above
 // the iris is in lid shadow and the lower edge catches skylight.
 float pool=exp2(-sqr((local.y+.017)*28.))*(1.-smoothstep(.032,.159,d));
 vec2 highlight=local+aim*.769+clamp(VIEW.xy,-.55,.55)*vec2(.019,-.017);
 vec2 q=highlight-vec2(-.034,-.023);
 vec2 s=highlight-vec2(-.011,-.026);
 float lobe=exp2(-dot(q,q)/(.000095+span*span*.129));
 float pin=exp2(-dot(s,s)/(.000031+span*span*.092));
 float shade=smoothstep(-.041,.037,local.y+aim.y);
 float occ=mix(.378,.854,shade)*mix(.79,1.,cradle);
 ALBEDO=cornea*occ;
 SPECULAR=.26;
 ROUGHNESS=.16;
 CLEARCOAT=.92;
 CLEARCOAT_ROUGHNESS=.06;
 NORMAL=normal;
 // Let the cornea clearcoat reflect real scene lights/IBL; keep a subtle catchlight fallback.
 EMISSION=(vec3(.486,.542,.599)*lobe+vec3(.289,.316,.362)*pin+vec3(.015,.026,.032)*pool)*visible*.22+cornea*(.013+.031*hazel);
}
