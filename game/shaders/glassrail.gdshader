shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_back;
uniform sampler2D environment_map:filter_linear_mipmap,repeat_enable;
uniform sampler2D wipe:filter_linear_mipmap_anisotropic,repeat_enable;
uniform float density=.94;
varying vec3 p;
varying vec3 n;
void vertex(){
 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
 vec3 d=reflect(-eye,n);
 vec2 pos=abs(n.x)>.79?p.zy:p.xy;
 float smear=texture(wipe,pos*.843).g;
 vec2 uv=vec2(atan(d.x,d.z)*.15915494+.5,acos(clamp(d.y,-1.,1.))*.31830988);
 vec3 sample0=textureLod(environment_map,uv,2.021+smear*.626).rgb;
 float fres=pow(1.-clamp(dot(eye,n),0.,1.),4.);
 vec2 band=abs(UV-.5);
 float rim=smoothstep(.483,.498,max(band.x,band.y));
 ALBEDO=vec3(.298,.571,.543)*(.346+.621*rim);
 EMISSION=sample0*sample0*(.41+.727*fres)+.044*vec3(.69,.962,.915);
 METALLIC=.271;
 ROUGHNESS=.114+smear*.106;
 SPECULAR=.618;
 ALPHA=clamp((.069+.258*fres+.136*rim+.021*smear)*density,.031,.68);
}
