shader_type spatial;
render_mode cull_disabled,blend_mix,depth_prepass_alpha;
uniform sampler2D reflection:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D smudge:filter_linear_mipmap,repeat_enable;
uniform float dim=.0;
uniform float rain=.0;
uniform float motion=.0;
varying vec3 pt;
varying vec3 n;
varying vec2 size0;
void vertex(){
 pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 size0=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
}
float salt(vec2 q){return fract(sin(dot(q,vec2(143.,91.3)))*18591.618);}
float pane(vec2 p,vec2 b,float r){
 vec2 k=abs(p)-b+r;
 return min(max(k.x,k.y),.0)+length(max(k,vec2(.0)))-r;
}
void fragment(){
 vec3 eye=normalize(CAMERA_POSITION_WORLD-pt);
 vec2 p=(UV-.5)*size0;
 vec2 b=size0*.5-vec2(.146,.096);
 float k=pane(p,b,.12);
 float aa=max(.001,.73*fwidth(k));
 float seal=smoothstep(-aa,.003+aa,k);
 float trim=smoothstep(.026-aa,.03+aa,k);
 float lightlip=1.-smoothstep(.002,.007+aa,abs(k-.024));
 float f=pow(1.-abs(dot(eye,n)),3.);
 vec3 r=reflect(-eye,n);
 if(r.z>0.)r.z=-r.z;
 vec2 uv=vec2(.5+.446*r.x+.134*cos(pt.z*2.),.512-.554*r.y);
 vec2 raindrop=vec2(pt.z*14.,pt.y*8.);
 raindrop.x-=motion*14.;
 vec2 cell=fract(raindrop)-.5;
 float noise=salt(floor(raindrop));
 float drops=(1.-smoothstep(.021,.092,length(cell-vec2(sin(73.*noise),cos(11.*noise))*.31)))*rain*step(.48,noise);
 uv+=drops*.018;
 vec3 warm=textureLod(reflection,uv,1.521+1.861*f).rgb;
 float smear=texture(smudge,pt.zy*.91).g;
 vec3 plastic=vec3(.416,.396,.334)*(.88+.23*smear)*(.833-.223*dim);
 vec3 glass=vec3(.029,.061,.073);
 vec3 bead=vec3(.012,.016,.021);
 ALBEDO=mix(mix(glass,bead,seal),plastic,trim);
 EMISSION=warm*(.268+dim*.336+f*.124)*(1.-seal)+vec3(.162,.177,.186)*lightlip;
 ALPHA=mix(clamp(.027+.182*dim+.276*f+.045*smear+.191*drops,.03,.682),1.,seal);
 ROUGHNESS=mix(.081,.491,trim);
 SPECULAR=.46;
}
