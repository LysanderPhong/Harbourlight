shader_type spatial;
render_mode cull_disabled,unshaded,shadows_disabled,fog_disabled;
uniform sampler2D cement:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float distance_metres=.0;
varying vec3 place;
varying vec3 anchor;
void vertex(){
 place=(MODEL_MATRIX * vec4(VERTEX,1.)).xyz+vec3(.0,170.,.0);
 anchor=VERTEX;
}
void fragment(){
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 v=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 c=pow(max(COLOR.rgb,vec3(.002)),vec3(2.2));
 float longitudinal=place.z-distance_metres+74.4;
 float side=sign(place.x);
 float centre=mod(longitudinal+2.6*side+5.2,10.4)-5.2;
 vec3 lamp=vec3(2.198*side,1.683,place.z-centre);
 vec3 ray=lamp-place;
 ray.z=sign(ray.z)*max(.0,abs(ray.z)-.416);
 float brightness=1./(1.+5.9*dot(ray,ray));
 vec3 l=normalize(ray+vec3(.0001));
 float lambert=max(.0,dot(n,l));
 vec2 coord=vec2(longitudinal,place.y)*vec2(.386,.424);
 vec3 paint=texture(cement,coord).rgb;
 float curve=pow(max(.0,dot(v,reflect(-l,n))),UV2.x<.5?4.:28.);
 vec3 rgb=c*(vec3(.008,.013,.019)+vec3(.327,.449,.541)*(.09+.91*lambert)*brightness);
 rgb+=vec3(.36,.41,.43)*curve*brightness*(UV2.x<.5?.021:.278);
 if(UV2.x<.5)rgb*=.427+paint*2.166;
 if(UV2.x>2.5)rgb+=vec3(.013,.018,.021)*(.63+.57*n.y);
 if(UV2.x>1.5&&UV2.x<2.5)rgb=c*2.269;
 // Light falloff for the visible mouth. The other platform can cast back
 // into the last two rings, with no abrupt change as the doors pass.
 float entry=smoothstep(40.1,47.04,abs(longitudinal));
 rgb+=vec3(.183,.196,.179)*entry*entry*c;
 ALBEDO=rgb*mix(1.,.113,smoothstep(15.,47.,length(VERTEX)));
}
