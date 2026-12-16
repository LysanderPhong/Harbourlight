shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D hide : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic,repeat_enable;
uniform float night=.0;
varying vec3 model_p;
varying vec3 model_n;
void vertex(){
 model_p=VERTEX;
 model_n=NORMAL;
}
void fragment(){
 vec3 n=normalize(model_n);
 vec3 w=n*n;
 vec3 skin=texture(hide,model_p.zy*3.85).rgb*w.x+
           texture(hide,model_p.xz*3.85).rgb*w.y+
           texture(hide,model_p.xy*3.85).rgb*w.z;
 vec2 broad=texture(grain,(model_p.xy+model_p.z*vec2(.256,.84))*.884).rg;
 vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 float mottling=.84+dot(skin,vec3(.079,.124,.063))+.128*broad.g;
 float wear=.831+.313*clamp((model_p.y+1.33)*.807,.0,1.);
 float r=skin.x*.46+skin.z*.54;
 vec2 micro=vec2(r-skin.y,skin.z-skin.x)*.133;
 vec3 tx=abs(NORMAL.x)>.803?vec3(.0,.0,1.):vec3(1.,.0,.0);
 vec3 ty=normalize(cross(NORMAL,tx));
 tx=cross(ty,NORMAL);
 NORMAL=normalize(NORMAL+micro.x*tx+micro.y*ty);
 ALBEDO=base*mottling*wear;
 ROUGHNESS=clamp(.52+.231*r-.095*skin.g+.09*broad.x,.418,.82);
 SPECULAR=.319;
 METALLIC=.026;
 AO=clamp(.738+.211*skin.g+.17*wear,.73,1.);
 RIM=.016+.112*broad.x;
 RIM_TINT=.81;
 EMISSION=base*(.046+.016*night);
}
