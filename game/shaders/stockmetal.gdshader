shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D panorama:filter_linear_mipmap,repeat_enable;
uniform sampler2D noise_tex:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D finish:filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 point;
varying vec3 place;
void vertex(){
 point=VERTEX;
 place=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz+vec3(.0,170.,.0);
}
void fragment(){
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,.0)).xyz);
 vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,.0)).xyz);
 vec3 dye=pow(COLOR.rgb,vec3(2.2));
 vec2 uv=point.zy;
 float grain=texture(finish,uv*vec2(.698,9.18)).a-.5;
 vec3 mark=texture(noise_tex,uv*vec2(.81,.629)).rgb-.5;
 vec2 sweep=texture(finish,uv*vec2(.352,2.921)).rg-.5;
 float lacquer=smoothstep(.097,.342,dye.r-dye.g);
 vec3 tilt=normalize(vec3((grain*.202+mark.b)*.042,sweep.x*.054+grain*.118,.0)+n);
 vec3 r=reflect(-v,tilt);
 float smoothness=mix(.337,.233,lacquer)+grain*.044+mark.g*.051;
 vec3 side=vec3(16.3*sign(r.x),r.y>.0?3.461:.031,r.z>.0?6.287:-8.02);
 vec3 delta=(side-place)/(r+vec3(.000013));
 vec3 hit=place+max(.02,min(delta.x,min(delta.y,delta.z)))*r;
 vec3 dir=normalize(hit-vec3(clamp(place.x*.916,-15.15,15.15),1.568,1.166));
 vec2 chart=vec2(atan(dir.x,dir.z)*.15915494+.5,.5-asin(clamp(dir.y,-1.,1.))*.31830989);
 vec3 radiance=textureLod(panorama,chart,6.93*smoothness).rgb;
 vec3 env=radiance*radiance*5.;
 float height=clamp(place.y*.311,.0,1.);
 float fres=.093+.377*pow(1.-clamp(abs(dot(n,v)),.0,1.),4.);
 float upward=.887+.123*tilt.y;
 vec3 base=dye*(.972+mark.r*.076+sweep.x*.131+.194*grain);
 float ao=smoothstep(.021,.286,place.y);
 vec3 ambient=(vec3(.109,.154,.189)+vec3(.241,.246,.213)*height)*upward;
 NORMAL=normalize((VIEW_MATRIX*vec4(tilt,.0)).xyz);
 ALBEDO=base*.391;
 EMISSION=(base*ambient+env*(.153+fres+height*.094)*(1.-.704*lacquer))*(.487+.513*ao);
 METALLIC=mix(.771,.251,lacquer);
 ROUGHNESS=smoothness;
 SPECULAR=.213;
}
