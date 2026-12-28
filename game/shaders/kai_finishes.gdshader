shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// All measurements in metres. Use the scaled instance basis, not world
// projections, so wood and brush grain follow rotated beams and desk rows.
uniform sampler2D aggregate_pbr:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D enamel_pbr:filter_linear_mipmap,repeat_enable;
uniform sampler2D brushed_pbr:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D veneer_pbr:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D linen_pbr:filter_linear_mipmap,repeat_enable;
uniform sampler2D hall:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D oak:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone:source_color,filter_linear_mipmap_anisotropic,repeat_enable;

varying flat vec4 part;
varying flat vec3 dims;
varying flat int face;
varying vec3 obj;
varying vec3 world_n;
varying vec3 world_p;

void vertex(){
 part=INSTANCE_CUSTOM;
 dims=max(vec3(.0001),vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)));
 // Preserve interior.gd's support loops on upholstered seats.
 if(UV2.x>3.5){
  float radius=min(.058,min(dims.x,min(dims.y,dims.z))*(abs(part.x-7.)<.5?.361:.194));
  vec3 axis=sign(VERTEX);
  vec3 radius_n=normalize(clamp((abs(VERTEX)-.34)/.16,vec3(.0),vec3(1.))*axis);
  VERTEX=(axis*(dims*.5-radius)+radius_n*radius)/dims;
  world_n=normalize(mat3(MODEL_MATRIX)*(radius_n/dims));
 }else{
  world_n=normalize(mat3(MODEL_MATRIX)*(NORMAL/(dims*dims)));
 }
 world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 face=abs(NORMAL.y)>.99?1:(part.y<.0?3:(abs(NORMAL.x)>.99?0:2));
 obj=VERTEX;
}

float joint(vec2 uv,float width){
 vec2 dist=abs(fract(uv+.5)-.5);
 vec2 fp=max(fwidth(uv),vec2(.00001));
 vec2 edge=vec2(1.)-smoothstep(vec2(width)-fp,vec2(width)+fp,dist);
 edge*=vec2(width)/(vec2(width)+fp*.65);
 return max(edge.x,edge.y);
}

