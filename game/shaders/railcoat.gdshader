shader_type spatial;
render_mode cull_disabled;
uniform sampler2D roof_map:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D brushed:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 accent:source_color=vec3(.94,.27,.048);
varying vec3 uvw;
varying vec3 world_normal;
varying vec3 pos;
void vertex(){
 uvw=VERTEX;
 world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float stripe(float c,float a,float b,float aa){
 return smoothstep(a-aa,a+aa,c)*(1.-smoothstep(b-aa,b+aa,c));
}
void fragment(){
 vec3 n=normalize(world_normal);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-pos);
 if(dot(n,eye)<.0)n=-n;
 vec3 r=reflect(-eye,n);
 vec2 st=vec2(atan(r.x,r.z)*.15915494+.5,acos(clamp(r.y,-1.,1.))*.31830988);
 vec3 env=textureLod(roof_map,st,1.86).rgb;
 float wear=texture(brushed,uvw.zx*.31+uvw.y*.25).y;
 float z=abs(uvw.z);
 float x=abs(uvw.x);
 float y=uvw.y;
 float aa=max(.006,.604*length(fwidth(uvw)));
 float line_y=y-.093-.31*(1.-smoothstep(.0,9.53,z));
 float king=smoothstep(.05,1.,z);
 float paint=king*(stripe(line_y,.213,.421,aa)+stripe(line_y,.146,.179,aa));
 float wind0=z-3.27-x*x*2.184;
 float wind1=8.469-.92*x*x-z;
 float window=smoothstep(-aa,aa,wind0)*smoothstep(-aa,aa,wind1)*smoothstep(.16,.74,n.y);
 float wrap=stripe(y,.662,1.934,aa)*smoothstep(4.913,9.896,z+x*.628);
 float border=max(window,wrap);
 vec3 chassis=vec3(.924,.94,.926)*(.887+.212*wear);
 float trim=1.-smoothstep(-.24-aa,-.24+aa,line_y);
 vec3 colour=mix(chassis,accent,paint);
 colour=mix(colour,vec3(.069,.083,.089),trim);
 vec3 glass=mix(vec3(.013,.019,.027),vec3(.02,.071,.104),window);
 float panes=1.-smoothstep(.543,.558,abs(z-8.618)-.213*y);
 float seal=1.-smoothstep(.006,.019,abs(z-8.633+.196*y));
 seal+=1.-smoothstep(.009,.021,abs(z-10.91));
 seal+=stripe(y,-.1,-.074,aa)*.847;
 colour=mix(colour,glass,border);
 colour*=1.-.479*seal;
 float rect=length(vec2((x-.784)*2.51,(y-.28)*5.792));
 float units=step(.13,z)*step(z,3.61);
 float bezel=(1.-smoothstep(.883,1.017,rect))*units;
 colour=mix(colour,vec3(.009,.023,.041),bezel);
 float flare=bezel*(1.-smoothstep(.396,.89,rect));
 float lamp=flare*smoothstep(.812,.828,x)+stripe(rect,.62,.721,.057)*bezel;
 float f=pow(1.-max(.0,dot(n,eye)),4.);
 vec2 lattice=pos.xz+r.xz*abs((.0-uvw.y+4.703)/max(.01,r.y));
 vec2 distance_nm=abs(fract(lattice/vec2(3.77,10.294)+vec2(.5,.113))-.5);
 vec2 pen=clamp(fwidth(distance_nm),vec2(.013),vec2(.197));
 vec2 lights=vec2(1.)-smoothstep(vec2(.026,.242)-pen,vec2(.026,.242)+pen,distance_nm);
 float overhead=lights.x*(.44+.56*lights.y)*smoothstep(.0,.39,r.y);
 vec3 reflection=mix(env*.227,env*.863,border)+vec3(.62,.72,.76)*overhead;
 NORMAL=normalize((VIEW_MATRIX*vec4(n,.0)).xyz);
 ALBEDO=colour;
 EMISSION=reflection*(.152+.317*f+.116*border)+vec3(.8,.944,1.)*lamp*3.879+colour*.117;
 SPECULAR=.5;
 METALLIC=.143+.287*trim+.13*border;
 ROUGHNESS=mix(.23+wear*.031,.106,border);
 CLEARCOAT=.833;
 CLEARCOAT_ROUGHNESS=.127;
}
