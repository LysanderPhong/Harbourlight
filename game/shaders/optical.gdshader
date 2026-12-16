shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,depth_draw_never;
uniform float night=.0;
uniform float warmth=.0;
void fragment(){
 vec3 V=normalize(VIEW);
 vec3 N=normalize(NORMAL);
 float mu=abs(dot(N,V));
 vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-V,N);
 float rim=pow(clamp(1.-mu,.0,1.),4.);
 float window=1.-smoothstep(.012,.172,abs(ray.y-.184+ray.z*.203));
 vec3 tint=mix(vec3(.114,.186,.217),vec3(.269,.214,.154),warmth*.76);
 vec3 scene=tint*(.271+window*.723+rim*.63);
 vec3 reflection=mix(scene,vec3(.062,.096,.17)*(.31+window),night);
 ALBEDO=vec3(.068,.08,.119);
 ROUGHNESS=.171;
 SPECULAR=.156;
 METALLIC=.14;
 EMISSION=reflection;
 ALPHA=.164+.211*rim+.109*window;
}

