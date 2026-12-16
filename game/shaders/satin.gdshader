shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D environment_map:filter_linear_mipmap,repeat_enable;
uniform vec3 hue:source_color=vec3(.75,.76,.76);
uniform float warm=.0;
varying vec3 p;
varying vec3 n;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec2 coord=p.xy*vec2(.833,2.965);
 vec3 cotton=texture(grain,coord).rgb;
 float line=texture(grain,p.xy*vec2(.094,5.24)).b-.5;
 float flecks=cotton.r-.5;
 vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
 vec3 refl=reflect(-eye,n);
 vec2 uv=vec2(atan(refl.x,refl.z)*.15915494+.5,acos(clamp(refl.y,-1.,1.))*.31830988);
 vec3 reflected=vec3(0.);
 for(int k=-4;k<=4;k++){
  vec3 bounced=textureLod(environment_map,uv+vec2(float(k)*.009,.0),3.294).rgb;
  reflected+=bounced*bounced*.556;
 }
 float beam=pow(max(.0,1.-abs(refl.x-.08)),5.3);
 float height=p.y+170.;
 float trim=smoothstep(.0,.176,height);
 vec3 base=hue*(.806+.075*flecks+.177*line)*(.85+.24*trim);
 vec3 light=mix(vec3(.697,.77,.84),vec3(.91,.733,.538),warm);
 vec3 rim=light*(.064+.17*beam)*(.69+.24*sin(uv.x*27.+2.*refl.y));
 ALBEDO=base;
 METALLIC=.687;
 SPECULAR=.57;
 ROUGHNESS=clamp(.337+.098*line+.082*flecks,.21,.461);
 ANISOTROPY=.63;
 ANISOTROPY_FLOW=vec2(1.,0.);
 EMISSION=(.371*reflected*hue+rim)*(.935+.123*line+.083*flecks)*mix(.538,1.,trim);
}
