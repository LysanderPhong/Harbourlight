shader_type spatial;
render_mode cull_disabled,blend_mix,depth_prepass_alpha;
uniform sampler2D roof_map:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D points:filter_linear_mipmap,repeat_enable;
varying vec3 p;
varying vec3 n;
varying vec2 metres;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 metres=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
}
void fragment(){
 vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
 vec3 normal=faceforward(n,-eye,n);
 vec2 xy=(UV-.5)*metres;
 vec2 dim=metres*.5-vec2(.122,.143);
 vec2 u=abs(xy)-dim+.146;
 float dist=length(max(u,vec2(.0)))+min(max(u.x,u.y),.0)-.146;
 float aa=max(.003,fwidth(dist)*.88);
 float casing=smoothstep(-aa,aa,dist);
 float bead=(1.-smoothstep(.002,.014+aa,abs(dist+.009)));
 float dust=texture(points,vec2(p.z*.343,p.y*.117)).b;
 vec3 r=reflect(-eye,normal);
 vec2 st=vec2(atan(r.x,r.z)*.15915494+.5,acos(clamp(r.y,-1.,1.))*.31830988);
 vec3 env=textureLod(roof_map,st,1.988+.8*dust).rgb;
 float f=pow(1.-abs(dot(n,eye)),3.);
 vec2 grid=p.xz+r.xz*(4.682-p.y-170.)/max(.012,r.y);
 float line=abs(fract(grid.x/3.77+.5)-.5);
 float soft=clamp(fwidth(line),.014,.238);
 float strip=(1.-smoothstep(.023-soft,.023+soft,line))*smoothstep(.0,.56,r.y);
 vec3 reflected=env*.796+vec3(.687,.796,.843)*strip;
 vec3 col=mix(vec3(.072,.165,.208),vec3(.008,.015,.019),casing);
 ALBEDO=col;
 EMISSION=col*.118+(reflected*(.693+.62*f))*(1.-casing*.863)+vec3(.038)*bead;
 ROUGHNESS=mix(.076,.188,casing)+dust*.046;
 SPECULAR=.562;
 METALLIC=.211;
 ALPHA=mix(.317+.217*f+.081*dust,1.,max(casing,bead));
}
