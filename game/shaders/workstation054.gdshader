shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform sampler2D hall:source_color,filter_linear_mipmap,repeat_enable;
varying vec3 n;
varying vec3 w;
void vertex(){
 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float rect(vec2 p,vec2 a,vec2 b,float aa){
 vec2 s=max(a-p,p-b);
 return 1.-smoothstep(-aa,aa,max(s.x,s.y));
}
void fragment(){
 vec2 q=UV;
 float aa=max(.0008,fwidth(q.y)*.56);
 float page=rect(q,vec2(.013,.029),vec2(.987,.971),aa);
 vec3 col=vec3(.014,.049,.091);
 col=mix(col,vec3(.051,.149,.202),rect(q,vec2(.018,.05),vec2(.982,.184),aa));
 col+=vec3(.126,.49,.486)*rect(q,vec2(.048,.084),vec2(.281,.128),aa);
 vec2 pos=vec2(q.x,(q.y-.227)*8.5);
 float row=floor(pos.y);
 float a=fract(sin(row*43.1)*132.48);
 float area=rect(q,vec2(.048,.216),vec2(.922,.936),aa);
 float aa0=aa*8.5;
 float band=rect(vec2(q.x,fract(pos.y)),vec2(.056,.128),vec2(.51+.137*a,.453),aa0);
 vec3 status=mix(vec3(.98,.55,.038),vec3(.055,.714,.536),step(.32,a));
 col+=area*(.031*mod(row,2.)+vec3(.398,.541,.664)*band+status*rect(vec2(q.x,fract(pos.y)),vec2(.76,.21),vec2(.88,.55),aa0));
 float fall=clamp(dot(normalize(CAMERA_POSITION_WORLD-w),n),.0,1.);
 vec3 rv=reflect(normalize(w-CAMERA_POSITION_WORLD),n);
 vec3 env=textureLod(hall,vec2(atan(rv.x,rv.z)*.15915494+.5,acos(clamp(rv.y,-1.,1.))*.31830988),2.35).rgb;
 ALBEDO=vec3(.009,.014,.022)+col*page*.22;
 EMISSION=page*(col*(.22+.52*fall)+env*(.029+.17*pow(1.-fall,3.)));
 ROUGHNESS=.238;
 SPECULAR=.42;
}
