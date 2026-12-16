shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
varying vec2 point;
uniform vec3 heel_l=vec3(.10,.01,-.04);
uniform vec3 fore_l=vec3(.11,.01,.17);
uniform vec3 heel_r=vec3(-.10,.01,-.04);
uniform vec3 fore_r=vec3(-.11,.01,.17);
uniform float indoor=.0;
uniform float altitude=.0;
void vertex(){point=VERTEX.xz;}
float shade(vec3 a,vec3 b){
 vec2 run=b.xz-a.xz;
 float t=clamp(dot(point-a.xz,run)/max(.00001,dot(run,run)),.0,1.);
 vec3 projection=mix(a,b,t);
 float h=max(.0,projection.y);
 vec2 delta=point-projection.xz;
 float radius=.048+.009*smoothstep(.18,.85,t)+.426*h;
 float k=dot(delta,delta)/(radius*radius);
 float soft=exp(-k*.104)*.348*exp(-8.7*h);
 float close=(1.-smoothstep(.18,2.64,k))*.77*exp(-21.6*h);
 return soft+close*(1.-soft);
}
void fragment(){
 float a=shade(heel_l,fore_l),b=shade(heel_r,fore_r);
 float occlusion=1.-(1.-a)*(1.-b);
 float soft=.255*exp(-8.02*dot(point,point)-4.11*altitude);
 vec2 q=point+vec2(.057,.083);
 soft+=indoor*(.209*exp(-dot(q,q)*4.6))*(1.-soft);
 ALBEDO=vec3(.002,.003,.006);
 ALPHA=min(.846,occlusion+soft*(1.-occlusion))*(1.-smoothstep(.921,1.137,length(point)));
}
