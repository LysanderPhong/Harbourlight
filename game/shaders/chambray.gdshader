shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled;
uniform sampler2D cloth:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D creases:hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D dirt:filter_linear_mipmap,repeat_disable;
uniform sampler2D detail:filter_linear_mipmap,repeat_enable;
uniform float weight=.543;
uniform float damp=.0;
uniform sampler2D twill:filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 normal;
void vertex(){
 normal=MODEL_NORMAL_MATRIX*NORMAL;
 float height=textureLod(twill,UV,.941).a-.5;
 VERTEX+=NORMAL*max(height*.14,height)*.0047;
}
void fragment(){
 vec3 dye=texture(cloth,UV).rgb;
 vec3 wrinkle=texture(creases,UV).rgb;
 vec4 tailoring=texture(twill,UV);
 float cavity=texture(dirt,UV).r;
 float roll=1.-smoothstep(.00035,.00143,fwidth(UV.x)+fwidth(UV.y));
 float jacket=(UV.x<.356 || UV.x>.707)?1.:.0;
 float facing=1.-clamp(abs(dot(VIEW,NORMAL)),.0,1.);
 float weave=cos(UV.x*12893.1)*sin(UV.y*12437.1)*roll;
 float crack=dot(dye,vec3(.392,.474,.134));
 float bright=smoothstep(.0,.063,crack);
 vec3 ray=normalize(normal);
 float fold=smoothstep(-.61,.846,ray.y)*.65+.35;
 vec2 fibres=texture(detail,UV*7.378).rg-.5;
 float speck=.846-.176*damp+.067*weave+.071*fibres.x;
 float satin=pow(facing,3.331)*.049*smoothstep(.036,.14,crack);
 vec3 linen=vec3(.402,.51,.563)*pow(max(.001,crack)*15.98,1.344);
 linen=min(linen,vec3(.958,.963,.976));
 linen*=.741+.251*cavity;
 vec3 thread=mix(dye,linen,weight*jacket);
 ALBEDO=thread*speck*(.69+.31*tailoring.b)*(1.-.482*max(.0,.49-tailoring.a));
 AO=cavity*tailoring.b;
 AO_LIGHT_AFFECT=.447;
 EMISSION=(thread*fold*.13+satin*vec3(.62,.823,1.))*jacket*weight;
 METALLIC=.0;
 SPECULAR=.236+.132*damp;
 ROUGHNESS=.816-.234*damp;
 RIM=.186*fold;
 RIM_TINT=.566;
 NORMAL_MAP=vec3(clamp(wrinkle.xy+.01*weave+(tailoring.rg-.5)*.869,vec2(.05),vec2(.95)),1.);
 NORMAL_MAP_DEPTH=.927;
}