void fragment(){
 vec3 at=(obj+.5)*dims;
 vec2 st=face==0?at.zy:(face==1?at.xz:at.xy);
 vec2 extent=face==0?dims.zy:(face==1?dims.xz:dims.xy);
 vec3 tu=face==0?vec3(0.,0.,1.):vec3(1.,0.,0.);
 vec3 tv=face==1?vec3(0.,0.,1.):vec3(0.,1.,0.);
 if(face==3){
  extent.x=1.57079633*(dims.x+dims.z);
  st.x=(atan(obj.z,obj.x)*.159154943+.5)*extent.x;
  tu=vec3(-obj.z,0.,obj.x);
 }
 vec3 n=normalize(world_n);
 vec3 base=COLOR.rgb;
 int id=int(part.x+.5);
 vec2 uv=extent.x>=extent.y?st:st.yx;
 vec2 seed=fract(vec2(.75487767,.56984029)*part.z);
 vec4 map=vec4(.5,.5,.48,.5);
 float metal=.0;
 float energy=part.w;
 float up=.0;
 float occlusion=1.;
 vec3 glow=vec3(.0);
 if(energy>.45){
  // Keep lamp diffusers and pixel displays clear.
  map.b=.28;
 }else if(id==1||id==2){
  map=texture(aggregate_pbr,uv*.79+seed);
  float bond=min(extent.x,extent.y)>.8?joint(uv/vec2(1.6,.8),.003):.0;
  vec3 grain=texture(stone,uv*vec2(.47,.72)+seed).rgb;
  base*=clamp(.56+.68*grain,vec3(.52),vec3(1.15))*(.69+map.a*.51)*(1.-.43*bond);
  map.b+=.19*bond+(id==1?-.025:.056);
  if(n.y>.95&&min(extent.x,extent.y)>2.)map.b=max(.375,map.b+.047);
  up=id==1?.57:.93;
 }else if(id==3||(id==14&&dims.y>.04)){
  vec2 grain=uv*vec2(.315,.81)+seed;
  map=texture(veneer_pbr,grain);
  base*=clamp(texture(oak,grain).rgb*2.45+vec3(.403,.419,.442),vec3(.42),vec3(1.34))*(.465+.79*map.a);
  up=1.;
 }else if(id==5||id==12||id==14){
  map=texture(brushed_pbr,uv*vec2(.84,1.86)+seed);
  metal=map.a*(id==12?.64:.94);
  base*=.88+.143*map.a;
  map.b+=id==5?.0:.112;
  up=.91;
 }else if(id==7){
  // Twill seat fabric or wider patterned loop pile in the waiting bays.
  map=texture(linen_pbr,uv*6.25);
  base*=.76+.56*map.a;
  up=.68;
  if(max(extent.x,extent.y)>3.&&n.y>.9){
   float band=abs(fract(uv.x*1.64+uv.y*.45)-.5);
   base*=.87+.15*smoothstep(.05,.17,band)+.12*(1.-smoothstep(.016,.03,band));
   base*=1.-.25*joint(uv*2.,.007);
  }
 }else if(id==9){
  // Foil medallion, printed belly band and lid fold on each retail carton.
  map=texture(enamel_pbr,uv*2.+seed);
  vec2 position=st/extent-vec2(.5);
  float radius=length(position*vec2(1.,extent.y/extent.x));
  float blur=clamp(fwidth(radius),.003,.07);
  float disk=1.-smoothstep(.151-blur,.151+blur,radius);
  float rim=1.-smoothstep(.013-blur,.013+blur,abs(radius-.196));
  float band=1.-smoothstep(.072,.104,abs(position.y));
  float stamp=disk*.92+rim*.64;
  base=mix(base,vec3(.81,.724,.55),band*.68);
  base=mix(base,vec3(.81,.56,.242),stamp);
  base*=1.-.37*(1.-smoothstep(.004,.024,abs(position.y-.36)));
  metal=stamp*.76;
  map.b+=.23-.347*stamp;
  up=.84;
 }else if(id==13){
  // Tinted back-painted glass spandrels, not the clear viewing panes.
  map=texture(enamel_pbr,uv*.32);
  float seam=joint(uv/vec2(3.97,4.),.002);
  base*=1.-.66*seam;
  map.b=.16+.08*map.b+.23*seam;
  up=.14;
 }else{
  map=texture(enamel_pbr,uv*1.03+seed);
  base*=.61+.59*map.a;
  up=.85;
  if(id==11&&min(extent.x,extent.y)>.67){
   float line=joint(uv/vec2(2.4,1.2),.0031);
   base*=1.-.45*line;
   map.b+=.138+.24*line;
   occlusion=1.-.17*line;
   if(n.y<-.8){
    // Dark acoustic perforations fade out below pixel pitch.
    vec2 cell=uv*34.;
    float mask=1.-smoothstep(.08,.49,length(fwidth(cell)));
    float holes=(1.-smoothstep(.095,.24,length(fract(cell)-.5)))*mask;
    base*=1.-.56*holes;
   }
  }
 }
 vec2 grad=(map.xy*2.-1.)*up;
 if(extent.y>extent.x)grad=grad.yx;
 vec3 tangent=normalize(mat3(MODEL_MATRIX)*tu);
 vec3 bitan=normalize(mat3(MODEL_MATRIX)*tv);
 n=normalize(n+tangent*grad.x+bitan*grad.y);
 float rough=clamp(map.b,.12,.97);
 vec3 eye=normalize(CAMERA_POSITION_WORLD-world_p);
 float fres=pow(1.-clamp(dot(n,eye),.0,1.),4.);
 // Millimetre edge breaks on polished tops and metal bezels.
 if(face!=3&&(id==1||id==5||id==6||id==3)){
  vec2 edge_dist=min(st,extent-st);
  vec2 bw=max(fwidth(st),vec2(.00001));
  vec2 bevel=(1.-smoothstep(vec2(.0),vec2(.006)+bw,edge_dist))*sign(st-extent*.5)*(.006/(.006+bw));
  n=normalize(n+.198*(tangent*bevel.x+bitan*bevel.y));
 }
 if(metal>.0||id==13||id==1||id==2){
  vec3 ray=reflect(-eye,n);
  vec2 polar=vec2(atan(ray.x,ray.z)*.15915494+.5,acos(clamp(ray.y,-1.,1.))*.31830988);
  vec3 env=textureLod(hall,polar,1.4+4.3*rough).rgb;
  glow+=env*mix(vec3(1.),base,metal)*(metal*.59+.137*fres+(id==13?.088:.013));
 }
 // Shallow warm diffuse bounce from the soffit and lit information islands.
 float fill=.042+.083*(.5+.5*n.y);
 glow+=base*vec3(1.,.943,.843)*fill*(1.-.78*metal);
 NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
 ALBEDO=base*(1.-min(energy,.782));
 ROUGHNESS=rough;
 METALLIC=metal;
 AO=occlusion;
 SPECULAR=.43;
 EMISSION=glow+base*energy;
}
