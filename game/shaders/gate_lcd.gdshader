shader_type spatial;
render_mode unshaded;
uniform sampler2D atlas : source_color, filter_linear, repeat_disable;
instance uniform float tile=-1.;
void fragment(){
 vec2 p=clamp(UV,vec2(.001),vec2(.999));
 vec2 offset=vec2(mod(max(tile,0.),4.),floor(max(tile,0.)/4.));
 vec3 feed=texture(atlas,(offset+p)/vec2(4.,3.)).rgb;
 if(tile<0.)feed=mix(vec3(.004,.021,.048),vec3(.015,.106,.128),step(.82,p.y));
 float edge=min(min(p.x,1.-p.x)*2.24,min(p.y,1.-p.y));
 float fine=1.-smoothstep(.45,1.,fwidth(p.y)*400.);
 float scan=1.-fine*.057*(.5+.5*sin(p.y*1256.64));
 float fresnel=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
 vec3 angle=reflect(-VIEW,NORMAL);
 float highlight=1.-smoothstep(.03,.155,abs(angle.x*.91-angle.y*.49-.37));
 vec3 glare=vec3(.57,.76,.9)*(.008+.078*fresnel+.032*highlight)*(.46+.54*(1.-p.y));
 ALBEDO=(feed*1.12*scan+glare)*(.53+.47*smoothstep(.0,.012,edge));
}