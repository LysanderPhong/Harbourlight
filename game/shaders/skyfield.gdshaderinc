// 9x9 rolling cache. Layers repeat every nine 1152m blocks.
uniform sampler2DArray districts_light: filter_linear, repeat_disable;
uniform ivec4 districts_ready = ivec4(0);
uniform vec2 districts_centre=vec2(-500.);
vec4 skyfield(vec3 pos,float evening){
 vec2 uv=(pos.xz+vec2(37440.,31680.))/1152.;
 vec2 tile=floor(uv);
 vec2 offset=abs(uv-districts_centre-.5);
 float rad=max(offset.x,offset.y);
 float outland=max(max(-6240.-pos.x,pos.x-8100.),max(-4596.-pos.z,pos.z-3192.));
 if(rad>4.5||outland<.0)return vec4(1.,1.,0.,0.);
 vec2 index=mod(tile,9.);
 int layer=int(index.x+9.*index.y);
 if ((districts_ready[layer/21] & (1 << (layer%21)))==0) return vec4(1.,1.,0.,0.);
 vec4 pack0=textureLod(districts_light,vec3(fract(uv),float(layer)),.0);
 float occ=mix(pack0.r,pack0.g,evening);
 float reach=1.-smoothstep(3.43,4.49,rad);
 float shade=smoothstep(-3.8,2.25,pos.y+2.9-occ*occ*1030.93);
 return mix(vec4(1.,1.,.0,.0),vec4(shade,pack0.b,pack0.a,1.),reach);
}
