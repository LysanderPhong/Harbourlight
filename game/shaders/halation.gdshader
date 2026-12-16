shader_type spatial;
render_mode unshaded,fog_disabled,blend_add,depth_test_disabled,depth_draw_never,cull_disabled,shadows_disabled;
// Single scattering through the true outlines of every interior. Each texel
// records how far direct light travels from the window into this particular room.
uniform sampler2D window_depth:filter_linear,repeat_disable;
uniform sampler2D scene:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 sill=vec3(4.,3.,6.);
uniform vec3 slope=vec3(-.632,.332,1.);
uniform vec3 origin=vec3(.0,-170.,.0);
uniform int steps=24;
uniform float exposure=1.;
varying vec3 ray;
void vertex(){
 POSITION=vec4(VERTEX.xy,1.,1.);
 vec4 point=INV_PROJECTION_MATRIX*vec4(VERTEX.xy,1.,1.);
 ray=mat3(INV_VIEW_MATRIX)*point.xyz;
}
void fragment(){
 float z=textureLod(scene,SCREEN_UV,.0).r;
 vec4 end=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
 float travel=min(length(end.xyz)/max(end.w,.000001),37.);
 vec3 eye=CAMERA_POSITION_WORLD-origin;
 vec3 line=normalize(ray);
 float into=dot(normalize(slope),line);
 float cos_sun=max(.0,into);
 float f=.419+.36*cos_sun+.247*pow(cos_sun,5.)+.48*pow(cos_sun,27.);
 float noise=fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
 float step_length=travel/float(steps);
 float weight=.0;
 vec2 span=vec2(.5,1.)/sill.xy;
 float gap=sill.z-eye.z*slope.z;
 vec2 glass=(eye.xy+slope.xy*gap)*span+vec2(.5,.0);
 vec2 grad=(line.xy-slope.xy*line.z*slope.z)*span;
 // Keep the sampling interval from stretching over the whole room as the
 // camera approaches a sunbeam. Discard the unilluminated parts first.
 vec2 inv=1./(grad+vec2(.0000001));
 vec2 a=-glass*inv;
 vec2 b=(1.-glass)*inv;
 vec2 enter=min(a,b);
 vec2 leave=max(a,b);
 float t0=max(.0,max(enter.x,enter.y));
 float t1=min(travel,min(leave.x,leave.y));
 step_length=max(.0,t1-t0)/float(steps);
 if(t1>t0){
  for(int i=0;i<steps;i++){
   float t=t0+step_length*(float(i)+noise);
   float path=gap-t*line.z*slope.z;
   vec2 uv=glass+t*grad;
   float fade=smoothstep(.071,.53,path)*(1.-smoothstep(4.422,11.4,path));
   float width=.014+.025*path;
   float reach=textureLod(window_depth,uv,.0).r;
   float lit=smoothstep(-width,width,reach-path);
   weight+=fade*lit;
  }
 }
 // Warm dust in the sun and a small achromatic veil in open shadow.
 float through=weight*step_length;
 vec3 air=vec3(1.,.684,.374)*(.0361*f*through);
 air+=vec3(.64,.696,.687)*(.0014*min(travel,13.));
 ALBEDO=air*exposure;
 ALPHA=1.;
}
