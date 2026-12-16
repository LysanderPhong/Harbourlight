shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/mirrors.gdshaderinc"
varying vec3 position;
varying vec3 centre;
void vertex(){
 position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 centre=MODEL_MATRIX[3].xyz;
}
void fragment(){
 vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
 vec3 v=normalize(CAMERA_POSITION_WORLD-position);
 float dt=length(CAMERA_POSITION_WORLD-position);
 float near=1.-smoothstep(5.,18.,dt);
 float h=UV2.y;
 float idx=floor(UV2.x+.51);
 float metal=1.-step(1.5,idx);
 float band=step(2.5,idx);
 float bright=step(.5,idx)*metal;
 vec3 base=pow(max(vec3(.001),COLOR.rgb),vec3(2.2));
 vec2 plane=vec2((position.x+position.z*.631)*.736,h);
 vec2 detail=texture(weather,plane*vec2(3.54,1.84)+centre.zx*.133).gr;
 float fine=texture(weather,plane*vec2(.761,16.9)).g;
 float scratches=smoothstep(.521,.861,fine)*near;
 float soil=1.-smoothstep(.04,.24,h+.121*(detail.x-.5));
 float flecks=smoothstep(.588,.873,detail.y*.75+fine*.25)*near;
 float loss=(1.-metal)*flecks*.84;
 base=mix(base,vec3(.24,.255,.218),loss);
 float crown=smoothstep(.801,.87,h);
 float facing=clamp(abs(dot(n,v)),.001,.999);
 float edge=pow(1.-facing,3.7);
 vec3 ref=reflect(-v,normalize(n+vec3(.003,1.,-.002)*(detail.y-.5)*.069*near));
 vec3 image=skyline(position,n,ref,dt+16.,.48);
 float sun=smoothstep(.74,.997,warmth);
 float day=1.-.677*night;
 vec3 tint=mix(vec3(.79,.918,1.),vec3(1.,.916,.786),sun);
 vec3 wash=image*.758+day*mix(vec3(.026,.028,.031),vec3(.102,.169,.222),smoothstep(-.32,.415,ref.y));
 float anisotropy=.862+.148*detail.y+near*(fine-.5)*.218;
 float hard=.703+.297*bright;
 float ground=.896-.378*soil;
 vec3 reflectance=wash*tint*anisotropy*(.251+.37*edge+.084*crown)*hard;
 reflectance*=metal*ground;
 vec3 c=base*ground*(.836+detail.y*.213+near*.227*(fine-.5));
 c=mix(c,c*vec3(.82,.693,.55),soil*.6+flecks*.137);
 ALBEDO=c*(1.-bright*.417);
 ROUGHNESS=clamp(.546-.166*bright+.207*soil+.123*scratches-.096*showers,.269,.855);
 METALLIC=metal*(.511-.178*soil);
 SPECULAR=.34+.115*bright;
 EMISSION=min(vec3(1.12),reflectance+band*c*(.14+.429*night)*(.621+.379*facing)*(.73+.421*detail.y));
 AO=clamp(.669+.383*smoothstep(.02,.094,h)-.289*soil,.1,1.);
}

