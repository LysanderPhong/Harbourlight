shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D arcade : filter_linear_mipmap,repeat_enable;
varying vec3 local;
void vertex(){
 local=VERTEX;
}
vec3 hall(vec3 r,float level){
 vec2 uv=vec2(.5+atan(r.x,r.z)/TAU,.5-asin(clamp(r.y,-1.,1.))/PI);
 return textureLod(arcade,uv,level).rgb;
}
void fragment(){
 // Staggered meridians with diamond-cut, fluted glass between bronze mullions.
 vec3 p=normalize(local);
 float ring=asin(clamp(p.y,-1.,1.))/PI+.5;
 vec2 grid=vec2(19.*(.5+atan(p.x,p.z)/TAU)+ring*3.,ring*15.);
 vec2 tile=fract(grid)-.5;
 vec2 span=.5-abs(tile);
 float edge=min(span.x,span.y);
 float cut=abs(abs(tile.x)-abs(tile.y));
 float aa=clamp(fwidth(edge),.002,.075);
 float join=1.-smoothstep(.012,.012+aa,edge);
 float bevel=1.-smoothstep(.01,.06,edge);
 float rib=.5+.5*cos((tile.x+abs(tile.y)*.56)*TAU*11.);
 float flute=sin((tile.x+abs(tile.y)*.56)*TAU*11.)*(1.-smoothstep(.07,.27,fwidth(grid.x)));
 vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
 vec3 eye=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);
 vec3 u=normalize(cross(n,vec3(.0,1.,.001)));
 vec3 v=cross(u,n);
 vec2 facet=(abs(tile.x)>abs(tile.y)?vec2(sign(tile.x),0.):vec2(0.,sign(tile.y)));
 vec2 tilt=facet*(.058+bevel*.28)+tile*.105+vec2(flute,-flute*.4)*.038;
 vec3 norm=normalize(n+u*tilt.x+v*tilt.y);
 vec3 ray=reflect(-eye,norm);
 float fresnel=pow(1.-max(dot(norm,eye),0.),3.);
 vec3 coat=mix(vec3(1.,.555,.167),vec3(1.,.885,.624),.4*rib+fresnel*.5);
 vec3 gold=hall(ray,1.3)*coat;
 vec3 glass=hall(refract(-eye,norm,.63),3.3)*vec3(.61,.301,.063);
 vec3 beam=vec3(1.,.746,.327)*pow(max(ray.y,0.),8.)*1.35;
 vec3 frame=vec3(.19,.089,.022);
 ALBEDO=mix(coat*.38,frame,join);
 ROUGHNESS=mix(.19,.35,join);
 METALLIC=.71;
 NORMAL=normalize((VIEW_MATRIX*vec4(norm,0.)).xyz);
 EMISSION=(gold*(.59+fresnel*.57)+glass*.63+beam+coat*(.145+.24*(1.-smoothstep(.0,.026+aa,cut))))*(1.-.913*join);
}
