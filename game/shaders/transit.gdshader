shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
varying vec3 cell;
varying vec3 face;
uniform float night=0.;
uniform float warmth=0.;
void vertex(){cell=VERTEX;face=NORMAL;}
void fragment(){
 vec3 base=pow(max(COLOR.rgb,vec3(.01)),vec3(2.2));
 // Bounced sky near the windows and warm fluorescents between seat rows.
 float depth=abs(cell.x);
 float endcap=smoothstep(2.91,5.,abs(cell.z));
 float skylight=clamp(.216+.513*depth+.29*endcap,.0,1.);
 float lamp=.56+.44*max(.0,face.y);
 float floor_height=mod(cell.y-.295,2.024);
 float wave=.652+.348*cos(2.416*cell.z);
 float joint=.218+.782*smoothstep(.0,.431,floor_height);
 vec3 glow=vec3(1.,.764,.488)*night*(.19+.216*wave)*lamp*joint;
 vec3 daylight=vec3(.69,.783,.837)*skylight*(.35-.303*night);
 EMISSION=base*(glow+daylight);
 ALBEDO=base*.439;
 SPECULAR=.239;
 METALLIC=.108;
 ROUGHNESS=.518;
}
